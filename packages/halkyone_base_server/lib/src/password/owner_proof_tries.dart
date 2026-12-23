import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/register_protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// A signed-in session's proofs (`OwnerProof`: the password and a code, ADR
// 0017; the third reading, as Proton has it): adding an authenticator once
// one is confirmed, removing a confirmed one, new recovery codes, a new
// recovery phrase, a new password, deleting the account. A session alone
// never gets a code checked: every code a signed-in call carries comes after
// the password proved right. Each proof sent counts against its session,
// where the session is (the register's own, or a member's, which forwards
// the proof), never toward the account's waits: those hold sign-ins back,
// and a session (or whoever knows the password) would otherwise hold its
// owner out of changing the password, the way to end that session. A proof
// is counted before it is checked (one statement, so proofs sent at once
// count each), only a proof accepted clears the count (an operation given a
// proof always checks it or refuses it: `confirmAuthenticator`,
// `removeAuthenticator`), and the [ownerProofTriesBeforeSignOut]th wrong in a
// row ends the session. Its owner is warned (the fourth reading): someone
// with a session tried their password or codes. The register keeps the
// warning with the account's password (`sessionEndedForProofsAt`), which
// their sign-in ways and their next sign-in carry until they dismiss it or
// set a new password.

/// How many proofs a session sends wrong in a row before it ends.
const ownerProofTriesBeforeSignOut = 10;

/// The refusal that says a proof (the password, or the code with it) was
/// wrong: it counts. Any other outcome (a refusal of something else, an
/// error) checked no proof or found it right, and is taken back, but for a
/// register out of reach, which may have checked it.
const _wrongProofs = {PasswordRefusal.wrongCredentials};

/// [check]'s outcome, with [proof] sent from [session]'s signed-in session
/// (none: [check] alone, counted nowhere, as it checks no code of the
/// account's): counted before [check] runs, refused
/// ([PasswordRefusal.sessionEnded]) and the session ended once proofs in a
/// row go past [ownerProofTriesBeforeSignOut] or the last of them is wrong.
/// A proof accepted clears the count.
Future<T> asOwnerProofTry<T>(
  Session session,
  Object? proof,
  Future<T> Function() check,
) async {
  if (proof == null) {
    return await check();
  }
  final authenticated = session.authenticated!;
  final sessionId = UuidValue.withValidation(authenticated.authId);
  final person = authenticated.authUserId;
  final now = clock.now().toUtc();
  final counted = await session.db.unsafeQuery(
    'INSERT INTO "session_code_failures" '
    '("sessionId", "authUserId", "failures", "updatedAt") '
    'VALUES (@session, @person, 1, @now) '
    'ON CONFLICT ("sessionId") DO UPDATE SET '
    '"failures" = "session_code_failures"."failures" + 1, '
    '"updatedAt" = @now '
    'RETURNING "failures"',
    parameters: QueryParameters.named({
      'session': sessionId.uuid,
      'person': person.uuid,
      'now': now,
    }),
  );
  final tries = counted.first[0]! as int;
  if (tries > ownerProofTriesBeforeSignOut) {
    await _endSession(session, sessionId, person);
    throw PasswordRefusedException(reason: PasswordRefusal.sessionEnded);
  }
  try {
    final result = await check();
    await _clear(session, sessionId);
    return result;
  } on PasswordRefusedException catch (refusal) {
    if (!_wrongProofs.contains(refusal.reason)) {
      await _takeBack(session, sessionId);
      rethrow;
    }
    if (tries >= ownerProofTriesBeforeSignOut) {
      await _endSession(session, sessionId, person);
      throw PasswordRefusedException(reason: PasswordRefusal.sessionEnded);
    }
    rethrow;
  } on RegisterUnavailableException {
    // The register may have checked it before the answer was lost (a
    // member's call timing out): it stays counted (the fourth reading).
    rethrow;
  } on Object {
    await _takeBack(session, sessionId);
    rethrow;
  }
}

/// Deletes the counts of sessions that ended: hourly
/// (`PruningFutureCall`); returns how many.
Future<int> forgetEndedSessionsCodeTries(Session session) async {
  final forgotten = await session.db.unsafeExecute(
    'DELETE FROM "session_code_failures" WHERE "sessionId" NOT IN '
    '(SELECT "id" FROM "serverpod_auth_core_session")',
  );
  return forgotten;
}

/// Clears [sessionId]'s count: a proof was accepted.
Future<void> _clear(Session session, UuidValue sessionId) =>
    // DELETE FROM "session_code_failures" WHERE "sessionId" = $1
    SessionCodeFailures.db.deleteWhere(
      session,
      where: (t) => t.sessionId.equals(sessionId),
    );

/// Takes back [sessionId]'s last try: it checked no proof, or found it
/// right.
Future<void> _takeBack(Session session, UuidValue sessionId) =>
    session.db.unsafeExecute(
      'UPDATE "session_code_failures" '
      'SET "failures" = GREATEST("failures" - 1, 0) '
      'WHERE "sessionId" = @session',
      parameters: QueryParameters.named({'session': sessionId.uuid}),
    );

/// Ends [sessionId], [person]'s; their device learns at once. Its count
/// stays, so tries already under way when it ended are refused too, until
/// the hourly pruning forgets it ([forgetEndedSessionsCodeTries]).
Future<void> _endSession(
  Session session,
  UuidValue sessionId,
  UuidValue person,
) async {
  // DELETE FROM "serverpod_auth_core_session"
  //   WHERE "id" = $1 AND "authUserId" = $2
  await ServerSideSession.db.deleteWhere(
    session,
    where: (t) => t.id.equals(sessionId) & t.authUserId.equals(person),
  );
  await session.messages.authenticationRevoked(
    person.uuid,
    RevokedAuthenticationAuthId(authId: sessionId.uuid),
  );
  await _warnOwner(session, person);
}

/// Tells the register to warn [person] that a session of theirs was ended
/// for its wrong proofs. The session is ended whatever becomes of this: a
/// register out of reach leaves the owner unwarned, logged by the error's
/// type alone.
Future<void> _warnOwner(Session session, UuidValue person) async {
  try {
    await AccountRegister.of(
      session.serverpod,
    ).noteSessionEndedForProofs(session, person);
  } on Exception catch (error) {
    session.log(
      'Warning the owner of a session ended for its proofs failed: '
      '${error.runtimeType}',
      level: LogLevel.warning,
    );
  }
}

/// Keeps [person]'s warning that a session of theirs was ended for its
/// wrong proofs, at this moment: the register's side of
/// `AccountRegister.noteSessionEndedForProofs`. Nothing for an account
/// without a password, for which no proof is ever checked.
Future<void> noteSessionEndedForProofs(
  Session session,
  UuidValue person,
) async {
  // UPDATE "account_password" SET "sessionEndedForProofsAt" = $1
  //   WHERE "authUserId" = $2
  await AccountPassword.db.updateWhere(
    session,
    columnValues: (t) => [t.sessionEndedForProofsAt(clock.now().toUtc())],
    where: (t) => t.authUserId.equals(person),
  );
}

/// Dismisses [person]'s warning: it only hides a warning, so their session
/// alone does, without a proof. The register's side of
/// `AccountRegister.dismissSessionEndedWarning`.
Future<void> dismissSessionEndedWarning(
  Session session,
  UuidValue person, {
  required DateTime? sessionMadeAt,
}) async {
  // SELECT * FROM "account_password" WHERE "authUserId" = $1
  final row = await AccountPassword.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  final warned = row?.sessionEndedForProofsAt;
  if (warned == null) {
    return;
  }
  // Only a session made since (the full reading's L1): another session of
  // the device whose session was ended would dismiss the warning's only
  // use, its owner learning of it.
  if (sessionMadeAt == null || !sessionMadeAt.isAfter(warned)) {
    throw PasswordRefusedException(reason: PasswordRefusal.signedInBefore);
  }
  // UPDATE "account_password" SET "sessionEndedForProofsAt" = NULL
  //   WHERE "authUserId" = $1 AND "sessionEndedForProofsAt" = $2
  await AccountPassword.db.updateWhere(
    session,
    columnValues: (t) => [t.sessionEndedForProofsAt(null)],
    where: (t) =>
        t.authUserId.equals(person) & t.sessionEndedForProofsAt.equals(warned),
  );
}
