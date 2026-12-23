import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Gives a person the [identified] scope, once they have linked an identity.
///
/// Sessions keep the copy of the scopes they were started with, so the
/// person's existing sessions get the scope too; otherwise it would only reach
/// sessions started later. Runs in [transaction] if given, so linking an
/// identity and granting the scope happen together.
Future<void> grantIdentified(
  Session session,
  UuidValue authUserId, {
  Transaction? transaction,
}) => transaction == null
    ? session.db.transaction(
        (transaction) => _grant(session, authUserId, transaction),
      )
    : _grant(session, authUserId, transaction);

Future<void> _grant(
  Session session,
  UuidValue authUserId,
  Transaction transaction,
) async {
  final authUsers = AuthServices.instance.authUsers;
  final person = await authUsers.get(
    session,
    authUserId: authUserId,
    transaction: transaction,
  );
  await authUsers.update(
    session,
    authUserId: authUserId,
    scopes: {...person.scopeNames.map(Scope.new), identified},
    transaction: transaction,
  );

  // UPDATE "serverpod_auth_core_session" SET "scopeNames" = …
  //   WHERE "id" = $1   (one row per session of the person)
  final sessions = await ServerSideSession.db.find(
    session,
    where: (t) => t.authUserId.equals(authUserId),
    transaction: transaction,
  );
  await ServerSideSession.db.update(
    session,
    [
      for (final serverSideSession in sessions)
        serverSideSession.copyWith(
          scopeNames: {...serverSideSession.scopeNames, identified.name!},
        ),
    ],
    columns: (t) => [t.scopeNames],
    transaction: transaction,
  );
}
