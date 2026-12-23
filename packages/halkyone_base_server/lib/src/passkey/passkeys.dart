import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart' as hashes;
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/instance/web_app_origin.dart';
import 'package:halkyone_base_server/src/passkey/webauthn.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/password_change.dart';
import 'package:halkyone_base_server/src/password/passwords.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Signing in with a passkey beside the password (ADR 0077; ADR 0084, D15),
// on the register. A passkey is something its person has, answering only once
// it verified them, so it stands for the password and the code together; and
// its PRF secret, which stays on the device, opens the account's private
// keys, which the register keeps sealed under it. Adding or removing one
// takes the owner's proof (`OwnerProof`), as an authenticator does: a session
// alone never makes itself a way in.

/// How long a ceremony counts once begun.
const passkeyCeremonyLifetime = Duration(minutes: 5);

/// How many passkeys an account may have.
const maxPasskeys = 20;

/// The method a passkey's sessions are issued by.
const passkeyMethod = 'passkey';

/// The PRF salt every passkey is asked for: the same for everyone, so one can
/// be picked before any account is named. It is no secret; what a passkey
/// makes of it is. `halkyone_keys`' `passkeyPrfSalt` is the same.
final _prfSalt = hashes.sha256.convert(utf8.encode('halkyon passkey seal v1'));

/// The longest answer read, in characters; a real one has a few thousand.
const _maxResponseLength = 64 * 1024;

/// How many passkey sign-ins one network (IP address) begins in an hour, each
/// keeping a row for its ceremony.
final _beginsPerNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'passkey_sign_in',
    source: 'begins_per_network',
    maxAttempts: 30,
    timeframe: const Duration(hours: 1),
  ),
);

/// Known password managers, by AAGUID, from the community's list
/// (github.com/passkeydeveloper/passkey-authenticator-aaguids): those people
/// here are likeliest to use.
const _providers = {
  '50726f74-6f6e-5061-7373-50726f746f6e': 'Proton Pass',
  'ea9b8d66-4d01-1d21-3ce4-b6b48cb575d4': 'Google Password Manager',
  'fbfc3007-154e-4ecc-8c0b-6e020557d7bd': 'iCloud Keychain',
  'bada5566-a7aa-401f-bd96-45619a55120d': '1Password',
  'd548826e-79b4-db40-a3d8-11116f7e8349': 'Bitwarden',
  'fdb141b2-5d84-443e-8a35-4698c205a502': 'KeePassXC',
};

/// What passkeys answer on [pod] for a device that addressed it by
/// [instanceUrl], checked to be this server's own (`deviceInstanceUrlOn`):
/// its host, and the origins of the instance, of its web app where that is
/// on this host, and of its Android app.
PasskeyRelyingParty relyingPartyOn(Serverpod pod, String instanceUrl) {
  final base = HalkyonBase.of(pod);
  return relyingPartyFor(
    deviceInstanceUrlOn(pod, instanceUrl),
    name: base.appName,
    androidApp: base.androidApp,
    webApp: webAppOrigin(),
  );
}

/// [relyingPartyOn] for the checked [instanceUrl].
PasskeyRelyingParty relyingPartyFor(
  String instanceUrl, {
  required String name,
  AndroidApp? androidApp,
  String? webApp,
}) {
  final instance = Uri.parse(instanceUrl);
  final webHost = webApp == null ? null : Uri.parse(webApp).host;
  return PasskeyRelyingParty(
    id: instance.host,
    name: name,
    origins: {
      instance.origin,
      if (webHost != null &&
          (webHost == instance.host || webHost.endsWith('.${instance.host}')))
        webApp!,
      if (androidApp != null) androidOrigin(androidApp.certificateSha256),
    }.toList(),
  );
}

/// Begins signing in with a passkey the person picks, for [party]: no account
/// named, so nothing tells whether one exists. Refused
/// ([PasswordRefusal.tooManyAttempts]) past 30 an hour from one [network].
Future<PasskeyOptions> beginPasskeySignIn(
  Session session, {
  required PasskeyRelyingParty party,
  required String network,
}) async {
  requirePasswordKeys(session.serverpod);
  if (!await _beginsPerNetwork.tryRecordAttempt(session, key: network)) {
    throw refusedFor(PasswordRefusal.tooManyAttempts);
  }
  final ceremony = await _begin(session, party);
  return PasskeyOptions(
    ceremony: ceremony.id!,
    options: jsonEncode({
      'challenge': _text(ceremony.challenge),
      'timeout': passkeyCeremonyLifetime.inMilliseconds,
      'rpId': party.id,
      'userVerification': 'required',
      'extensions': _prf,
    }),
  );
}

/// Signs in with the passkey that answered [ceremony] with [response]
/// (WebAuthn's AuthenticationResponseJSON) for [party]: the account and its
/// keys sealed under the passkey's. Its owner being there calls off the
/// resets waiting, as signing in with the password does.
///
/// Refused ([PasswordRefusedException]): an answer that is none, or that
/// carries the PRF's output, which must never leave the device
/// ([PasswordRefusal.invalidSetup], before the ceremony is taken); a
/// ceremony unknown, finished or lapsed
/// ([PasswordRefusal.challengeExpired]); and whatever doesn't verify, a
/// passkey the register doesn't keep among it, all alike
/// ([PasswordRefusal.passkeyRefused]).
Future<PasskeyProof> completePasskeySignIn(
  Session session, {
  required PasskeyRelyingParty party,
  required UuidValue ceremony,
  required String response,
}) async {
  requirePasswordKeys(session.serverpod);
  final answer = _Answer.read(response);
  final clientData = answer.bytes('clientDataJSON');
  final authenticatorData = answer.bytes('authenticatorData');
  final signature = answer.bytes('signature');
  final userHandle = answer.bytes('userHandle');
  final challenge = await _take(session, ceremony, party, person: null);
  // SELECT * FROM "account_passkey" WHERE "credentialId" = $1
  final passkey = await AccountPasskey.db.findFirstRow(
    session,
    where: (t) => t.credentialId.equals(base64UrlOf(answer.id)),
  );
  if (passkey == null ||
      passkey.relyingParty != party.id ||
      base64UrlOf(userHandle) != base64UrlOf(passkey.authUserId.toBytes())) {
    throw refusedFor(PasswordRefusal.passkeyRefused);
  }
  final int signCount;
  try {
    signCount = await verifyPasskeyAnswer(
      clientDataJson: clientData,
      authenticatorData: authenticatorData,
      signature: signature,
      challenge: challenge,
      party: _held(party),
      publicKey: Uint8List.sublistView(passkey.publicKey),
      signCount: passkey.signCount,
      backupEligible: passkey.backupEligible,
    );
  } on WebAuthnRefused catch (refusal) {
    _log(session, refusal);
    throw refusedFor(PasswordRefusal.passkeyRefused);
  }
  // Only from the counter checked against, so of two answers at once that
  // count the same, one is refused.
  // UPDATE "account_passkey" SET "signCount" = $1, "lastUsedAt" = $2
  //   WHERE "id" = $3 AND "signCount" = $4 RETURNING *
  final used = await AccountPasskey.db.updateWhere(
    session,
    columnValues: (t) => [
      t.signCount(signCount),
      t.lastUsedAt(clock.now().toUtc()),
    ],
    where: (t) =>
        t.id.equals(passkey.id) & t.signCount.equals(passkey.signCount),
  );
  final account = passkey.authUserId;
  // SELECT * FROM "account_password" WHERE "authUserId" = $1
  final password = await AccountPassword.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(account),
  );
  if (used.isEmpty || password == null) {
    throw refusedFor(PasswordRefusal.passkeyRefused);
  }
  return PasskeyProof(
    account: account,
    credentialId: passkey.credentialId,
    encryptionPublicKey: password.encryptionPublicKey,
    signingPublicKey: password.signingPublicKey,
    passkeyKeys: WrappedKeys(
      nonce: passkey.keysNonce,
      cipherText: passkey.keysCipherText,
    ),
    needsAuthenticator: !await callOffResetsBySignIn(session, account),
    sessionEndedForProofsAt: password.sessionEndedForProofsAt,
  );
}

/// Begins making a passkey of [person]'s for [party], those they have there
/// excluded. Refused ([PasswordRefusal.noPassword]) for an account without a
/// password, whose keys a passkey would open, and past [maxPasskeys]
/// ([PasswordRefusal.tooManyPasskeys]).
Future<PasskeyOptions> beginPasskey(
  Session session, {
  required UuidValue person,
  required PasskeyRelyingParty party,
}) async {
  requirePasswordKeys(session.serverpod);
  if (!await signsInWithPassword(session, person)) {
    throw refusedFor(PasswordRefusal.noPassword);
  }
  final passkeys = await _passkeysOf(session, person);
  if (passkeys.length >= maxPasskeys) {
    throw refusedFor(PasswordRefusal.tooManyPasskeys);
  }
  // SELECT * FROM "public_profile" WHERE "authUserId" = $1
  final profile = await PublicProfile.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  // What the password manager calls it; the register keeps no address.
  final name = profile?.handle ?? party.name;
  final ceremony = await _begin(session, party, person: person);
  return PasskeyOptions(
    ceremony: ceremony.id!,
    options: jsonEncode({
      'rp': {'id': party.id, 'name': party.name},
      'user': {
        'id': base64UrlOf(person.toBytes()),
        'name': name,
        'displayName': name,
      },
      'challenge': _text(ceremony.challenge),
      'pubKeyCredParams': [
        for (final algorithm in passkeyAlgorithms)
          {'type': 'public-key', 'alg': algorithm},
      ],
      'timeout': passkeyCeremonyLifetime.inMilliseconds,
      'excludeCredentials': [
        for (final passkey in passkeys)
          if (passkey.relyingParty == party.id)
            {'type': 'public-key', 'id': passkey.credentialId},
      ],
      'authenticatorSelection': {
        'residentKey': 'required',
        'requireResidentKey': true,
        'userVerification': 'required',
      },
      'attestation': 'none',
      'extensions': _prf,
    }),
  );
}

/// Keeps the passkey [person] made in [ceremony] ([response], WebAuthn's
/// RegistrationResponseJSON) for [party], with their private keys sealed
/// under it ([keys]), on the owner's [proof], made for this ceremony, answer
/// and seal ([passkeyDigest]): so nobody between swaps in one of theirs.
///
/// The proof is checked before the ceremony is taken: a mistyped code spends
/// neither the ceremony nor the passkey just made.
///
/// Refused ([PasswordRefusedException]): an answer or seal that is none, or
/// an answer carrying the PRF's output ([PasswordRefusal.invalidSetup]); as
/// [proveOwner]; a ceremony unknown, finished or lapsed
/// ([PasswordRefusal.challengeExpired]); an answer that doesn't verify
/// ([PasswordRefusal.passkeyRefused]); a passkey kept already
/// ([PasswordRefusal.passkeyExists]); one too many
/// ([PasswordRefusal.tooManyPasskeys]).
Future<Passkey> addPasskey(
  Session session, {
  required UuidValue person,
  required PasskeyRelyingParty party,
  required UuidValue ceremony,
  required String response,
  required WrappedKeys keys,
  required OwnerProof proof,
}) async {
  final passwordKeys = requirePasswordKeys(session.serverpod);
  if (!isWrappedKeys(keys)) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  final answer = _Answer.read(response);
  final clientData = answer.bytes('clientDataJSON');
  final attestation = answer.bytes('attestationObject');
  final proved = await proveOwner(
    session,
    passwordKeys,
    person: person,
    proof: proof,
    purpose: PasswordProofPurpose.addPasskey,
    digest: passkeyDigest(ceremony, response, keys),
  );
  final challenge = await _take(session, ceremony, party, person: person);
  final MadePasskey made;
  try {
    made = verifyPasskeyMade(
      rawId: answer.id,
      clientDataJson: clientData,
      attestationObject: attestation,
      challenge: challenge,
      party: _held(party),
    );
  } on WebAuthnRefused catch (refusal) {
    _log(session, refusal);
    throw refusedFor(PasswordRefusal.passkeyRefused);
  }
  return await session.db.transaction((transaction) async {
    // The account's row held until the passkey is kept: two at once count one
    // after the other, and a reset giving the account new keys, which writes
    // the row, comes before (and the seal is of keys gone) or after (and
    // takes the passkey with it).
    // SELECT * FROM "account_password" WHERE "authUserId" = $1 FOR UPDATE
    final password = await AccountPassword.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
      lockMode: LockMode.forUpdate,
    );
    if (password == null ||
        _text(password.encryptionPublicKey) !=
            _text(proved.encryptionPublicKey)) {
      throw refusedFor(PasswordRefusal.wrongCredentials);
    }
    // SELECT count(*) FROM "account_passkey" WHERE "authUserId" = $1
    final kept = await AccountPasskey.db.count(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    );
    if (kept >= maxPasskeys) {
      throw refusedFor(PasswordRefusal.tooManyPasskeys);
    }
    // INSERT INTO "account_passkey" (…) VALUES (…)
    //   ON CONFLICT ("credentialId") DO NOTHING RETURNING *
    final rows = await AccountPasskey.db.insert(
      session,
      [
        AccountPasskey(
          authUserId: person,
          relyingParty: party.id,
          credentialId: base64UrlOf(made.id),
          publicKey: ByteData.sublistView(made.publicKey),
          signCount: made.signCount,
          backupEligible: made.backupEligible,
          aaguid: UuidValue.fromByteList(made.aaguid),
          keysNonce: keys.nonce,
          keysCipherText: keys.cipherText,
          createdAt: clock.now().toUtc(),
        ),
      ],
      transaction: transaction,
      ignoreConflicts: true,
    );
    if (rows.isEmpty) {
      throw refusedFor(PasswordRefusal.passkeyExists);
    }
    return _shown(rows.single);
  });
}

/// [person]'s passkeys, the latest added first.
Future<List<Passkey>> passkeysOf(Session session, UuidValue person) async => [
  for (final passkey in await _passkeysOf(session, person)) _shown(passkey),
];

/// Removes [person]'s [passkey] on the owner's [proof], made for it
/// ([passkeyRemovalDigest]). Refused ([PasswordRefusedException]) for one
/// not theirs ([PasswordRefusal.unknownPasskey], before any proof is
/// checked), and as [proveOwner].
Future<void> removePasskey(
  Session session, {
  required UuidValue person,
  required UuidValue passkey,
  required OwnerProof proof,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  // SELECT count(*) FROM "account_passkey"
  //   WHERE "id" = $1 AND "authUserId" = $2
  final theirs = await AccountPasskey.db.count(
    session,
    where: (t) => t.id.equals(passkey) & t.authUserId.equals(person),
  );
  if (theirs == 0) {
    throw refusedFor(PasswordRefusal.unknownPasskey);
  }
  await proveOwner(
    session,
    keys,
    person: person,
    proof: proof,
    purpose: PasswordProofPurpose.removePasskey,
    digest: passkeyRemovalDigest(passkey),
  );
  // DELETE FROM "account_passkey" WHERE "id" = $1 AND "authUserId" = $2
  await AccountPasskey.db.deleteWhere(
    session,
    where: (t) => t.id.equals(passkey) & t.authUserId.equals(person),
  );
}

/// Forgets [account]'s passkeys and the ceremonies begun for it: the account
/// goes, or has new keys, which the passkeys' seals don't hold.
Future<void> forgetPasskeysOf(
  Session session,
  UuidValue account, {
  required Transaction transaction,
}) async {
  // DELETE FROM "account_passkey" WHERE "authUserId" = $1
  await AccountPasskey.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
  // DELETE FROM "passkey_ceremony" WHERE "authUserId" = $1
  await PasskeyCeremony.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
}

Future<List<AccountPasskey>> _passkeysOf(Session session, UuidValue person) =>
    // SELECT * FROM "account_passkey" WHERE "authUserId" = $1
    //   ORDER BY "createdAt" DESC, "id" DESC
    AccountPasskey.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
      orderByList: (t) => [t.createdAt.desc(), t.id.desc()],
    );

Passkey _shown(AccountPasskey passkey) => Passkey(
  id: passkey.id!,
  provider: _providers[passkey.aaguid.uuid],
  host: passkey.relyingParty,
  createdAt: passkey.createdAt,
  lastUsedAt: passkey.lastUsedAt,
);

/// Keeps a new ceremony on [party], for [person] or a sign-in, the lapsed
/// ones going first.
Future<PasskeyCeremony> _begin(
  Session session,
  PasskeyRelyingParty party, {
  UuidValue? person,
}) async {
  final now = clock.now().toUtc();
  // DELETE FROM "passkey_ceremony" WHERE "createdAt" < $1
  await PasskeyCeremony.db.deleteWhere(
    session,
    where: (t) => t.createdAt < now.subtract(passkeyCeremonyLifetime),
  );
  // INSERT INTO "passkey_ceremony" ("authUserId", "relyingParty",
  //   "challenge", "createdAt") VALUES ($1, $2, $3, $4) RETURNING *
  return await PasskeyCeremony.db.insertRow(
    session,
    PasskeyCeremony(
      authUserId: person,
      relyingParty: party.id,
      challenge: ByteData.sublistView(
        Uint8List.fromList([for (var i = 0; i < 32; i++) _secure.nextInt(256)]),
      ),
      createdAt: now,
    ),
  );
}

/// Takes the ceremony [id] begun on [party] for [person] (null for a
/// sign-in): deletes it and returns its challenge, so none is answered twice.
Future<Uint8List> _take(
  Session session,
  UuidValue id,
  PasskeyRelyingParty party, {
  required UuidValue? person,
}) async {
  // DELETE FROM "passkey_ceremony" WHERE "id" = $1 AND "relyingParty" = $2
  //   AND "authUserId" = $3 (or IS NULL) RETURNING *
  final ceremony = (await PasskeyCeremony.db.deleteWhere(
    session,
    where: (t) =>
        t.id.equals(id) &
        t.relyingParty.equals(party.id) &
        t.authUserId.equals(person),
  )).firstOrNull;
  if (ceremony == null ||
      clock.now().isAfter(ceremony.createdAt.add(passkeyCeremonyLifetime))) {
    throw refusedFor(PasswordRefusal.challengeExpired);
  }
  return Uint8List.sublistView(ceremony.challenge);
}

RelyingParty _held(PasskeyRelyingParty party) =>
    RelyingParty(id: party.id, origins: party.origins.toSet());

final Map<String, Object> _prf = {
  'prf': {
    'eval': {'first': base64UrlOf(_prfSalt.bytes)},
  },
};

String _text(ByteData bytes) => base64UrlOf(Uint8List.sublistView(bytes));

/// Why an answer was refused, for the operator: never what it carried.
void _log(Session session, WebAuthnRefused refusal) =>
    session.log('A passkey was refused: ${refusal.message}');

final _secure = Random.secure();

/// A passkey's answer in WebAuthn's JSON.
class _Answer._(final Uint8List id, final Map<String, Object?> _response) {
  /// Reads [json]; refused for anything else than an answer, and for one that
  /// carries the PRF's output: the app takes it out before it sends the
  /// answer, so the instance never holds what opens the keys.
  factory read(String json) {
    if (json.length <= _maxResponseLength) {
      try {
        if (jsonDecode(json)
            case {
                  'type': 'public-key',
                  'rawId': final String rawId,
                  'response': final Map<String, Object?> response,
                } &&
                final Map<String, Object?> answer
            when !_carriesPrf(answer)) {
          return _Answer._(bytesOfBase64Url(rawId), response);
        }
      } on FormatException {
        // refused below
      }
    }
    throw refusedFor(PasswordRefusal.invalidSetup);
  }

  static bool _carriesPrf(Map<String, Object?> answer) => switch (answer) {
    {'clientExtensionResults': {'prf': {'results': final Object? results}}} =>
      results != null,
    _ => false,
  };

  /// The bytes the answer has under [name]; refused where it has none.
  Uint8List bytes(String name) {
    if (_response[name] case final String text) {
      try {
        return bytesOfBase64Url(text);
      } on FormatException {
        // refused below
      }
    }
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
}
