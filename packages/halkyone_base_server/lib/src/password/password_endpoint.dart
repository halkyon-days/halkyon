import 'dart:typed_data';

import 'package:halkyone_base_server/src/auth/membership.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/owner_proof_tries.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/people.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Giving the signed-in person a password (ADR 0017): the way someone who
/// signs in with a code by mail moves to a password.
/// The instance's register keeps it (ADR 0016).
class PasswordEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Gives the caller the password [setup] describes (all of it made on the
  /// device), with their own address, which [code] proves for [request]
  /// (mailed with `emailCode.sendCode` for
  /// `EmailCodePurpose.firstPassword`). [handle] where the caller has none
  /// (`account.signInWays` says `handle`; ADR 0020, D28), null otherwise,
  /// counted as `profile.checkHandle` counts it. Refusals as
  /// `setPassword`'s. It signs in once an authenticator is confirmed
  /// (`authenticator.confirm`).
  Future<void> set(
    Session session, {
    required PasswordSetup setup,
    UuidValue? request,
    String? code,
    String? handle,
  }) async {
    final person = session.authenticated!.authUserId;
    await AccountRegister.of(session.serverpod).setPassword(
      session,
      person: person,
      setup: setup,
      request: request,
      code: code,
      handle: handle,
      network: networkOf(session),
      keepSession: switch (session.authenticated!.authId) {
        final id when Uuid.isValidUUID(fromString: id) =>
          UuidValue.withValidation(id),
        _ => null,
      },
    );
    if (isMember(session.serverpod)) {
      await becomeIdentified(session, person);
    }
  }

  /// The first step of the caller proving their password (`OwnerProof`) to
  /// change how their account is secured: its salt and costs, and SRP's B.
  /// At most [changesBegunPerSession] an hour per session, which holds back
  /// no other session, the owner's among them (the third reading's third
  /// finding); the proofs that fail count against the session too
  /// (`asOwnerProofTry`). Refusals as `beginPasswordChange`'s, and
  /// [PasswordRefusal.tooManyAttempts].
  Future<PasswordChallenge> beginChange(Session session) async {
    final authenticated = session.authenticated!;
    if (!await _changesBegunPerSession.tryRecordAttempt(
      session,
      key: authenticated.authId,
    )) {
      throw PasswordRefusedException(reason: PasswordRefusal.tooManyAttempts);
    }
    return await AccountRegister.of(session.serverpod).beginPasswordChange(
      session,
      person: authenticated.authUserId,
    );
  }

  /// Changes the caller's password to [password] (the same keys, wrapped
  /// under the new password's key on the device), with the owner's [proof]
  /// (the old password's proof for a challenge [beginChange] gave, and a
  /// TOTP or recovery code). Every other session of theirs ends, in every
  /// service of the instance; this one stays. The proof counts for this
  /// session (`asOwnerProofTry`). Refusals as `changePassword`'s.
  Future<void> change(
    Session session, {
    required OwnerProof proof,
    required NewPassword password,
  }) {
    final authenticated = session.authenticated!;
    final bound = proof.copyWith(
      instanceUrl: deviceInstanceUrlOn(session.serverpod, proof.instanceUrl),
    );
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).changePassword(
        session,
        person: authenticated.authUserId,
        proof: bound,
        password: password,
        // The session asking: a server-side session's ID.
        keepSession: Uuid.isValidUUID(fromString: authenticated.authId)
            ? UuidValue.fromString(authenticated.authId)
            : null,
      ),
    );
  }

  /// Calls off every reset of the caller's account waiting, with the
  /// owner's [proof] (ADR 0017, the full reading's H1: a signed-in device
  /// shows the resets, `SignInWays`), even while the account's codes wait;
  /// counted against this session as every owner's proof is. Refusals as
  /// `callOffResets`' ([PasswordRefusedException]).
  Future<void> callOffResets(
    Session session, {
    required OwnerProof proof,
  }) {
    final bound = proof.copyWith(
      instanceUrl: deviceInstanceUrlOn(session.serverpod, proof.instanceUrl),
    );
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).callOffResets(
        session,
        person: session.authenticated!.authUserId,
        proof: bound,
      ),
    );
  }

  /// A new recovery phrase: [recoveryKeys], the caller's keys wrapped under
  /// it on the device, replace the old wrapping, and [recoveryProofKey], the
  /// public half of its proof key, the old one, with the owner's [proof], as
  /// [change] takes. Refusals as `setRecoveryKeys`'.
  Future<void> setRecoveryKeys(
    Session session, {
    required OwnerProof proof,
    required WrappedKeys recoveryKeys,
    required ByteData recoveryProofKey,
  }) {
    final bound = proof.copyWith(
      instanceUrl: deviceInstanceUrlOn(session.serverpod, proof.instanceUrl),
    );
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).setRecoveryKeys(
        session,
        person: session.authenticated!.authUserId,
        proof: bound,
        recoveryKeys: recoveryKeys,
        recoveryProofKey: recoveryProofKey,
      ),
    );
  }

  /// Dismisses the caller's warning that a session of theirs was ended for
  /// ten wrong proofs in a row (`account.signInWays`'
  /// `sessionEndedForProofsAt`). Their session alone does: it hides a
  /// warning and changes nothing about how the account is secured.
  Future<void> dismissSessionEndedWarning(Session session) async {
    final authenticated = session.authenticated!;
    // SELECT * FROM "serverpod_auth_core_session" WHERE "id" = $1
    final asking = Uuid.isValidUUID(fromString: authenticated.authId)
        ? await ServerSideSession.db.findById(
            session,
            UuidValue.withValidation(authenticated.authId),
          )
        : null;
    await AccountRegister.of(session.serverpod).dismissSessionEndedWarning(
      session,
      authenticated.authUserId,
      sessionMadeAt: asking?.createdAt,
    );
  }
}

/// How many proofs of the password one signed-in session begins in an
/// hour: a bound on the work it can ask for, holding back that session
/// alone.
const changesBegunPerSession = 30;

final _changesBegunPerSession = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'password_sign_in',
    source: 'changes_begun_per_session',
    maxAttempts: changesBegunPerSession,
    timeframe: const Duration(hours: 1),
  ),
);
