import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// The sync engine's database, as the running server has it, for
/// `withServerpod(databaseInterceptor: …)`: deleted rows are tombstones it
/// hides. Writing through it takes transactions of its own, outside the one
/// a test would be rolled back in, so tests using it turn rollback off and
/// delete what they made.
Database syncDatabaseInterceptor(Session session, Database inner) {
  final database = offlineSyncDatabaseInterceptor(session, inner);
  if (database is OfflineSyncDatabase) {
    _syncDatabases[session] = database;
  }
  return database;
}

/// The sync engine's database of each session, as the test pod's own
/// database wraps it.
final _syncDatabases = Expando<OfflineSyncDatabase>();

/// Writes through [write] as [person] in their personal space, or in the
/// shared [space] they are a member of, as their device would, on
/// [session]'s sync engine database.
Future<T> asPerson<T>(
  Session session,
  UuidValue person,
  Future<T> Function(Transaction transaction) write, {
  UuidValue? space,
}) => _syncDatabases[session]!.transactionForUser(
  person,
  write,
  spaceId: space,
);
