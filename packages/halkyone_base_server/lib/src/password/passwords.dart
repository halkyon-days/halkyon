import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/admission/admission.dart';
import 'package:halkyone_base_server/src/auth/email.dart';
import 'package:halkyone_base_server/src/auth/identified.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/account_resets.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/password_config.dart';
import 'package:halkyone_base_server/src/password/second_factor_waits.dart';
import 'package:halkyone_base_server/src/password/totp_secrets.dart';
import 'package:halkyone_base_server/src/profile/first_handle.dart';
import 'package:halkyone_base_server/src/register/people.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:halkyone_base_server/src/srp/srp_group.dart';
import 'package:halkyone_base_server/src/srp/srp_math.dart';
import 'package:halkyone_base_server/src/srp/srp_server.dart';
import 'package:halkyone_base_server/src/totp/recovery_codes.dart';
import 'package:halkyone_base_server/src/totp/totp.dart';
import 'package:meta/meta.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Signing in with a password and TOTP, the register's side (ADR 0017): an
// account's password as SRP-6a's verifier with the account's keys beside it,
// the two steps of signing in, and the second factor every sign-in needs.
// Everything here runs on the instance's register (ADR 0016); its members
// forward to it through `AccountRegister`.
//
// An address nobody has (or whose account has no password) is answered as
// an account's would be: a salt, costs and B made from the instance's decoy
// key and the address's hash, the same queries and the same arithmetic, and
// in the second step the same refusal a wrong password gets. So nobody
// learns from signing in whether an address has an account here.

/// Serverpod's name for password sign-in on session rows.
const passwordMethod = 'password';

/// How long a step a device began (SRP's B, a nonce to sign) waits for its
/// second step; it is taken once, either way.
const signInChallengeLifetime = Duration(minutes: 2);

/// The group Halkyon signs in with.
final passwordGroup = SrpGroup.rfc5054Group3072;

/// Argon2id as libsodium names its version 1.3: the only algorithm taken.
const _kdfAlgorithm = 'argon2id13';

/// Argon2id's costs new passwords take on devices, as halkyone_keys'
/// `PasswordKdf.current`: the costs a decoy answers, so they must move with
/// it.
final newPasswordCosts = PasswordCosts(
  algorithm: _kdfAlgorithm,
  opsLimit: 3,
  memLimit: 64 * 1024 * 1024,
);

/// The bounds of the costs an account may have: halkyone_keys'
/// `PasswordKdf.minimum` below, and above what no phone manages.
const _minOpsLimit = 3;
const _maxOpsLimit = 16;
const _minMemLimit = 64 * 1024 * 1024;
const _maxMemLimit = 1024 * 1024 * 1024;

/// Argon2id's salt, as libsodium makes it.
const _saltLength = 16;

/// X25519's and Ed25519's public keys.
const _publicKeyLength = 32;

/// XChaCha20-Poly1305's nonce.
const _wrappingNonceLength = 24;

/// The account's private keys wrapped (halkyone_keys' `WrappedAccountKeys`):
/// X25519's secret key (32 bytes) and Ed25519's (64), with Poly1305's tag
/// (16).
const wrappedKeysLength = 32 + 64 + 16;

/// How many sign-ins one address begins from one network (IP address) in
/// an hour: every one is a guess at the password and the code. Counted per
/// address and network (the second reading's M3), so whoever knows an
/// address and fills its count from their network holds back no other
/// network, the owner's among them; [_proofsPerAddress] bounds the
/// guesses many networks together make.
final _beginsPerAddressAndNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'password_sign_in',
    source: 'begins_per_address_and_network',
    maxAttempts: 10,
    timeframe: const Duration(hours: 1),
  ),
);

/// How many proofs for one address are checked in an hour, from every
/// network, whatever their outcome (wrong passwords, right ones, recovery
/// phrases' signatures, an address nobody has alike): each is recorded
/// before it is checked, so sign-ins begun ahead from many networks get no
/// more checked (the re-review's second finding), and a right password
/// counts as a wrong one, so reaching the ceiling tells nobody which it
/// was. Past it, no proof is checked and no sign-in begins for the address
/// anywhere until the hour has passed. 30: an owner rarely proves twice an
/// hour, so only guessing reaches it; whoever guesses from many networks
/// makes at most 30 guesses an hour (720 a day) against a password of 12
/// characters or more, with TOTP behind it; and holding an owner out takes
/// 30 proofs an hour, from at least three networks, without end. Longer
/// windows would outlive the hourly pruning of the limits' notes
/// (`forgetOldSignUpAttempts`). Proofs while signed in (`OwnerProof`: a
/// change, a new phrase, deletion, the authenticators) count per session
/// instead, where the session is (`asOwnerProofTry`).
final _proofsPerAddress = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'password_sign_in',
    source: 'proofs_per_address',
    maxAttempts: 30,
    timeframe: _proofsWindow,
  ),
);

/// [_proofsPerAddress]' window: how long its ceiling holds an owner out.
const _proofsWindow = Duration(hours: 1);

/// How many sign-ins and proofs of the recovery phrase one network (IP
/// address) begins in an hour.
final _beginsPerNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'password_sign_in',
    source: 'begins_per_network',
    maxAttempts: 30,
    timeframe: const Duration(hours: 1),
  ),
);

/// How many proofs of the recovery phrase one address begins from one
/// network in an hour; every proof checked counts toward
/// [_proofsPerAddress] too.
final _keyProofsPerAddressAndNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'password_sign_in',
    source: 'key_proofs_per_address_and_network',
    maxAttempts: 5,
    timeframe: const Duration(hours: 1),
  ),
);

/// Refused ([PasswordRefusal.tooManyAttempts]) once [hash]'s address had
/// [_proofsPerAddress]' proofs checked in the last hour: an early refusal,
/// before a sign-in or a proof begins.
Future<void> _refuseAddressProvingTooOften(Session session, String hash) async {
  if (await _proofsPerAddress.countAttempts(session, key: hash) >=
      _proofsPerAddress.config.maxAttempts) {
    _heldOut(session, hash);
  }
}

/// Refuses ([PasswordRefusal.tooManyAttempts]) a proof or sign-in for
/// [hash]'s address past [_proofsPerAddress]' ceiling, the owner held out
/// for its hour: the account's resets are pushed out past it (the full
/// reading's H1), so whoever filled the ceiling can't carry one out
/// meanwhile.
///
/// The push runs after the refusal, on a session of its own (the short
/// reading's L1): an account with a waiting reset writes it, and a write's
/// commit waits for the database's log to reach the disk, so done within
/// the request, how long the refusal took would tell whether the address
/// has an account with a reset waiting. Off the request's path, the
/// refusal answers alike for every address.
Never _heldOut(Session session, String hash) {
  final pushing = _pushOutResetsOf(
    session.serverpod,
    hash,
    clock.now().toUtc().add(_proofsWindow),
  );
  _holdOuts.add(pushing);
  unawaited(pushing.whenComplete(() => _holdOuts.remove(pushing)));
  throw refusedFor(PasswordRefusal.tooManyAttempts);
}

/// The pushes [_heldOut] began, until they end.
final _holdOuts = <Future<void>>{};

/// Pushes the resets of [hash]'s account, if any, out to [heldOutUntil]
/// ([pushOutResets]), on a session of its own: the request's closes first.
/// It logs, so a failure is written.
Future<void> _pushOutResetsOf(
  Serverpod pod,
  String hash,
  DateTime heldOutUntil,
) async {
  final session = await pod.createSession();
  try {
    // SELECT * FROM "email_identity" WHERE "addressHash" = $1
    final identity = await EmailIdentity.db.findFirstRow(
      session,
      where: (t) => t.addressHash.equals(hash),
    );
    if (identity != null) {
      await pushOutResets(session, identity.authUserId, heldOutUntil);
    }
  } on Object catch (error) {
    session.log(
      'Pushing resets out failed: ${error.runtimeType}',
      level: LogLevel.warning,
    );
  } finally {
    await session.close();
  }
}

/// Waits for the pushes [_heldOut] began: tests do.
@visibleForTesting
Future<void> holdOutsCounted() => Future.wait([..._holdOuts]);

/// Counts a proof for [hash]'s address about to be checked; refused
/// ([PasswordRefusal.tooManyAttempts]) past [_proofsPerAddress]' ceiling.
Future<void> _countProof(Session session, String hash) async {
  if (!await _proofsPerAddress.tryRecordAttempt(session, key: hash)) {
    _heldOut(session, hash);
  }
}

PasswordRefusedException refusedFor(PasswordRefusal reason) =>
    PasswordRefusedException(reason: reason);

/// [pod]'s keys for password sign-in; refused ([PasswordRefusal.unavailable])
/// where it has none ([passwordSignInAvailable]).
PasswordKeys requirePasswordKeys(Serverpod pod) => passwordSignInAvailable(pod)
    ? passwordKeysOf(pod)!
    : throw refusedFor(PasswordRefusal.unavailable);

/// Whether [person] signs in with a password: they have one, and an
/// authenticator was confirmed ([hadConfirmedAuthenticator]; ADR 0017).
/// Then a code by mail no longer signs into their account, also while a
/// reset leaves it without one.
Future<bool> signsInWithPassword(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) async =>
    // SELECT count(*) FROM "account_password" WHERE "authUserId" = $1
    await AccountPassword.db.count(
          session,
          where: (t) => t.authUserId.equals(person),
          transaction: transaction,
        ) >
        0 &&
    await hadConfirmedAuthenticator(session, person, transaction: transaction);

/// Whether [person]'s account had a confirmed authenticator: it has one, or
/// a reset of its authenticators stands (waiting, or carried out with none
/// confirmed since, which leaves its `account_reset` row until one is; the
/// account's reset carried out leaves one too). Such an account's password
/// is set up for good: a session alone never replaces it ([setPassword]),
/// and a code by mail never signs in in place of its second factor
/// ([completePasswordSignIn]), as the 72 hours of a reset would otherwise
/// be skipped by whoever has the mailbox. A reset of the whole account
/// waiting doesn't count: it may wait on a setup never finished, whose
/// owner still signs in with the password and a code by mail.
Future<bool> hadConfirmedAuthenticator(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) async =>
    await hasConfirmedAuthenticator(
      session,
      person,
      transaction: transaction,
    ) ||
    // SELECT count(*) FROM "account_reset"
    //   WHERE "authUserId" = $1 AND "kind" = 'authenticator'
    await AccountReset.db.count(
          session,
          where: (t) =>
              t.authUserId.equals(person) &
              t.kind.equals(AccountResetKind.authenticator),
          transaction: transaction,
        ) >
        0;

/// Whether [person] has an authenticator a code from was accepted.
Future<bool> hasConfirmedAuthenticator(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) async =>
    // SELECT count(*) FROM "totp_authenticator"
    //   WHERE "authUserId" = $1 AND "confirmedAt" IS NOT NULL
    await TotpAuthenticator.db.count(
      session,
      where: (t) => t.authUserId.equals(person) & t.confirmedAt.notEquals(null),
      transaction: transaction,
    ) >
    0;

/// Whether [costs] are Argon2id's within the bounds an account may have.
bool _areCosts(PasswordCosts costs) =>
    costs.algorithm == _kdfAlgorithm &&
    costs.opsLimit >= _minOpsLimit &&
    costs.opsLimit <= _maxOpsLimit &&
    costs.memLimit >= _minMemLimit &&
    costs.memLimit <= _maxMemLimit;

/// Whether [keys] are the account's private keys as halkyone_keys wraps them.
bool _areWrappedKeys(WrappedKeys keys) =>
    keys.nonce.lengthInBytes == _wrappingNonceLength &&
    keys.cipherText.lengthInBytes == wrappedKeysLength;

/// Whether [keys] are the account's private keys as halkyone_keys wraps them:
/// a nonce and both keys sealed, of their lengths.
bool isWrappedKeys(WrappedKeys keys) => _areWrappedKeys(keys);

/// Whether [key] is as long as an X25519 or Ed25519 public key.
bool isPublicKey(ByteData key) => key.lengthInBytes == _publicKeyLength;

/// Whether [verifier] is SRP's v, padded to N's length: 1 < v < N. Outside,
/// it would make every password right, or none.
bool _isVerifier(ByteData verifier) {
  if (verifier.lengthInBytes != passwordGroup.length) {
    return false;
  }
  final value = numberOf(Uint8List.sublistView(verifier));
  return value > BigInt.one && value < passwordGroup.n;
}

/// Whether [setup] is a password's setup this register takes.
bool isPasswordSetup(PasswordSetup setup) =>
    setup.salt.lengthInBytes == _saltLength &&
    _areCosts(setup.costs) &&
    _isVerifier(setup.verifier) &&
    setup.encryptionPublicKey.lengthInBytes == _publicKeyLength &&
    setup.signingPublicKey.lengthInBytes == _publicKeyLength &&
    _areWrappedKeys(setup.passwordKeys) &&
    _areWrappedKeys(setup.recoveryKeys) &&
    setup.recoveryProofKey.lengthInBytes == _publicKeyLength;

/// Whether [password] is a new password this register takes.
bool isNewPassword(NewPassword password) =>
    password.salt.lengthInBytes == _saltLength &&
    _areCosts(password.costs) &&
    _isVerifier(password.verifier) &&
    _areWrappedKeys(password.passwordKeys);

/// [setup] as the row [person]'s password is kept in, made [now]; [row] the
/// one it replaces, if any.
AccountPassword passwordRowOf(
  UuidValue person,
  PasswordSetup setup, {
  required DateTime now,
  AccountPassword? row,
}) => AccountPassword(
  id: row?.id,
  authUserId: person,
  salt: setup.salt,
  kdfAlgorithm: setup.costs.algorithm,
  kdfOpsLimit: setup.costs.opsLimit,
  kdfMemLimit: setup.costs.memLimit,
  verifier: setup.verifier,
  encryptionPublicKey: setup.encryptionPublicKey,
  signingPublicKey: setup.signingPublicKey,
  passwordKeysNonce: setup.passwordKeys.nonce,
  passwordKeysCipherText: setup.passwordKeys.cipherText,
  recoveryKeysNonce: setup.recoveryKeys.nonce,
  recoveryKeysCipherText: setup.recoveryKeys.cipherText,
  recoveryProofKey: setup.recoveryProofKey,
  createdAt: row?.createdAt ?? now,
  updatedAt: now,
);

/// Gives [person] a password ([setup], ADR 0017). A password needs an
/// address, for resets: the person's own, which [code] proves anew for
/// [request] (mailed with `sendSignInCode` for
/// [EmailCodePurpose.firstPassword]), as a session alone sets no first
/// password (the fourth reading: whoever took one would make the account
/// theirs). Anyone without an address has no way in left to prove here (an
/// account left from before, ADR 0020, D25 and D36), and a session of
/// theirs alone would make the account a thief's. The account signs in with
/// the password only once an authenticator is confirmed; until then a new
/// setup replaces it, but never once one was ([hadConfirmedAuthenticator]:
/// after a reset, a new password comes through the recovery phrase or the
/// account's reset alone). An account without a handle takes [handle] with
/// it (ADR 0020, D28), its profile private until its person goes public;
/// one with a handle takes none.
///
/// Refused ([PasswordRefusedException]) where the instance has no password
/// sign-in, for a setup out of range, without an address of the person's or
/// without its code ([PasswordRefusal.wrongCredentials], before any code is
/// used), once the account has a password and had a confirmed authenticator
/// ([PasswordRefusal.passwordExists]); a handle missing where the account
/// has none, or given where it has one ([ProfileRefusal.handleInvalid]), and
/// one refused as saving a profile refuses it, counted as checking it is,
/// from [network] ([ProfileRefusedException], before any code is used); a
/// code's refusals as `proveAddressCode`'s, and another address than the
/// account's as email sign-in refuses it ([EmailSignInRefusedException]).
/// Nothing changes then.
Future<void> setPassword(
  Session session, {
  required UuidValue person,
  required PasswordSetup setup,
  UuidValue? request,
  String? code,
  String? handle,
  required String network,
  UuidValue? keepSession,
}) async {
  requirePasswordKeys(session.serverpod);
  if (!isPasswordSetup(setup)) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  // SELECT * FROM "email_identity" WHERE "authUserId" = $1
  final own = await EmailIdentity.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  if (own == null || request == null || code == null) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  if (await hasHandle(session, person) == (handle != null)) {
    throw ProfileRefusedException(reason: ProfileRefusal.handleInvalid);
  }
  if (handle != null) {
    if (await refusalOfNewHandle(
          session,
          handle,
          asker: person.uuid,
          network: network,
        )
        case final reason?) {
      throw ProfileRefusedException(reason: reason);
    }
  }
  final proven = await proveAddressCode(
    session,
    request: request,
    code: code,
    purpose: EmailCodePurpose.firstPassword,
  );
  if (proven != own.addressHash) {
    throw EmailSignInRefusedException(
      reason: EmailSignInRefusal.otherAddressLinked,
    );
  }
  try {
    final replaced = await session.db.transaction((transaction) async {
      // SELECT * FROM "email_identity" WHERE "authUserId" = $1
      final mine = await EmailIdentity.db.findFirstRow(
        session,
        where: (t) => t.authUserId.equals(person),
        transaction: transaction,
      );
      // The address went, or another came, since it was proved.
      if (mine == null) {
        throw refusedFor(PasswordRefusal.wrongCredentials);
      }
      if (mine.addressHash != proven) {
        throw EmailSignInRefusedException(
          reason: EmailSignInRefusal.otherAddressLinked,
        );
      }
      // SELECT * FROM "account_password" WHERE "authUserId" = $1
      final existing = await AccountPassword.db.findFirstRow(
        session,
        where: (t) => t.authUserId.equals(person),
        transaction: transaction,
      );
      final now = clock.now().toUtc();
      if (handle != null) {
        await insertFirstProfile(
          session,
          person,
          handle,
          now: now,
          transaction: transaction,
        );
      }
      if (existing == null) {
        // INSERT INTO "account_password" (…) VALUES (…)
        await AccountPassword.db.insertRow(
          session,
          passwordRowOf(person, setup, now: now),
          transaction: transaction,
        );
        return false;
      }
      if (await hadConfirmedAuthenticator(
        session,
        person,
        transaction: transaction,
      )) {
        throw refusedFor(PasswordRefusal.passwordExists);
      }
      // UPDATE "account_password" SET … WHERE "id" = $1 (the person's row)
      await AccountPassword.db.updateRow(
        session,
        passwordRowOf(person, setup, now: now, row: existing),
        transaction: transaction,
      );
      // A new password ends the account's other sessions, as every other
      // does (the full reading's L4): one signed in with the old would go
      // on, its keys too.
      await endSessionsEverywhere(
        session,
        person,
        keepSession: keepSession,
        transaction: transaction,
      );
      return true;
    });
    if (replaced) {
      await announceSessionsEnded(session, person);
    }
  } on DatabaseQueryException catch (error) {
    // The same person set one at the same moment, or someone took the
    // handle between the check and the write: a unique index refused it
    // (unique_violation).
    if (error.code == '23505') {
      throw _refusalOfUnique(error);
    }
    rethrow;
  }
}

/// What a unique index's refusal of an account's first password means: the
/// handle taken meanwhile, or a password set meanwhile.
Exception _refusalOfUnique(DatabaseQueryException error) =>
    error.constraintName == 'public_profile_handle_idx'
    ? ProfileRefusedException(reason: ProfileRefusal.handleTaken)
    : refusedFor(PasswordRefusal.passwordExists);

/// Signs up with the address [code] proves for [request] (mailed with
/// `sendSignInCode`), the password [setup] describes and [handle], without
/// a session (ADR 0017, ADR 0020's D26): an address nobody has becomes a
/// new account, identified, with the handle (its profile private until its
/// person goes public), whose ID is returned; an account with the address
/// and no password (one that signed in with codes by mail; no keys exist,
/// so nothing waits) takes the password, keeping its ID and everything it
/// has, and the handle where it has none (its own stays). Either way the
/// password signs in once an authenticator is confirmed, which the session
/// the caller issues sets up.
///
/// Refused ([PasswordRefusedException]) where the instance has no password
/// sign-in, for a setup out of range, and for an address whose account has
/// a password already ([PasswordRefusal.passwordExists]: it signs in with
/// it, or resets it); ([ProfileRefusedException]) for a handle refused as
/// saving a profile refuses it, counted as [checkSignUpHandle] counts it,
/// before the code is used, and taken between that check and the account
/// (the code used then); a code's refusals as `proveAddressCode`'s
/// ([EmailSignInRefusedException]); a new account, once the code proved
/// its address, as the instance's sign-ups are (Halkyon's ADR 0021,
/// D19: [SignUpRefusal.closed], [SignUpRefusal.tooManyWaiting]), the code
/// used then, as only it tells whether the address has an account. Nothing
/// changes then. Where sign-ups wait for approval, a new account waits as it
/// is made ([admitNewAccount]), and gets no session.
Future<UuidValue> signUpWithCode(
  Session session, {
  required UuidValue request,
  required String code,
  required PasswordSetup setup,
  required String handle,
  required String network,
}) async {
  requirePasswordKeys(session.serverpod);
  if (!isPasswordSetup(setup)) {
    throw refusedFor(PasswordRefusal.invalidSetup);
  }
  // Before the code is used, so one refused leaves it to type again; for an
  // account with a handle of its own too, so that nothing tells whether
  // the address has one.
  if (await refusalOfNewHandle(
        session,
        handle,
        asker: request.uuid,
        network: network,
      )
      case final reason?) {
    throw ProfileRefusedException(reason: reason);
  }
  final proven = await proveAddressCode(
    session,
    request: request,
    code: code,
    purpose: EmailCodePurpose.signUp,
  );
  try {
    return await session.db.transaction((transaction) async {
      // SELECT * FROM "email_identity" WHERE "addressHash" = $1
      final identity = await EmailIdentity.db.findFirstRow(
        session,
        where: (t) => t.addressHash.equals(proven),
        transaction: transaction,
      );
      final now = clock.now().toUtc();
      final UuidValue person;
      if (identity == null) {
        person = const Uuid().v7obj();
        await ensurePerson(
          session,
          person,
          scopes: {identified},
          transaction: transaction,
        );
        await admitNewAccount(session, person, transaction: transaction);
        // INSERT INTO "email_identity" ("authUserId", "addressHash",
        //   "createdAt") VALUES ($1, $2, $3)
        await EmailIdentity.db.insertRow(
          session,
          EmailIdentity(
            authUserId: person,
            addressHash: proven,
            createdAt: now,
          ),
          transaction: transaction,
        );
        await insertFirstProfile(
          session,
          person,
          handle,
          now: now,
          transaction: transaction,
        );
      } else {
        person = identity.authUserId;
        // SELECT count(*) FROM "account_password" WHERE "authUserId" = $1
        if (await AccountPassword.db.count(
              session,
              where: (t) => t.authUserId.equals(person),
              transaction: transaction,
            ) >
            0) {
          throw refusedFor(PasswordRefusal.passwordExists);
        }
        // An address's person is identified already, as email sign-in
        // left them.
        await grantIdentified(session, person, transaction: transaction);
        if (!await hasHandle(session, person, transaction: transaction)) {
          await insertFirstProfile(
            session,
            person,
            handle,
            now: now,
            transaction: transaction,
          );
        }
      }
      // INSERT INTO "account_password" (…) VALUES (…)
      await AccountPassword.db.insertRow(
        session,
        passwordRowOf(person, setup, now: now),
        transaction: transaction,
      );
      return person;
    });
  } on DatabaseQueryException catch (error) {
    // The same address signed up at the same moment, or someone took the
    // handle between the check and the write: a unique index refused it
    // (unique_violation).
    if (error.code == '23505') {
      throw _refusalOfUnique(error);
    }
    rethrow;
  }
}

/// Whether someone signing up with the code mailed for [request]
/// ([EmailCodePurpose.signUp]) could take [handle], while the code is on its
/// way (ADR 0020, D29): null where they could, else why not, as saving a
/// profile would refuse it. For the app to say so while it is typed;
/// [signUpWithCode] checks again. Counted with every answer about a handle,
/// for the request and from [network] (`countHandleCheck`: 30 and 60 an
/// hour, [ProfileRefusal.tooManyHandleChecks]), as each tells which handles
/// exist. Refused ([PasswordRefusedException]) where the instance has no
/// password sign-in, and ([EmailSignInRefusal.codeExpired]) where no such
/// code waits: used, past its time or asked for something else.
Future<ProfileRefusal?> checkSignUpHandle(
  Session session, {
  required UuidValue request,
  required String handle,
  required String network,
}) async {
  requirePasswordKeys(session.serverpod);
  if (!await codeWaits(
    session,
    request: request,
    purpose: EmailCodePurpose.signUp,
  )) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.codeExpired);
  }
  return await refusalOfNewHandle(
    session,
    handle,
    asker: request.uuid,
    network: network,
  );
}

/// Writes [password] (a change, or a reset keeping the keys) over [row]'s
/// password alone: the salt, the costs, the verifier and the keys wrapped
/// under it. Never the row's other columns, which [row] may
/// hold as they were before a change made meanwhile (a new phrase) that
/// must stay.
Future<void> writeNewPassword(
  Session session,
  AccountPassword row,
  NewPassword password, {
  Transaction? transaction,
}) =>
    // UPDATE "account_password" SET "salt" = $1, "kdfAlgorithm" = $2,
    //   "kdfOpsLimit" = $3, "kdfMemLimit" = $4, "verifier" = $5,
    //   "passwordKeysNonce" = $6,
    //   "passwordKeysCipherText" = $7, "sessionEndedForProofsAt" = NULL,
    //   "updatedAt" = $8 WHERE "id" = $9
    // (a new password answers the warning of a session ended for its
    // proofs: whoever tried the old one no longer knows it).
    AccountPassword.db.updateRow(
      session,
      row.copyWith(
        salt: password.salt,
        kdfAlgorithm: password.costs.algorithm,
        kdfOpsLimit: password.costs.opsLimit,
        kdfMemLimit: password.costs.memLimit,
        verifier: password.verifier,
        passwordKeysNonce: password.passwordKeys.nonce,
        passwordKeysCipherText: password.passwordKeys.cipherText,
        // A generated copyWith tells an explicit null (clear it) from no
        // argument (keep it).
        sessionEndedForProofsAt: null,
        updatedAt: clock.now().toUtc(),
      ),
      columns: (t) => [
        t.salt,
        t.kdfAlgorithm,
        t.kdfOpsLimit,
        t.kdfMemLimit,
        t.verifier,
        t.passwordKeysNonce,
        t.passwordKeysCipherText,
        t.sessionEndedForProofsAt,
        t.updatedAt,
      ],
      transaction: transaction,
    );

/// The first step of signing in with a password: SRP's B for the account
/// with [address], with its salt and costs, all alike for an address nobody
/// has (see above). At most 10 sign-ins begin for an address and 30 from a
/// [network] in an hour ([PasswordRefusal.tooManyAttempts]).
Future<PasswordChallenge> beginPasswordSignIn(
  Session session, {
  required String address,
  required String network,
}) async {
  final pod = session.serverpod;
  final keys = requirePasswordKeys(pod);
  final hash = _hashOfTyped(pod, address);
  // The address first: a sign-in it can't begin takes nothing of the
  // network's.
  if (!await _beginsPerAddressAndNetwork.tryRecordAttempt(
        session,
        key: '$hash|$network',
      ) ||
      !await _beginsPerNetwork.tryRecordAttempt(session, key: network)) {
    throw refusedFor(PasswordRefusal.tooManyAttempts);
  }
  // The address's ceiling after the network's limits, which hold a flood
  // back before it costs the ceiling's queries (the reading of the fixes).
  await _refuseAddressProvingTooOften(session, hash);
  // Both, always: an account's sign-in takes as long as a decoy's.
  final decoy = _decoyAccount(keys.decoyKey, hash);
  final password = await _passwordWithAddress(session, hash);
  final verifier = password == null
      ? decoy.verifier
      : numberOf(Uint8List.sublistView(password.verifier));
  final challenge = srpChallenge(passwordGroup, verifier);
  // INSERT INTO "sign_in_challenge" (…) VALUES (…)
  final kept = await SignInChallenge.db.insertRow(
    session,
    SignInChallenge(
      authUserId: password?.authUserId,
      purpose: SignInChallengePurpose.password,
      addressHash: hash,
      secret: challenge.secret.toRadixString(16),
      serverValue: challenge.publicValue.toRadixString(16),
      createdAt: clock.now().toUtc(),
    ),
  );
  return PasswordChallenge(
    challenge: kept.id!,
    salt: password?.salt ?? ByteData.sublistView(decoy.salt),
    costs: password == null ? newPasswordCosts : costsOf(password),
    serverValue: ByteData.sublistView(
      padded(challenge.publicValue, passwordGroup.length),
    ),
  );
}

/// The second step: the device's A ([clientValue]) and proof M1
/// ([clientProof]) for [challenge], with a TOTP code from one of the
/// account's authenticators or one of its recovery codes. Accepted, the
/// account with SRP's M2 for the device and its keys as the register keeps
/// them; the caller issues the session.
///
/// A setup never finished (a password, never a confirmed authenticator:
/// [hadConfirmedAuthenticator]) signs in with a [code] mailed for
/// [request] to the address the sign-in began with in place of the second
/// factor, until an authenticator is confirmed; it calls off a reset of the
/// account waiting, as any sign-in with the password does. For any other
/// account a code by mail is no second factor, and is left unused.
///
/// [address] and [language]: the address the sign-in began with, as the
/// device typed it, checked before any code (the owner is mailed should
/// codes come to wait; the instance keeps no address).
///
/// Refused ([PasswordRefusedException]) for a challenge unknown, used or
/// older than [signInChallengeLifetime]; for a wrong password, an address
/// nobody has, [address] not the one begun with, a wrong or used code, a
/// code by mail to another address, all alike
/// ([PasswordRefusal.wrongCredentials]); and only once the password
/// proved right, for an account whose authenticator isn't confirmed yet
/// (without a code by mail) or whose reset hasn't taken effect when no code
/// came ([secondFactor]); a code by mail's own refusals as
/// `proveAddressCode`'s ([EmailSignInRefusedException]).
Future<PasswordProof> completePasswordSignIn(
  Session session, {
  required UuidValue challenge,
  required ByteData clientValue,
  required ByteData clientProof,
  String? totpCode,
  String? recoveryCode,
  UuidValue? request,
  String? code,
  required String instanceUrl,
  required String address,
  required String language,
}) async {
  final keys = requirePasswordKeys(session.serverpod);
  final proved = await provePassword(
    session,
    keys,
    challenge: challenge,
    clientValue: clientValue,
    clientProof: clientProof,
    instanceUrl: instanceUrl,
  );
  // Before any code is checked.
  final notice = requireNoticeTo(
    session.serverpod,
    proved.addressHash,
    typed: address,
    language: language,
  );
  final account = proved.password.authUserId;
  final SecondFactorPassed passed;
  if (request != null &&
      code != null &&
      !await hadConfirmedAuthenticator(session, account)) {
    final proven = await proveAddressCode(
      session,
      request: request,
      code: code,
      purpose: EmailCodePurpose.finishSetup,
    );
    if (proven != proved.addressHash) {
      throw refusedFor(PasswordRefusal.wrongCredentials);
    }
    await _callOffResets(session, account);
    passed = (needsAuthenticator: true, sessionsEndedBefore: null);
  } else {
    passed = await secondFactor(
      session,
      keys,
      account,
      totpCode: totpCode,
      recoveryCode: recoveryCode,
      notice: notice,
    );
  }
  final password = proved.password;
  return PasswordProof(
    account: password.authUserId,
    serverProof: ByteData.sublistView(proved.serverProof),
    encryptionPublicKey: password.encryptionPublicKey,
    signingPublicKey: password.signingPublicKey,
    passwordKeys: WrappedKeys(
      nonce: password.passwordKeysNonce,
      cipherText: password.passwordKeysCipherText,
    ),
    needsAuthenticator: passed.needsAuthenticator,
    sessionsEndedBefore: passed.sessionsEndedBefore,
    sessionEndedForProofsAt: password.sessionEndedForProofsAt,
  );
}

/// The first step of [person] proving their password while signed in
/// (`OwnerProof`, for a change of how the account is secured): SRP's B for
/// their account, with its salt and costs. Beginning counts nothing, toward
/// the address or the account (the re-review's fifth finding, the third
/// reading's third: a stolen session spending a count of changes begun held
/// its owner out of them); the proofs that fail count against the session
/// that sent them (`asOwnerProofTry`). Its challenge is for a change alone
/// ([SignInChallengePurpose.change]): no sign-in takes it, and a change
/// takes no sign-in's. Refused for someone without a password
/// ([PasswordRefusal.noPassword]).
Future<PasswordChallenge> beginPasswordChange(
  Session session, {
  required UuidValue person,
}) async {
  requirePasswordKeys(session.serverpod);
  // SELECT * FROM "email_identity" WHERE "authUserId" = $1
  final identity = await EmailIdentity.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  final password = await _passwordOf(session, person);
  if (identity == null || password == null) {
    throw refusedFor(PasswordRefusal.noPassword);
  }
  final challenge = srpChallenge(
    passwordGroup,
    numberOf(Uint8List.sublistView(password.verifier)),
  );
  // INSERT INTO "sign_in_challenge" (…) VALUES (…)
  final kept = await SignInChallenge.db.insertRow(
    session,
    SignInChallenge(
      authUserId: person,
      purpose: SignInChallengePurpose.change,
      addressHash: identity.addressHash,
      secret: challenge.secret.toRadixString(16),
      serverValue: challenge.publicValue.toRadixString(16),
      createdAt: clock.now().toUtc(),
    ),
  );
  return PasswordChallenge(
    challenge: kept.id!,
    salt: password.salt,
    costs: costsOf(password),
    serverValue: ByteData.sublistView(
      padded(challenge.publicValue, passwordGroup.length),
    ),
  );
}

/// What SRP's second step proved: the account's password row, M2, and the
/// keyed hash of the address the sign-in began with.
typedef PasswordProved = ({
  AccountPassword password,
  Uint8List serverProof,
  String addressHash,
});

/// Takes [challenge] (once) and checks the device's proof against it, as
/// [completePasswordSignIn] and the reset of a lost authenticator do; SRP's
/// identity is [passwordIdentity] of the challenge's ID (so nobody learns an
/// account's ID from its address) and of the [instanceUrl] the device
/// addressed (`deviceInstanceUrl`, or the one a member names), so a proof
/// a hostile instance relays here never counts; and of what the proof is
/// for ([proofPurpose]) with the [digest] of what it sets, which the caller
/// works out from its own call, so a proof made for one purpose or one
/// change never counts for another. Refusals as [completePasswordSignIn]'s,
/// but for the second factor.
Future<PasswordProved> provePassword(
  Session session,
  PasswordKeys keys, {
  required UuidValue challenge,
  required ByteData clientValue,
  required ByteData clientProof,
  required String instanceUrl,
  SignInChallengePurpose purpose = SignInChallengePurpose.password,
  PasswordProofPurpose proofPurpose = PasswordProofPurpose.signIn,
  List<int> digest = const [],
}) async {
  final kept = await takeChallenge(session, challenge, purpose);
  // Counted before it is checked, whatever its outcome (a change's per
  // session, by the endpoint the session asked: `asOwnerProofTry`).
  if (purpose == SignInChallengePurpose.password) {
    await _countProof(session, kept.addressHash);
  }
  final decoy = _decoyAccount(keys.decoyKey, kept.addressHash);
  final password = await _passwordOf(session, kept.authUserId);
  final clientBytes = Uint8List.sublistView(clientValue);
  final verification = srpVerify(
    passwordGroup,
    identity: passwordIdentity(
      challenge,
      instanceUrl,
      purpose: proofPurpose,
      digest: digest,
    ),
    salt: password == null ? decoy.salt : Uint8List.sublistView(password.salt),
    verifier: password == null
        ? decoy.verifier
        : numberOf(Uint8List.sublistView(password.verifier)),
    challenge: SrpChallenge.kept(
      secret: BigInt.parse(kept.secret, radix: 16),
      publicValue: BigInt.parse(kept.serverValue!, radix: 16),
    ),
    // Longer than N it is no number of the group; as long as N it is
    // checked to be one.
    clientValue: clientBytes.length > passwordGroup.length
        ? BigInt.zero
        : numberOf(clientBytes),
    clientProof: Uint8List.sublistView(clientProof),
  );
  if ((verification, password) case (
    SrpAccepted(:final serverProof),
    final password?,
  )) {
    return (
      password: password,
      serverProof: serverProof,
      addressHash: kept.addressHash,
    );
  }
  throw refusedFor(PasswordRefusal.wrongCredentials);
}

/// Takes the challenge [id] for [purpose]: deletes it and returns it, so no
/// challenge is answered twice. Refused ([PasswordRefusal.challengeExpired])
/// for one unknown, taken before, or older than [signInChallengeLifetime].
Future<SignInChallenge> takeChallenge(
  Session session,
  UuidValue id,
  SignInChallengePurpose purpose,
) async {
  // DELETE FROM "sign_in_challenge" WHERE "id" = $1 AND "purpose" = $2
  //   RETURNING *
  final taken = await SignInChallenge.db.deleteWhere(
    session,
    where: (t) => t.id.equals(id) & t.purpose.equals(purpose),
  );
  final challenge = taken.firstOrNull;
  if (challenge == null ||
      clock.now().isAfter(challenge.createdAt.add(signInChallengeLifetime))) {
    throw refusedFor(PasswordRefusal.challengeExpired);
  }
  return challenge;
}

/// What a second factor that passed says: whether the account must now
/// set up an authenticator, and, where a reset of its authenticators was
/// carried out by it, the moment every session of the account made before
/// ended (the fourth reading): the session the caller issues comes after it
/// (`issueSessionAfter`).
typedef SecondFactorPassed = ({
  bool needsAuthenticator,
  DateTime? sessionsEndedBefore,
});

/// Checks the second factor of a sign-in whose password (or recovery
/// phrase) proved right for [account], and returns whether the account must
/// now set up an authenticator.
///
/// A code from one of its confirmed authenticators ([totpCode]; each step's
/// code once, kept with a conditional update so two sign-ins can't both use
/// it) or one of its recovery codes ([recoveryCode], deleted as it is used)
/// signs in, and calls off every reset waiting (ADR 0017, D3). Without
/// either, only a reset of the authenticators that took effect signs in: it
/// is carried out then (the authenticators and recovery codes go), and the
/// account must set one up again; until one is confirmed, the password
/// alone signs in, and calls off a reset of the account waiting (its owner
/// is back). Refused ([PasswordRefusedException]): an account without
/// a confirmed authenticator (and no reset), [PasswordRefusal.setupIncomplete];
/// no code while a reset waits, [PasswordRefusal.notDue]; while codes
/// wait, [PasswordRefusal.codesWait]; anything else,
/// [PasswordRefusal.wrongCredentials]. Every code is counted as it is
/// tried ([takeCodeAttempt]), apart for each [path] it came by (after the
/// password, or the recovery phrase: the full reading's M3); [notice] tells
/// the owner as a wait begins.
Future<SecondFactorPassed> secondFactor(
  Session session,
  PasswordKeys keys,
  UuidValue account, {
  String? totpCode,
  String? recoveryCode,
  required CodesWaitNotice notice,
  SecondFactorPath path = SecondFactorPath.password,
}) async {
  final now = clock.now().toUtc();
  final confirmed = await confirmedAuthenticatorsOf(session, account);
  // SELECT * FROM "account_reset" WHERE "authUserId" = $1 AND "kind" = $2
  var reset = await AccountReset.db.findFirstRow(
    session,
    where: (t) =>
        t.authUserId.equals(account) &
        t.kind.equals(AccountResetKind.authenticator),
  );
  // Not carried out (an authenticator still confirmed) a week after it took
  // effect, it lapsed (the full reading's M2): as never asked.
  if (reset != null && confirmed.isNotEmpty && resetLapsed(reset, now)) {
    // DELETE FROM "account_reset" WHERE "id" = $1
    await AccountReset.db.deleteRow(session, reset);
    reset = null;
  }
  final resetTookEffect = reset != null && !reset.takesEffectAt.isAfter(now);
  final totp = totpCode?.trim() ?? '';
  final recovery = recoveryCode?.trim() ?? '';
  if (confirmed.isEmpty) {
    // Carried out before (or after the account's reset): nothing to delete,
    // and an authenticator enrolled since stays to be confirmed.
    if (resetTookEffect) {
      await _callOffAccountReset(session, account);
      return (needsAuthenticator: true, sessionsEndedBefore: null);
    }
    throw refusedFor(PasswordRefusal.setupIncomplete);
  }
  if (totp.isNotEmpty || recovery.isNotEmpty) {
    final waitBegan = await takeCodeAttempt(session, account, path: path);
    if (totp.isNotEmpty
        ? await acceptTotpCode(session, keys, confirmed, totp)
        : await _useRecoveryCode(session, keys, account, recovery)) {
      await clearRefusedCodes(session, account);
      await _callOffResets(session, account);
      return (needsAuthenticator: false, sessionsEndedBefore: null);
    }
    await noticeCodesWait(session, waitBegan, notice: notice);
  } else if (resetTookEffect) {
    final endedBefore = await _carryOutAuthenticatorReset(session, account);
    await _callOffAccountReset(session, account);
    await announceSessionsEnded(session, account);
    return (needsAuthenticator: true, sessionsEndedBefore: endedBefore);
  } else if (reset != null) {
    throw PasswordRefusedException(
      reason: PasswordRefusal.notDue,
      takesEffectAt: reset.takesEffectAt,
    );
  }
  throw refusedFor(PasswordRefusal.wrongCredentials);
}

/// Checks the code a signed-in owner sent with their password's proof
/// (`OwnerProof`, the third reading): a [totpCode] from one of [account]'s
/// confirmed authenticators (each step's once) or one of its recovery codes
/// ([recoveryCode], used up). Accepted, every reset waiting is called off:
/// the owner proved the password and a code. Never counted toward the
/// account's waits, nor refused while they run: those hold sign-ins back,
/// and whoever knows the password would otherwise hold a signed-in owner
/// out of changing it (the third reading's second finding); a signed-in
/// session's wrong proofs count against it instead (`asOwnerProofTry`).
///
/// Refused ([PasswordRefusedException]), once the password proved right:
/// an account without a confirmed authenticator
/// ([PasswordRefusal.setupIncomplete]); a missing, wrong or used code
/// ([PasswordRefusal.wrongCredentials]).
Future<void> ownersCode(
  Session session,
  PasswordKeys keys,
  UuidValue account, {
  String? totpCode,
  String? recoveryCode,
}) async {
  final confirmed = await confirmedAuthenticatorsOf(session, account);
  if (confirmed.isEmpty) {
    throw refusedFor(PasswordRefusal.setupIncomplete);
  }
  final totp = totpCode?.trim() ?? '';
  final recovery = recoveryCode?.trim() ?? '';
  final accepted = totp.isNotEmpty
      ? await acceptTotpCode(session, keys, confirmed, totp)
      : recovery.isNotEmpty &&
            await _useRecoveryCode(session, keys, account, recovery);
  if (!accepted) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  await _callOffResets(session, account);
}

/// Whether [person]'s second factor works: they have a confirmed
/// authenticator, and no reset of the authenticators took effect. Where
/// none does, deleting the account takes a code by mail in its place
/// (`requireOwnerToDelete`), which the app learns from `SignInWays`.
Future<bool> secondFactorWorks(Session session, UuidValue person) async {
  if (!await hasConfirmedAuthenticator(session, person)) {
    return false;
  }
  // SELECT * FROM "account_reset" WHERE "authUserId" = $1 AND "kind" = $2
  final reset = await AccountReset.db.findFirstRow(
    session,
    where: (t) =>
        t.authUserId.equals(person) &
        t.kind.equals(AccountResetKind.authenticator),
  );
  final now = clock.now();
  return reset == null ||
      reset.takesEffectAt.isAfter(now) ||
      resetLapsed(reset, now);
}

/// Where to tell an account's owner that codes wait: the address the
/// device typed (checked against the account's, [requireNoticeTo], as the
/// instance keeps none) and the language to word it in.
typedef CodesWaitNotice = ({String to, String language});

/// Mails [notice]'s address that codes wait until [waitBegan], where a
/// code then refused began a wait ([takeCodeAttempt]): every wait, as
/// whoever guesses knows the password. A mail that can't be sent is logged
/// by its type and refuses nothing.
Future<void> noticeCodesWait(
  Session session,
  DateTime? waitBegan, {
  required CodesWaitNotice notice,
}) async {
  final mailer = EmailCodes.of(session.serverpod).mailer;
  if (waitBegan == null || mailer == null) {
    return;
  }
  try {
    await mailer.sendCodesWaitNotice(
      session,
      to: notice.to,
      until: waitBegan,
      language: notice.language == 'de' ? 'de' : 'en',
    );
  } on Exception catch (error) {
    // Its type only: what the mail service answered may name the address.
    session.log(
      'Mailing a notice of codes waiting failed: ${error.runtimeType}',
      level: LogLevel.warning,
    );
  }
}

/// The notice of codes waiting for the account with the address whose
/// hash is [hash], to [typed] (as the device sent it, worded in
/// [language]). Refused ([PasswordRefusal.wrongCredentials], as anything
/// wrong after the password is) when [typed] isn't that address: every call
/// carrying a code after the password proved takes the account's address,
/// checked before the code, so whoever guesses can't keep the owner's mail
/// away (the re-review's fourth finding).
CodesWaitNotice requireNoticeTo(
  Serverpod pod,
  String hash, {
  required String typed,
  required String language,
}) {
  final to = normalizedAddress(typed);
  if (to == null || addressHash(pod, to) != hash) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  return (to: to, language: language);
}

/// [account]'s confirmed authenticators.
Future<List<TotpAuthenticator>> confirmedAuthenticatorsOf(
  Session session,
  UuidValue account,
) =>
    // SELECT * FROM "totp_authenticator"
    //   WHERE "authUserId" = $1 AND "confirmedAt" IS NOT NULL
    TotpAuthenticator.db.find(
      session,
      where: (t) =>
          t.authUserId.equals(account) & t.confirmedAt.notEquals(null),
      orderBy: (t) => t.createdAt,
    );

/// Whether [code] is a fresh code of one of [authenticators]: accepted, its
/// step becomes the authenticator's last, by a conditional update, so of two
/// sign-ins with the same code only one passes.
Future<bool> acceptTotpCode(
  Session session,
  PasswordKeys keys,
  List<TotpAuthenticator> authenticators,
  String code,
) async {
  for (final authenticator in authenticators) {
    final secret = await openTotpSecret(
      authenticator.secret,
      totpKey: keys.totpKey,
      account: authenticator.authUserId,
      authenticator: authenticator.id!,
    );
    if (checkTotp(
          secret: secret,
          code: code,
          now: clock.now(),
          lastAcceptedStep: authenticator.lastStep,
        )
        case TotpAccepted(:final step)) {
      // UPDATE "totp_authenticator" SET "lastStep" = $1
      //   WHERE "id" = $2 AND ("lastStep" IS NULL OR "lastStep" < $1)
      //   RETURNING *
      final kept = await TotpAuthenticator.db.updateWhere(
        session,
        columnValues: (t) => [t.lastStep(step)],
        where: (t) =>
            t.id.equals(authenticator.id) &
            (t.lastStep.equals(null) | (t.lastStep < step)),
      );
      return kept.isNotEmpty;
    }
  }
  return false;
}

/// Whether [code] is one of [account]'s recovery codes: accepted, it is
/// deleted, and only the one deletion that found it passes.
Future<bool> _useRecoveryCode(
  Session session,
  PasswordKeys keys,
  UuidValue account,
  String code,
) async {
  // SELECT * FROM "recovery_code" WHERE "authUserId" = $1
  final rows = await RecoveryCode.db.find(
    session,
    where: (t) => t.authUserId.equals(account),
  );
  final hashes = [for (final row in rows) row.hash];
  if (useRecoveryCode(code, hashes, keys.recoveryCodeKey)
      case RecoveryCodeAccepted(:final remaining)) {
    final used = hashes.toSet().difference(remaining.toSet());
    // DELETE FROM "recovery_code" WHERE "authUserId" = $1 AND "hash" = $2
    //   RETURNING *
    final deleted = await RecoveryCode.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account) & t.hash.inSet(used),
    );
    return deleted.isNotEmpty;
  }
  return false;
}

/// Carries out the reset of [account]'s authenticators that took effect:
/// they, the recovery codes and the codes refused before go, and every
/// session of the account ends (the moment returned; call
/// `announceSessionsEnded` after). The reset's row stays until an
/// authenticator is confirmed: until then the password alone signs in.
Future<DateTime> _carryOutAuthenticatorReset(
  Session session,
  UuidValue account,
) => session.db.transaction((transaction) async {
  // DELETE FROM "totp_authenticator" WHERE "authUserId" = $1
  await TotpAuthenticator.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
  // DELETE FROM "recovery_code" WHERE "authUserId" = $1
  await RecoveryCode.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
  // The codes refused before go with the authenticators they were tried
  // against (the re-review's sixth finding).
  // DELETE FROM "second_factor_failures" WHERE "authUserId" = $1
  await SecondFactorFailures.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(account),
    transaction: transaction,
  );
  // Every session of the account ends, in every service, as the other
  // resets end them (the fourth reading): a session of a lost phone would
  // otherwise claim the account's first authenticator before its owner.
  return await endSessionsEverywhere(
    session,
    account,
    transaction: transaction,
  );
});

/// Calls off the reset of [account] that a code by mail asked for: its
/// owner signed in with the password alone, once a reset of the
/// authenticators took effect. That reset's row stays: until an
/// authenticator is confirmed, the password alone signs in.
Future<void> _callOffAccountReset(Session session, UuidValue account) =>
    // DELETE FROM "account_reset" WHERE "authUserId" = $1 AND "kind" = $2
    AccountReset.db.deleteWhere(
      session,
      where: (t) =>
          t.authUserId.equals(account) &
          t.kind.equals(AccountResetKind.account),
    );

/// Calls off the resets of [account] waiting, its owner having signed in with
/// a passkey, and returns whether it has a confirmed authenticator. Without
/// one, after a reset of the authenticators, that reset's row stays, as for
/// the password: until one is confirmed, the password alone signs in.
Future<bool> callOffResetsBySignIn(Session session, UuidValue account) async {
  final confirmed = await hasConfirmedAuthenticator(session, account);
  await (confirmed
      ? _callOffResets(session, account)
      : _callOffAccountReset(session, account));
  return confirmed;
}

/// Calls off every reset of [account] waiting: its owner signed in.
Future<void> _callOffResets(Session session, UuidValue account) =>
    // DELETE FROM "account_reset" WHERE "authUserId" = $1
    AccountReset.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(account),
    );

/// The first step of proving the recovery phrase (ADR 0017): the account's
/// keys wrapped under the phrase and its public keys, which the device opens
/// with the phrase, and a nonce it signs with the signing key so opened. All
/// alike for an address nobody has (decoy keys, the public signing key a
/// point of the curve as an account's is). At most 5 begin for an address,
/// and the sign-ins' 30 from a [network], in an hour
/// ([PasswordRefusal.tooManyAttempts]).
Future<KeyProofChallenge> beginKeyProof(
  Session session, {
  required String address,
  required String network,
}) async {
  final pod = session.serverpod;
  final keys = requirePasswordKeys(pod);
  final hash = _hashOfTyped(pod, address);
  if (!await _keyProofsPerAddressAndNetwork.tryRecordAttempt(
        session,
        key: '$hash|$network',
      ) ||
      !await _beginsPerNetwork.tryRecordAttempt(session, key: network)) {
    throw refusedFor(PasswordRefusal.tooManyAttempts);
  }
  await _refuseAddressProvingTooOften(session, hash);
  final decoy = await _decoyKeys(keys.decoyKey, hash);
  final password = await _passwordWithAddress(session, hash);
  final nonce = _randomBytes(32);
  // INSERT INTO "sign_in_challenge" (…) VALUES (…)
  final kept = await SignInChallenge.db.insertRow(
    session,
    SignInChallenge(
      authUserId: password?.authUserId,
      purpose: SignInChallengePurpose.keyProof,
      addressHash: hash,
      secret: _hex(nonce),
      createdAt: clock.now().toUtc(),
    ),
  );
  return KeyProofChallenge(
    challenge: kept.id!,
    nonce: ByteData.sublistView(nonce),
    encryptionPublicKey:
        password?.encryptionPublicKey ??
        ByteData.sublistView(decoy.encryptionPublicKey),
    signingPublicKey:
        password?.signingPublicKey ??
        ByteData.sublistView(decoy.signingPublicKey),
    recoveryKeys: password == null
        ? WrappedKeys(
            nonce: ByteData.sublistView(decoy.recoveryKeysNonce),
            cipherText: ByteData.sublistView(decoy.recoveryKeysCipherText),
          )
        : WrappedKeys(
            nonce: password.recoveryKeysNonce,
            cipherText: password.recoveryKeysCipherText,
          ),
  );
}

/// Takes the key proof [challenge] (once) and checks [signature], the
/// signature over [keyProofMessage] (for the [instanceUrl] the device addressed,
/// the [purpose] and the [digest] of what it sets) by the recovery
/// phrase's own proof key
/// (`recoveryProofKey`: derived from the phrase alone, so the account's
/// signing key, which every signed-in device keeps, proves nothing); the
/// account's password row. Refused ([PasswordRefusedException]) for a
/// challenge unknown, used or too old ([PasswordRefusal.challengeExpired]),
/// and for a signature by another key, an account that keeps no proof key,
/// or an address nobody has ([PasswordRefusal.wrongCredentials]).
Future<AccountPassword> proveRecoveryPhrase(
  Session session,
  PasswordKeys keys, {
  required UuidValue challenge,
  required ByteData signature,
  required String instanceUrl,
  required KeyProofPurpose purpose,
  List<int> digest = const [],
}) async {
  final kept = await takeChallenge(
    session,
    challenge,
    SignInChallengePurpose.keyProof,
  );
  // Counted before it is checked, whatever its outcome.
  await _countProof(session, kept.addressHash);
  // Checked against the decoy's key for an address nobody has (or an
  // account keeping no proof key), so it takes as long.
  final decoy = await _decoyKeys(keys.decoyKey, kept.addressHash);
  final password = await _passwordOf(session, kept.authUserId);
  final proofKey = password?.recoveryProofKey;
  final signed = await isAccountSignature(
    keyProofMessage(
      challenge,
      _unhex(kept.secret),
      instanceUrl: instanceUrl,
      purpose: purpose,
      digest: digest,
    ),
    signature: Uint8List.sublistView(signature),
    publicKey: proofKey == null
        ? decoy.recoveryProofKey
        : Uint8List.sublistView(proofKey),
  );
  if (!signed || password == null || proofKey == null) {
    throw refusedFor(PasswordRefusal.wrongCredentials);
  }
  return password;
}

/// The costs [password] was derived with.
PasswordCosts costsOf(AccountPassword password) => PasswordCosts(
  algorithm: password.kdfAlgorithm,
  opsLimit: password.kdfOpsLimit,
  memLimit: password.kdfMemLimit,
);

/// The keyed hash of the address [typed]: as email sign-in normalises it,
/// or, for what is no address, as typed in lower case, so that it too gets
/// a decoy's answer rather than a refusal of its own.
String _hashOfTyped(Serverpod pod, String typed) =>
    addressHash(pod, normalizedAddress(typed) ?? typed.trim().toLowerCase());

/// The password of the account with the address whose hash is [hash]; null
/// for none. Two queries either way, so an address nobody has takes as long.
Future<AccountPassword?> _passwordWithAddress(
  Session session,
  String hash,
) async {
  // SELECT * FROM "email_identity" WHERE "addressHash" = $1
  final identity = await EmailIdentity.db.findFirstRow(
    session,
    where: (t) => t.addressHash.equals(hash),
  );
  return await _passwordOf(
    session,
    identity?.authUserId ?? UuidValue.fromString(_nobody),
  );
}

/// An ID no person has (the nil UUID), looked up in place of none.
const _nobody = '00000000-0000-0000-0000-000000000000';

/// [account]'s password row; null for none.
Future<AccountPassword?> _passwordOf(Session session, UuidValue? account) =>
    // SELECT * FROM "account_password" WHERE "authUserId" = $1
    AccountPassword.db.findFirstRow(
      session,
      where: (t) =>
          t.authUserId.equals(account ?? UuidValue.fromString(_nobody)),
    );

/// The bytes the instance's [decoyKey] gives an address's [hash] for
/// [purpose]: HMAC-SHA256 under the key, block after block, so an address
/// gets the same decoy every time and nobody without the key can tell it
/// from an account's.
Uint8List _decoyBytes(
  String decoyKey,
  String purpose,
  String hash,
  int length,
) {
  final hmac = Hmac(sha256, utf8.encode(decoyKey));
  final bytes = <int>[];
  for (var block = 0; bytes.length < length; block++) {
    bytes.addAll(
      hmac.convert(utf8.encode('halkyon decoy v1|$purpose|$hash|$block')).bytes,
    );
  }
  return Uint8List.fromList(bytes.sublist(0, length));
}

/// What an address nobody has signs in against: a salt, and the verifier of
/// a private value only the instance's key gives (32 bytes, as an Argon2id
/// output is). Computed for every sign-in, an account's too, so both take
/// as long.
({Uint8List salt, BigInt verifier}) _decoyAccount(
  String decoyKey,
  String hash,
) => (
  salt: _decoyBytes(decoyKey, 'salt', hash, _saltLength),
  verifier: passwordGroup.g.modPow(
    numberOf(_decoyBytes(decoyKey, 'x', hash, 32)),
    passwordGroup.n,
  ),
);

/// An address nobody has's keys, as a key proof's first step shows them:
/// X25519 and Ed25519 public keys made from seeds, so each is a point a
/// device's key could be (random bytes mostly aren't, which told a decoy
/// from an account), and wrapped keys of an account's length; and the
/// phrase's proof key its second step checks against. Computed for every
/// proof begun, an account's too.
Future<
  ({
    Uint8List encryptionPublicKey,
    Uint8List signingPublicKey,
    Uint8List recoveryKeysNonce,
    Uint8List recoveryKeysCipherText,
    Uint8List recoveryProofKey,
  })
>
_decoyKeys(String decoyKey, String hash) async => (
  encryptionPublicKey: await x25519PublicKeyFromSeed(
    _decoyBytes(decoyKey, 'encryption seed', hash, 32),
  ),
  signingPublicKey: await ed25519PublicKeyFromSeed(
    _decoyBytes(decoyKey, 'signing seed', hash, 32),
  ),
  recoveryKeysNonce: _decoyBytes(
    decoyKey,
    'recovery nonce',
    hash,
    _wrappingNonceLength,
  ),
  recoveryKeysCipherText: _decoyBytes(
    decoyKey,
    'recovery keys',
    hash,
    wrappedKeysLength,
  ),
  recoveryProofKey: await ed25519PublicKeyFromSeed(
    _decoyBytes(decoyKey, 'proof seed', hash, 32),
  ),
);

/// [length] bytes from the system's secure random source.
Uint8List _randomBytes(int length) => Uint8List.fromList([
  for (var i = 0; i < length; i++) _secureRandom.nextInt(256),
]);

final _secureRandom = Random.secure();

String _hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

Uint8List _unhex(String hex) => Uint8List.fromList([
  for (var i = 0; i + 1 < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
]);
