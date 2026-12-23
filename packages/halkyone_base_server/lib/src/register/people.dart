import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/identified.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Makes [account] a person of this server's database, under that ID, unless
/// it is one already, with [scopes] (ADR 0016): on the register, a member's
/// person adding a way in keeps their ID; on a member, the register's
/// account signs in here. Serverpod makes people with an ID of its
/// own choosing, so the row is written here with the one given. The
/// invitations to shared spaces waiting for them keep waiting for their
/// Join or Decline (Halkyon's ADR 0049, D2).
Future<void> ensurePerson(
  Session session,
  UuidValue account, {
  Set<Scope> scopes = const {},
  Transaction? transaction,
}) async {
  // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = $1
  final existing = await AuthUser.db.findById(
    session,
    account,
    transaction: transaction,
  );
  if (existing != null) {
    return;
  }
  // INSERT INTO "serverpod_auth_core_user" ("id", "createdAt",
  //   "scopeNames", "blocked") VALUES ($1, $2, $3, false)
  await AuthUser.db.insertRow(
    session,
    AuthUser(
      id: account,
      scopeNames: {for (final scope in scopes) ?scope.name},
    ),
    transaction: transaction,
  );
}

/// A new session for [account], which a way in proved, by [method]: made a
/// person here first if it isn't one ([ensurePerson]; on a member, where the
/// register's account signs in for the first time), and identified if it
/// isn't yet (a member that couldn't make them so when the way in was
/// linked), with their scopes. Every session of every service is made here,
/// so an account that waits for an operator (Halkyon's ADR 0021, D31)
/// gets none: the register says so first, and its pass for this device is
/// thrown in the session's place (`AccountWaitingException`), before a
/// member makes it a person.
Future<AuthSuccess> issueSession(
  Session session,
  UuidValue account, {
  required String method,
}) async {
  if (await AccountRegister.of(session.serverpod).waitOf(session, account)
      case final waiting?) {
    throw waiting;
  }
  await ensurePerson(session, account, scopes: {identified});
  var person = await AuthServices.instance.authUsers.get(
    session,
    authUserId: account,
  );
  if (!person.scopeNames.contains(identified.name)) {
    await becomeIdentified(session, account);
    person = await AuthServices.instance.authUsers.get(
      session,
      authUserId: account,
    );
  }
  return await AuthServices.instance.tokenManager.issueToken(
    session,
    authUserId: account,
    method: method,
    scopes: person.scopeNames.map(Scope.new).toSet(),
  );
}

/// A new session for [account] here, by [method], after the register ended
/// its sessions created before [endedBefore] (ADR 0017: a reset of the
/// password or of the account), by the register's clock: every session of
/// the account here made before that moment or before now, whichever is
/// later, ends first, then the new one is made. So a clock here running
/// ahead of the register's leaves no session made in its gap (the reading
/// of the fixes' C1), and one behind neither waits nor refuses. The new one
/// is remembered with the register's moment ([rememberSessionMadeAfter]),
/// so the register's notice of it, whenever it arrives, leaves it (the
/// short reading's M2).
Future<AuthSuccess> issueSessionAfter(
  Session session,
  UuidValue account, {
  required String method,
  required DateTime endedBefore,
}) async {
  final now = clock.now().toUtc();
  await endSessionsHere(
    session,
    account,
    endedBefore: endedBefore.isAfter(now) ? endedBefore : now,
  );
  final issued = await issueSession(session, account, method: method);
  final UuidValue made;
  try {
    made = issued.serverSideSessionId;
  } on FormatException {
    // Not a session of this server's own (no token to read it from): there
    // is nothing here for the notice to keep.
    return issued;
  }
  rememberSessionMadeAfter(account, endedBefore, made);
  return issued;
}

/// What [person] becomes here once a way in is theirs, as linking makes them
/// on the register in the same transaction: `identified` (on their sessions
/// too). A member does it after the register linked the way in.
Future<void> becomeIdentified(Session session, UuidValue person) =>
    grantIdentified(session, person);
