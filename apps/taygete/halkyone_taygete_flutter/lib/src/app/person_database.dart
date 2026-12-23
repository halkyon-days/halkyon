import 'package:halkyone_taygete_client/halkyone_taygete_client.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Opens [person]'s own local database at [path] for the sync engine, with
/// its migrations run.
///
/// Taygete began anew with its own app ID and migrations (ADR 0056, D5, D8): no
/// device holds a database recorded under the module's earlier names, so
/// none is carried over as ADR 0045's rename did.
Future<OfflineSyncDatabaseSession> openPersonDatabase(
  Client client,
  String path, {
  required UuidValue person,
}) => client.createSyncSession(path, persistentUserId: person);
