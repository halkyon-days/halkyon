import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_app/src/auth/data/auth_gateway.dart';
import 'package:halkyone_app/src/auth/data/sign_in_addresses.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/auth/model/session_grant.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_app/src/passkey/no_passkeys.dart';
import 'package:halkyone_app/src/passkey/passkeys.dart';
import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/account_key_store.dart';
import 'package:halkyone_app/src/password/data/password_gateway.dart';
import 'package:halkyone_app/src/password/data/proof_digests.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/account_passkey.dart';
import 'package:halkyone_app/src/password/model/account_security.dart';
import 'package:halkyone_app/src/password/model/mail_code_purpose.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_content/halkyone_content.dart';

/// A sign-in under way: the address typed, and what the password unlocked
/// for the account there (or for a decoy, should nobody have it: the
/// instance answers alike). Kept while the person types a code; its
/// challenge is begun anew when it was used or grows old.
final class PasswordUnlocked._(
  /// The address, as typed.
  final String address,
  final PasswordUnlock _unlock,
  var protocol.PasswordChallenge? _challenge,
  var DateTime _begunAt,
) {
  /// Wipes what the password unlocked, once the sign-in is done with it.
  void forget() => _unlock.forget();
}

/// A session granted but not yet this device's: a sign-in or sign-up,
/// held back while an authenticator is set up with it (`needsAuthenticator`),
/// then put in place ([PasswordRepository.enter]). Or, for a sign-up that
/// waits for the instance's operator, no session but the [wait], whose pass
/// sets up the account's first authenticator before the wait is put in
/// place (22 Nov 2026).
final class const PendingSignIn({
  /// The session; null for a sign-up that waits.
  required final SessionGrant? grant,

  /// The address the person signed in with; null for a passkey's sign-in,
  /// which names none.
  required final String? address,

  /// The account's keys, unlocked on this device.
  required final UnlockedAccountKeys keys,

  /// Whether an authenticator must be set up before the password signs in
  /// alone again.
  required final bool needsAuthenticator,

  /// When a session of the account was last ended for ten wrong proofs in
  /// a row: the owner's warning, shown before the sign-in is put in place;
  /// null for none.
  final DateTime? sessionEndedAt,

  /// The wait of a sign-up that waits for the instance's operator, in place
  /// of [grant].
  final AccountWait? wait,
});

/// A new recovery phrase made for the signed-in person's keys, shown before
/// the instance takes it ([PasswordRepository.keepPhrase]).
final class const NewPhrase(
  final String phrase,
  final protocol.WrappedKeys _recoveryKeys,
  final ByteData _recoveryProofKey,
) {
  @override
  String toString() => 'NewPhrase(…)';
}

/// A passkey just made on the device for the signed-in person's account,
/// their keys wrapped for it, before the instance keeps it
/// ([PasswordRepository.keepPasskey]).
final class const NewPasskey(
  final String _ceremony,
  final String _response,
  final protocol.WrappedKeys _keys,
) {
  @override
  String toString() => 'NewPasskey(…)';
}

/// Signing in with a password and TOTP, signing up, getting back in, and
/// what keeps a signed-in account (ADR 0017), as the features use them.
///
/// The account's keys live on the device while its person is signed in
/// (the keyring, [AccountKeyStore]): once another person signs in, or
/// nobody, the keys of anyone else go.
class PasswordRepository(
  final PasswordGateway _gateway,
  final AccountCrypto _crypto,
  final AccountKeyStore _keys,
  final AuthGateway _auth,
  final SignInAddresses _addresses, {

  /// The device's passkeys (ADR 0084, D15); none where it has none.
  final Passkeys _passkeys = const NoPasskeys(),
}) {
  this {
    _status = _auth.statusChanges.listen(_keepOnlyKeysOf);
    _keepOnlyKeysOf(_auth.status);
  }

  late final StreamSubscription<AuthStatus> _status;

  final _changes = StreamController<void>.broadcast();

  /// Every change to what keeps the signed-in person's account made through
  /// this repository (a password set or changed, an authenticator confirmed
  /// or removed, new recovery codes or phrase), for what shows it to read
  /// anew.
  Stream<void> get changes => _changes.stream;

  void _changed() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  /// How long a sign-in's challenge is used: the instance takes it for two
  /// minutes; a little less leaves room for the trip.
  static const _challengeFor = Duration(seconds: 90);

  /// Forgets every person's keys but [status]'s; a keyring that can't be
  /// read now (a locked device) is left as it is, and tried again at the
  /// next change of person (the short reading's L5).
  void _keepOnlyKeysOf(AuthStatus status) => unawaited(_forgetAllBut(status));

  Future<void> _forgetAllBut(AuthStatus status) async {
    try {
      await _keys.forgetAllBut(switch (status) {
        SignedIn(:final authUserId) => authUserId,
        SignedOut() || Waiting() => null,
      });
    } on Object catch (error) {
      // Its type only: never what the keyring held.
      log('Forgetting keys failed: ${error.runtimeType}', name: 'Keys');
    }
  }

  /// Stops following who is signed in; the owner calls it as it closes.
  Future<void> dispose() async {
    // Not awaited: a broadcast stream's cancel completes in the root zone,
    // which a widget test's fake clock never reaches.
    unawaited(_status.cancel());
    unawaited(_changes.close());
  }

  /// Whether the instance offers password sign-in.
  Future<bool> offers() => _gateway.offers();

  /// Mails a code for [purpose] to [address] in [language]; the request it
  /// answers.
  Future<String> sendCode(
    String address, {
    required String language,
    required MailCodePurpose purpose,
  }) => _gateway.sendCode(address.trim(), language: language, purpose: purpose);

  // Signing in.

  /// A sign-in's first step: the account's salt and costs for [address],
  /// and what [password] unlocks with them (Argon2id, about a second).
  Future<PasswordUnlocked> unlock(String address, String password) async {
    final typed = address.trim();
    final challenge = await _gateway.begin(typed);
    final unlock = await _crypto.unlock(
      password,
      salt: Uint8List.sublistView(challenge.salt),
      costs: challenge.costs,
    );
    return PasswordUnlocked._(typed, unlock, challenge, clock.now());
  }

  /// A sign-in's second step for [unlocked], with a [totpCode], a
  /// [recoveryCode], or, for an account whose setup never finished, a
  /// [code] mailed for [request]. Signed in, the instance proved it holds
  /// the password's verifier and its keys opened; the session is pending
  /// until [enter].
  Future<PendingSignIn> signIn(
    PasswordUnlocked unlocked, {
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
    required String language,
  }) async {
    final challenge = await _challengeOf(unlocked);
    final answer = await _crypto.answer(
      unlocked._unlock,
      challenge,
      instanceUrl: _gateway.instanceUrl,
    );
    final signedIn = await _waiting(
      () => _gateway.complete(
        challenge,
        answer,
        totpCode: totpCode,
        recoveryCode: recoveryCode,
        request: request,
        code: code,
        address: unlocked.address,
        language: language,
      ),
    );
    final reply = signedIn.answer;
    if (!answer.verifiesServer(reply.serverProof)) {
      throw const PasswordFailed(PasswordProblem.instanceUnproven);
    }
    final keys = await _crypto.openKeys(
      unlocked._unlock,
      reply.passwordKeys,
      encryptionPublicKey: Uint8List.sublistView(reply.encryptionPublicKey),
      signingPublicKey: Uint8List.sublistView(reply.signingPublicKey),
    );
    return PendingSignIn(
      grant: signedIn.grant,
      address: unlocked.address,
      keys: keys,
      needsAuthenticator: reply.needsAuthenticator,
      sessionEndedAt: reply.sessionEndedForProofsAt,
    );
  }

  /// [unlocked]'s challenge, taken: begun anew when it was used or is old,
  /// for the same salt and costs (else the password changed meanwhile:
  /// begin again from the start).
  Future<protocol.PasswordChallenge> _challengeOf(
    PasswordUnlocked unlocked,
  ) async {
    var challenge = unlocked._challenge;
    if (challenge == null ||
        clock.now().difference(unlocked._begunAt) > _challengeFor) {
      challenge = await _gateway.begin(unlocked.address);
      unlocked._begunAt = clock.now();
      if (!unlocked._unlock.fits(
        Uint8List.sublistView(challenge.salt),
        challenge.costs,
      )) {
        throw const PasswordFailed(PasswordProblem.challengeExpired);
      }
    }
    unlocked._challenge = null;
    return challenge;
  }

  /// Whether passkeys can be made and used on this device.
  Future<bool> passkeysHere() => _passkeys.supported();

  /// Signs in with a passkey the person picks (ADR 0084, D15), in place of an
  /// address, a password and a code: its PRF output, which never leaves the
  /// device, opens the account's keys. Pending until [enter].
  Future<PendingSignIn> signInWithPasskey() => _askingPasskeys(() async {
    final begun = await _gateway.beginPasskeySignIn();
    final answer = await _passkeys.get(begun.options);
    final prf = answer.prf;
    if (prf == null) {
      throw const PasswordFailed(PasswordProblem.passkeyNoPrf);
    }
    try {
      final signedIn = await _waiting(
        () => _gateway.completePasskeySignIn(
          begun.ceremony.uuid,
          answer.responseJson,
        ),
      );
      final reply = signedIn.answer;
      return PendingSignIn(
        grant: signedIn.grant,
        address: null,
        keys: await _crypto.openWithPasskey(
          prf,
          answer.id,
          reply.passkeyKeys,
          encryptionPublicKey: Uint8List.sublistView(
            reply.encryptionPublicKey,
          ),
          signingPublicKey: Uint8List.sublistView(reply.signingPublicKey),
        ),
        needsAuthenticator: reply.needsAuthenticator,
        sessionEndedAt: reply.sessionEndedForProofsAt,
      );
    } finally {
      prf.fillRange(0, prf.length, 0);
    }
  });

  /// Makes a passkey for the signed-in person's account and wraps their keys
  /// for it, which opens before anything is sent; the instance keeps it with
  /// [keepPasskey]. A password manager that gives no PRF output as it makes
  /// one is asked again at once, for the passkey just made.
  Future<NewPasskey> makePasskey() => _askingPasskeys(() async {
    final keys = await _keysHere();
    final begun = await _gateway.beginPasskey();
    final made = await _passkeys.create(begun.options);
    final prf = made.prf ?? await _prfOf(made.id);
    try {
      final wrapped = await _crypto.wrapForPasskey(prf, made.id, keys);
      await _crypto.openWithPasskey(
        prf,
        made.id,
        wrapped,
        encryptionPublicKey: keys.encryptionPublicKey,
        signingPublicKey: keys.signingPublicKey,
      );
      return NewPasskey(begun.ceremony.uuid, made.responseJson, wrapped);
    } finally {
      prf.fillRange(0, prf.length, 0);
    }
  });

  /// The instance keeps [made], for the person's [password] and a [code]
  /// from an authenticator: a session alone never adds a way in.
  Future<void> keepPasskey(
    NewPasskey made, {
    required String password,
    required String code,
  }) async {
    await _gateway.addPasskey(
      await _ownerAnswer(
        password,
        purpose: srp.PasswordProofPurpose.addPasskey,
        digest: passkeyDigestOf(made._ceremony, made._response, made._keys),
        totpCode: code,
      ),
      ceremony: made._ceremony,
      response: made._response,
      keys: made._keys,
    );
    _changed();
  }

  /// Removes passkey [id], for the person's [password] and a [code].
  Future<void> removePasskey(
    String id, {
    required String password,
    required String code,
  }) async {
    await _gateway.removePasskey(
      id,
      await _ownerAnswer(
        password,
        purpose: srp.PasswordProofPurpose.removePasskey,
        digest: passkeyRemovalDigestOf(id),
        totpCode: code,
      ),
    );
    _changed();
  }

  /// The PRF output of the passkey [id], just made: a sign-in's options,
  /// allowing it alone. That sign-in is never finished; it lapses.
  Future<Uint8List> _prfOf(Uint8List id) async {
    final begun = await _gateway.beginPasskeySignIn();
    final options = (jsonDecode(begun.options) as Map).cast<String, Object?>();
    final wanted = base64Url.encode(id).replaceAll('=', '');
    options['allowCredentials'] = [
      {'type': 'public-key', 'id': wanted},
    ];
    final answer = await _passkeys.get(jsonEncode(options));
    final prf = answer.prf;
    if (prf == null ||
        base64Url.encode(answer.id).replaceAll('=', '') != wanted) {
      throw const PasswordFailed(PasswordProblem.passkeyNoPrf);
    }
    return prf;
  }

  /// What [call] gives, the device's refusals as [PasswordFailed].
  Future<T> _askingPasskeys<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PasskeyRefused catch (refused) {
      throw PasswordFailed(switch (refused.reason) {
        PasskeyRefusal.cancelled => PasswordProblem.passkeyCancelled,
        PasskeyRefusal.none => PasswordProblem.passkeyNone,
        PasskeyRefusal.unsupported => PasswordProblem.passkeysUnsupported,
        PasskeyRefusal.noPrf => PasswordProblem.passkeyNoPrf,
        PasskeyRefusal.notKept => PasswordProblem.passkeyRefused,
        PasskeyRefusal.tooMany => PasswordProblem.tooManyPasskeys,
        PasskeyRefusal.failed => PasswordProblem.failed,
      });
    }
  }

  /// Puts [pending] in place of this device's session, its keys in the
  /// keyring and its address remembered; a sign-up that waits, its wait
  /// alone, as a sign-in that meets the wait keeps it (no session, nobody's
  /// keys: the person signs in once more when approved).
  Future<void> enter(PendingSignIn pending) async {
    final grant = pending.grant;
    if (grant == null) {
      await _auth.wait(pending.wait!);
      return;
    }
    final person = grant.authUserId;
    await _keys.keep(person, pending.keys);
    if (pending.address case final address?) {
      await _addresses.remember(person, address);
    }
    await _auth.useSession(grant);
  }

  // Signing up, and a password for someone signed in.

  /// A new account's password: new keys and a new recovery phrase, wrapped
  /// on the device (Argon2id, about a second).
  Future<NewAccountMaterial> makePassword(String password) =>
      _crypto.newAccount(password);

  /// Whether someone signing up with the code mailed for [request] could
  /// take [handle], while the code is on its way (ADR 0020, D29): null where
  /// they could, else why not.
  Future<HandleProblem?> checkSignUpHandle({
    required String request,
    required String handle,
  }) => _gateway.checkSignUpHandle(request: request, handle: handle);

  /// Whether the signed-in person could take [handle] as their first, with
  /// their first password (D28): null where they could, else why not.
  Future<HandleProblem?> checkHandle(String handle) =>
      _gateway.checkHandle(handle);

  /// Signs up at [address] with [material] and [handle], a [code] mailed for
  /// [request] proving the address: a new account, or the account with that
  /// address and no password (which keeps a handle it has). Pending until
  /// an authenticator is set up and [enter]; where the account waits for the
  /// instance's operator, with its wait in place of a session, whose pass
  /// sets the authenticator up, so that the account signs in as any other
  /// once approved (22 Nov 2026; before, it waited without one).
  Future<PendingSignIn> signUp(
    NewAccountMaterial material, {
    required String address,
    required String request,
    required String code,
    required String handle,
  }) async {
    SessionGrant? grant;
    AccountWait? wait;
    try {
      grant = await _gateway.signUp(
        material.setup,
        request: request,
        code: code,
        handle: handle,
      );
    } on AccountWaits catch (waits) {
      wait = waits.wait;
    }
    return PendingSignIn(
      grant: grant,
      wait: wait,
      address: address.trim(),
      keys: material.keys,
      needsAuthenticator: true,
    );
  }

  /// Gives the signed-in person [material]'s password, their [address]
  /// proved by a [code] mailed for [request], and [handle] where they have
  /// none (ADR 0020, D28), keeping everything. Their keys go into the
  /// keyring.
  Future<void> setPassword(
    NewAccountMaterial material, {
    String? address,
    String? request,
    String? code,
    String? handle,
  }) async {
    final person = _signedIn();
    await _gateway.setPassword(
      material.setup,
      request: request,
      code: code,
      handle: handle,
    );
    await _keys.keep(person, material.keys);
    if (address != null) {
      await _addresses.remember(person, address.trim());
    }
    _changed();
  }

  // Authenticators.

  /// A new authenticator called [name], for the signed-in person or for
  /// [pending]'s, naming the account [label] in the authenticator app.
  Future<AuthenticatorSetup> enrol({
    required String name,
    required String label,
    PendingSignIn? pending,
  }) => _gateway.enrol(
    name: name,
    label: label,
    as: pending?.grant,
    waiting: pending?.wait?.pass,
  );

  /// Confirms authenticator [id] with its [code] and the owner's proof (a
  /// session alone adds no second factor): the person's [password] (or
  /// [unlocked], a sign-in's), and, where the account has one confirmed
  /// already, [existingCode] from one of those; the first takes the
  /// password alone (the fourth reading). The recovery codes the first
  /// brings (shown once), none for another.
  Future<List<String>> confirm(
    String id,
    String code, {
    String? password,
    PasswordUnlocked? unlocked,
    String? existingCode,
    PendingSignIn? pending,
  }) async {
    final codes = await _gateway.confirm(
      id,
      code.replaceAll(' ', ''),
      owner: password == null && unlocked == null
          ? null
          : await _ownerAnswer(
              password,
              unlocked: unlocked,
              // Another one comes with a code from one confirmed before;
              // the first with the password alone.
              purpose: existingCode == null
                  ? srp.PasswordProofPurpose.firstAuthenticator
                  : srp.PasswordProofPurpose.addAuthenticator,
              digest: authenticatorDigestOf(id),
              totpCode: existingCode,
              as: pending?.grant,
              waiting: pending?.wait?.pass,
            ),
      as: pending?.grant,
      waiting: pending?.wait?.pass,
    );
    _changed();
    return codes;
  }

  /// Removes authenticator [id]: a confirmed one with the person's
  /// [password] and a [code] from one of theirs, while another stays; one
  /// never confirmed with neither.
  Future<void> removeAuthenticator(
    String id, {
    String? password,
    String? code,
  }) async {
    await _gateway.remove(
      id,
      owner: password == null
          ? null
          : await _ownerAnswer(
              password,
              purpose: srp.PasswordProofPurpose.removeAuthenticator,
              digest: authenticatorDigestOf(id),
              totpCode: code,
            ),
    );
    _changed();
  }

  /// New recovery codes in place of the old, for the person's [password]
  /// and a [code]: shown once.
  Future<List<String>> newRecoveryCodes({
    required String password,
    required String code,
  }) async => await _gateway.newRecoveryCodes(
    await _ownerAnswer(
      password,
      purpose: srp.PasswordProofPurpose.newRecoveryCodes,
      totpCode: code,
    ),
  );

  /// Calls off every reset of the signed-in person's account waiting, for
  /// their [password] and a [code] (the full reading's H1: the section shows
  /// them, as no wait holds back a signed-in owner's proof).
  Future<void> callOffResets({
    required String password,
    required String code,
  }) async {
    await _gateway.callOffResets(
      await _ownerAnswer(
        password,
        purpose: srp.PasswordProofPurpose.callOffResets,
        totpCode: code,
      ),
    );
    _changed();
  }

  /// The owner's proof (`OwnerProof`): [password] (or [unlocked], unlocked
  /// at a sign-in already) answering a change's challenge, of the signed-in
  /// session or [as], made for [purpose] with the [digest] of what it sets
  /// (`proof_digests.dart`: nobody between swaps anything in around it, nor
  /// takes it for another change), with a [totpCode] or [recoveryCode]
  /// where given.
  Future<OwnerAnswer> _ownerAnswer(
    String? password, {
    required srp.PasswordProofPurpose purpose,
    List<int> digest = const [],
    PasswordUnlocked? unlocked,
    String? totpCode,
    String? recoveryCode,
    SessionGrant? as,
    String? waiting,
  }) async {
    final challenge = await _gateway.beginChange(as: as, waiting: waiting);
    final salt = Uint8List.sublistView(challenge.salt);
    final kept = unlocked?._unlock;
    final unlock = switch (kept) {
      final kept? when kept.fits(salt, challenge.costs) => kept,
      _ when password != null => await _crypto.unlock(
        password,
        salt: salt,
        costs: challenge.costs,
      ),
      // Its password changed since: begin again.
      _ => throw const PasswordFailed(PasswordProblem.challengeExpired),
    };
    // One unlocked here is wiped once its answer is made; one kept by a
    // sign-in under way is its to wipe.
    final ownUnlock = identical(unlock, kept) ? null : unlock;
    try {
      return (
        challenge: challenge,
        answer: await _crypto.answer(
          unlock,
          challenge,
          instanceUrl: _gateway.instanceUrl,
          purpose: purpose,
          digest: digest,
        ),
        totpCode: totpCode?.replaceAll(' ', ''),
        recoveryCode: recoveryCode,
      );
    } finally {
      ownUnlock?.forget();
    }
  }

  /// What keeps the signed-in person's account.
  Future<AccountSecurity> security() async {
    final person = _signedIn();
    // Both asked at once, the first refusal going up as it is: a record's
    // `wait` would wrap the two in a ParallelWaitError, which no caller
    // takes for a refusal (the account section then showed nothing offline).
    final waysRead = _gateway.ways()..ignore();
    final offered = await _gateway.offers();
    final ways = await waysRead;
    return AccountSecurity(
      offered: offered,
      hasAddress: ways.email,
      hasHandle: ways.handle,
      hasPassword: ways.password,
      secondFactorWorks: ways.secondFactorWorks,
      sessionEndedAt: ways.sessionEndedForProofsAt,
      authenticatorResetAt: ways.authenticatorResetAt,
      accountResetAt: ways.accountResetAt,
      authenticators: ways.password
          ? await _gateway.authenticators()
          : const <AccountAuthenticator>[],
      passkeys: ways.password
          ? await _gateway.passkeys()
          : const <AccountPasskey>[],
      passkeysHere: await _passkeys.supported(),
      keysHere: await _keysKept(person),
    );
  }

  /// Whether [person]'s keys are in the keyring; not where it can't be read
  /// (locked, its service gone), which says nothing else of the account.
  Future<bool> _keysKept(String person) async {
    try {
      return await _keys.read(person) != null;
    } on Object catch (error) {
      log('The keyring could not be read: ${error.runtimeType}', name: 'Keys');
      return false;
    }
  }

  /// Dismisses the warning that a session of the account was ended for its
  /// wrong proofs: the signed-in person's, or [pending]'s before it is put
  /// in place. The session alone does: it hides a warning, nothing more.
  Future<void> dismissSessionEndedWarning({PendingSignIn? pending}) async {
    await _gateway.dismissSessionEndedWarning(as: pending?.grant);
    _changed();
  }

  // Changes while signed in.

  /// Changes the signed-in person's password from [oldPassword] to
  /// [newPassword], with a [totpCode] or [recoveryCode]: the same keys
  /// (from the keyring) wrapped under the new one. Every other session of
  /// theirs ends.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    String? totpCode,
    String? recoveryCode,
  }) async {
    final keys = await _keysHere();
    // Made first: the old password's proof binds it.
    final password = await _crypto.newPassword(newPassword, keys);
    await _gateway.change(
      await _ownerAnswer(
        oldPassword,
        purpose: srp.PasswordProofPurpose.newPassword,
        digest: newPasswordDigestOf(password),
        totpCode: totpCode,
        recoveryCode: recoveryCode,
      ),
      password: password,
    );
    _changed();
  }

  /// Deletes the signed-in person's account, which has a password, with
  /// [password] and a [totpCode] or [recoveryCode], as a change of password
  /// takes (a session alone deletes only an account without one), or where
  /// no second factor works a [code] mailed for [request]
  /// ([mailDeletionCode]): on the instance and every service of it, then
  /// signed out here.
  Future<void> deleteAccount({
    required String password,
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
  }) async {
    final challenge = await _gateway.beginChange();
    final unlock = await _crypto.unlock(
      password,
      salt: Uint8List.sublistView(challenge.salt),
      costs: challenge.costs,
    );
    final SrpAnswer answer;
    try {
      answer = await _crypto.answer(
        unlock,
        challenge,
        instanceUrl: _gateway.instanceUrl,
        purpose: srp.PasswordProofPurpose.deleteAccount,
      );
    } finally {
      unlock.forget();
    }
    await _gateway.deleteAccount(
      challenge,
      answer,
      totpCode: totpCode?.replaceAll(' ', ''),
      recoveryCode: recoveryCode,
      request: request,
      code: code,
    );
  }

  /// Mails a code for deleting the signed-in person's account to [address]
  /// (the one this device signed in with where it knows it, [addressHere];
  /// the sheet asks for it otherwise), where no second factor works: that
  /// address, and the request the code answers. The instance takes the code
  /// only for the account's own address.
  Future<({String address, String request})> mailDeletionCode({
    required String language,
    String? address,
  }) async {
    final to =
        address?.trim() ??
        await addressHere() ??
        (throw const PasswordFailed(PasswordProblem.addressUnknown));
    return (
      address: to,
      request: await sendCode(
        to,
        language: language,
        purpose: MailCodePurpose.deletion,
      ),
    );
  }

  /// A new recovery phrase for the signed-in person's keys, to show; the
  /// instance takes it with [keepPhrase].
  Future<NewPhrase> newPhrase() async {
    final made = await _crypto.newPhrase(await _keysHere());
    return NewPhrase(made.phrase, made.recoveryKeys, made.recoveryProofKey);
  }

  /// [phrase] in place of the old recovery phrase, with the [password] and
  /// a [code] from an authenticator, as changing the password takes: the old
  /// phrase opens nothing any more. (A session and a code alone would let
  /// whoever holds a phone signed in set a phrase of their own, and with it
  /// a new password.)
  Future<void> keepPhrase(
    NewPhrase phrase, {
    required String password,
    required String code,
  }) async {
    await _gateway.setRecoveryKeys(
      await _ownerAnswer(
        password,
        purpose: srp.PasswordProofPurpose.newPhrase,
        digest: newPhraseDigestOf(
          phrase._recoveryKeys,
          phrase._recoveryProofKey,
        ),
        totpCode: code,
      ),
      keys: phrase._recoveryKeys,
      proofKey: phrase._recoveryProofKey,
    );
    _changed();
  }

  // Getting back in.

  /// Asks for the reset of a lost authenticator of the account [unlocked]
  /// signs into: the password's proof, and a [code] mailed for [request]
  /// or the recovery [phrase]. When it takes effect (72 hours on), with a
  /// mail to the address; signing in with a code meanwhile calls it off.
  Future<DateTime> resetAuthenticator(
    PasswordUnlocked unlocked, {
    required String language,
    String? request,
    String? code,
    String? phrase,
  }) async {
    protocol.KeyProofChallenge? keyChallenge;
    ByteData? signature;
    if (phrase != null) {
      keyChallenge = await _gateway.beginKeyProof(unlocked.address);
      // Opened only to say here, rather than on the instance, that the
      // phrase doesn't fit.
      await _openWithPhrase(keyChallenge, phrase);
      signature = await _crypto.signKeyProof(
        phrase,
        keyChallenge,
        instanceUrl: _gateway.instanceUrl,
      );
    }
    final challenge = await _challengeOf(unlocked);
    final answer = await _crypto.answer(
      unlocked._unlock,
      challenge,
      instanceUrl: _gateway.instanceUrl,
      purpose: srp.PasswordProofPurpose.authenticatorReset,
    );
    return await _gateway.resetAuthenticator(
      challenge,
      answer,
      address: unlocked.address,
      language: language,
      request: request,
      code: code,
      keyChallenge: keyChallenge,
      signature: signature,
    );
  }

  /// A new password with the recovery [phrase] for the account at
  /// [address], and a [totpCode] or [recoveryCode]: the keys stay. Every
  /// session of the account ends; this one is pending until [enter].
  Future<PendingSignIn> resetPassword({
    required String address,
    required String phrase,
    required String newPassword,
    String? totpCode,
    String? recoveryCode,
    required String language,
  }) async {
    final typed = address.trim();
    final challenge = await _gateway.beginKeyProof(typed);
    final keys = await _openWithPhrase(challenge, phrase);
    final password = await _crypto.newPassword(newPassword, keys);
    // The proof signs this password and this instance's base URL: nobody
    // between swaps in another, or relays it elsewhere.
    final signature = await _crypto.signKeyProof(
      phrase,
      challenge,
      instanceUrl: _gateway.instanceUrl,
      password: password,
    );
    final grant = await _waiting(
      () => _gateway.resetPassword(
        challenge,
        signature,
        password: password,
        totpCode: totpCode?.replaceAll(' ', ''),
        recoveryCode: recoveryCode,
        address: typed,
        language: language,
      ),
    );
    return PendingSignIn(
      grant: grant,
      address: typed,
      keys: keys,
      needsAuthenticator: false,
    );
  }

  /// Asks for the reset of the whole account at [address], a [code] mailed
  /// for [request] proving it: when it takes effect (72 hours on), with a
  /// mail; signing in with the password meanwhile calls it off.
  Future<DateTime> startAccountReset({
    required String address,
    required String language,
    required String request,
    required String code,
  }) => _gateway.startAccountReset(
    address: address.trim(),
    language: language,
    request: request,
    code: code,
  );

  /// The new password for an account reset that keeps the keys: the
  /// recovery [phrase] opens them (the account at [address]'s), and they are
  /// wrapped under [newPassword] and the same phrase.
  Future<NewAccountMaterial> keepKeys({
    required String address,
    required String phrase,
    required String newPassword,
  }) async {
    final challenge = await _gateway.beginKeyProof(address.trim());
    final keys = await _openWithPhrase(challenge, phrase);
    return await _crypto.keepingKeys(newPassword, keys, phrase: phrase);
  }

  /// Carries out the reset of the account at [address] once due, with
  /// [material] (new keys, [makePassword], or the old ones, [keepKeys]) and a
  /// new [code] mailed for [request]. Pending until an authenticator is set
  /// up and [enter].
  Future<PendingSignIn> completeAccountReset(
    NewAccountMaterial material, {
    required String address,
    required String request,
    required String code,
  }) async => PendingSignIn(
    grant: await _waiting(
      () => _gateway.completeAccountReset(
        material.setup,
        address: address.trim(),
        request: request,
        code: code,
      ),
    ),
    address: address.trim(),
    keys: material.keys,
    needsAuthenticator: true,
  );

  Future<UnlockedAccountKeys> _openWithPhrase(
    protocol.KeyProofChallenge challenge,
    String phrase,
  ) => _crypto.openWithPhrase(
    phrase,
    challenge.recoveryKeys,
    encryptionPublicKey: Uint8List.sublistView(challenge.encryptionPublicKey),
    signingPublicKey: Uint8List.sublistView(challenge.signingPublicKey),
  );

  String _signedIn() => switch (_auth.status) {
    SignedIn(:final authUserId) => authUserId,
    SignedOut() || Waiting() => throw StateError('Nobody is signed in.'),
  };

  /// What [call] gives; a wait for the instance's operator in its place
  /// (Halkyon's ADR 0021, D31) is kept as the device's, its wait
  /// screen in place of the sheet, and thrown on.
  Future<T> _waiting<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AccountWaits catch (waits) {
      await _auth.wait(waits.wait);
      rethrow;
    }
  }

  Future<UnlockedAccountKeys> _keysHere() async =>
      await _keys.read(_signedIn()) ??
      (throw const PasswordFailed(PasswordProblem.keysMissing));

  /// The address the signed-in person signed in with on this device, where
  /// it knows it: where a code by mail goes (deleting an account whose
  /// second factor doesn't work), which the sheet asks for otherwise.
  Future<String?> addressHere() => _addresses.of(_signedIn());
}
