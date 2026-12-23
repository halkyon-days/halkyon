import 'package:halkyone_base_server/src/files/file_store.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:serverpod/serverpod.dart';

/// How long a stored file stays after it was last claimed (uploaded, or
/// asked for again), whether or not a row refers to it: a device
/// uploads a file around the time its row syncs, not necessarily after.
const filePruningGrace = Duration(days: 7);

/// Deletes the stored files nobody can reach any more (Halkyon's ADR
/// 0004, rule 5; Halkyon's ADR 0043), at most [limit] per call, and returns
/// how many: last claimed before [filePruningGrace] ago, and either never
/// verified (an upload that wasn't finished) or named by no live row of
/// their space, as the host's [FileStore.liveHashes] says (a deleted row is
/// a tombstone, which the sync engine hides). Each host schedules it in a
/// future call of its own.
Future<int> pruneUnreferencedFiles(
  Session session, {
  required DateTime now,
  int limit = 500,
}) async {
  // The columns hold UTC as timestamp without time zone.
  final timestamp = now
      .toUtc()
      .subtract(filePruningGrace)
      .toIso8601String()
      .replaceFirst('Z', '');
  final candidates = await session.db.unsafeQuery(
    'SELECT "path", "verified" FROM "serverpod_cloud_storage" '
    'WHERE "storageId" = @storage AND "path" LIKE @prefix '
    'AND "addedTime" < @cutoff::timestamp '
    'ORDER BY "addedTime" LIMIT @limit',
    parameters: QueryParameters.named({
      'storage': fileStorage,
      'prefix': '$storedFilePathPrefix%',
      'cutoff': timestamp,
      'limit': limit,
    }),
  );

  // The candidates' hashes, by space; a path of another form isn't ours to
  // judge.
  final hashesBySpace = <UuidValue, Set<String>>{};
  final unreferenced = <String>{};
  for (final [path as String, verified as bool] in candidates) {
    final match = _storedFilePathPattern.firstMatch(path);
    if (match == null) {
      continue;
    }
    if (!verified) {
      unreferenced.add(path);
    } else {
      (hashesBySpace[UuidValue.withValidation(match[1]!)] ??= {}).add(
        match[2]!,
      );
    }
  }

  final store = HalkyonBase.of(session.serverpod).files!;
  for (final MapEntry(key: space, value: hashes) in hashesBySpace.entries) {
    final referenced = await store.liveHashes(session, space, hashes);
    unreferenced.addAll([
      for (final hash in hashes.difference(referenced))
        storedFilePath(space, hash),
    ]);
  }
  if (unreferenced.isEmpty) {
    return 0;
  }

  // A file claimed again meanwhile stays. Plain SQL, since the ORM's delete
  // would read every deleted file to return it.
  return await session.db.unsafeExecute(
    'DELETE FROM "serverpod_cloud_storage" '
    'WHERE "storageId" = @storage AND "path" = ANY(@paths::text[]) '
    'AND "addedTime" < @cutoff::timestamp',
    parameters: QueryParameters.named({
      'storage': fileStorage,
      'paths': unreferenced.toList(),
      'cutoff': timestamp,
    }),
  );
}

/// A stored file's path: `spaces/<space>/<sha256>`.
final _storedFilePathPattern = RegExp(
  '^${RegExp.escape(storedFilePathPrefix)}'
  '([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})/'
  r'([0-9a-f]{64})$',
);
