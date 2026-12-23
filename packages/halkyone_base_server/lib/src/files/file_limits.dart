import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/files/file_pruning.dart';
import 'package:halkyone_base_server/src/files/file_store.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:serverpod/serverpod.dart';

/// How much room people's files may take (decided 2026-10-02): a person
/// some, and more by a `FileAllowance` the operator grants; and all of them
/// together no more than the instance has room for. Each comes from the
/// environment, in MiB, with a default: `FILE_LIMIT_IDENTIFIED_MB` (500) and
/// `FILE_LIMIT_INSTANCE_MB` (15000; 0 for none). Someone signed in without
/// `identified`, an anonymous account left from before (ADR 0020, D25),
/// keeps nothing. Every file is in the
/// database and in each dump the server keeps: with three dumps, and a
/// fourth while a deploy writes its own, files take five times their size on
/// the disk.
class FileLimits {
  /// Limits of [identifiedBytes] and [instanceBytes] (null for none).
  const FileLimits({
    required this.identifiedBytes,
    required this.instanceBytes,
  });

  /// The limits the environment sets, else the defaults.
  factory FileLimits.fromEnvironment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    int mib(String name, int fallback) =>
        (int.tryParse(env[name] ?? '') ?? fallback) * _mib;
    final instance = mib('FILE_LIMIT_INSTANCE_MB', 15000);
    return FileLimits(
      identifiedBytes: mib('FILE_LIMIT_IDENTIFIED_MB', 500),
      instanceBytes: instance > 0 ? instance : null,
    );
  }

  /// What an identified person may keep without an allowance, in bytes.
  final int identifiedBytes;

  /// What everyone together may keep, in bytes; null for no limit.
  final int? instanceBytes;
}

/// The limits the server works with.
FileLimits get fileLimits => _fileLimits ??= FileLimits.fromEnvironment();

/// Makes [limits] the ones the server works with, for tests; null goes back
/// to the environment's.
set fileLimits(FileLimits? limits) => _fileLimits = limits;

FileLimits? _fileLimits;

const _mib = 1024 * 1024;

/// How much room the caller has: what their files take, what they may keep,
/// and what the instance's files take in all.
typedef Room = ({int used, int limit, int instanceUsed});

/// The room of the caller of [session], whose space is [space]. Uploads not
/// finished yet take room too, unless [finishedOnly]: an upload starting
/// counts them, or unfinished uploads could fill the disk unnoticed; an
/// upload finishing counts only what is kept, itself included.
Future<Room> roomOf(
  Session session,
  UuidValue space, {
  bool finishedOnly = false,
}) async {
  final limits = fileLimits;
  final person = UuidValue.withValidation(
    session.authenticated!.userIdentifier,
  );
  final allowance = await FileAllowance.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(person),
  );
  return (
    used: await _spaceBytes(session, space, finishedOnly: finishedOnly),
    limit:
        allowance?.maxBytes ??
        (session.authenticated!.scopes.contains(identified)
            ? limits.identifiedBytes
            : 0),
    instanceUsed: await _storedBytes(
      session,
      storedFilePathPrefix,
      finishedOnly: finishedOnly,
    ),
  );
}

/// Throws a [FileLimitExceededException] unless [room] takes [bytes] more.
void checkRoom(Room room, int bytes) {
  final instance = fileLimits.instanceBytes;
  final instanceFull = instance != null && room.instanceUsed + bytes > instance;
  if (instanceFull || room.used + bytes > room.limit) {
    throw FileLimitExceededException(
      instanceFull: instanceFull,
      limitBytes: room.limit,
      usedBytes: room.used,
    );
  }
}

/// What the caller may keep in all: their limit, or less when the instance
/// has less room left.
int effectiveLimit(Room room) {
  final instance = fileLimits.instanceBytes;
  if (instance == null) {
    return room.limit;
  }
  final left = instance - room.instanceUsed;
  return room.used + left < room.limit ? room.used + left : room.limit;
}

/// What the stored files of [space] take: those a live row of it names
/// (the host's [FileStore.liveHashes]), and those claimed within [filePruningGrace] (an upload's row may
/// sync after it), unfinished uploads included unless [finishedOnly]. A
/// file no live row names any more, as one a private studyset's rewrite
/// replaced (ADR 0019), counts no longer, though pruning keeps it a while.
Future<int> _spaceBytes(
  Session session,
  UuidValue space, {
  required bool finishedOnly,
}) async {
  final prefix = '$storedFilePathPrefix${space.uuid}/';
  final cutoff = clock
      .now()
      .toUtc()
      .subtract(filePruningGrace)
      .toIso8601String()
      .replaceFirst('Z', '');
  // SELECT "path", octet_length("byteData"), "addedTime" >= $3
  //   FROM "serverpod_cloud_storage"
  //   WHERE "storageId" = 'private' AND "path" LIKE $1 [AND "verified"]
  final rows = await session.db.unsafeQuery(
    'SELECT "path", octet_length("byteData")::bigint, '
    '"addedTime" >= @cutoff::timestamp '
    'FROM "serverpod_cloud_storage" '
    'WHERE "storageId" = @storage AND "path" LIKE @prefix'
    '${finishedOnly ? ' AND "verified"' : ''}',
    parameters: QueryParameters.named({
      'storage': fileStorage,
      'prefix': '$prefix%',
      'cutoff': cutoff,
    }),
  );
  if (rows.isEmpty) {
    return 0;
  }
  // The hashes the host's live rows of the space name.
  final live = await HalkyonBase.of(
    session.serverpod,
  ).files!.liveHashes(session, space, null);
  var used = 0;
  for (final [path as String, bytes as int, recent as bool] in rows) {
    if (recent || live.contains(path.substring(prefix.length))) {
      used += bytes;
    }
  }
  return used;
}

/// What the stored files below [prefix] take: unfinished uploads included,
/// unless [finishedOnly].
Future<int> _storedBytes(
  Session session,
  String prefix, {
  required bool finishedOnly,
}) async {
  // SELECT SUM(octet_length("byteData")) FROM "serverpod_cloud_storage"
  //   WHERE "storageId" = 'private' AND "path" LIKE $1 [AND "verified"]
  final rows = await session.db.unsafeQuery(
    'SELECT COALESCE(SUM(octet_length("byteData")), 0)::bigint '
    'FROM "serverpod_cloud_storage" '
    'WHERE "storageId" = @storage AND "path" LIKE @prefix'
    '${finishedOnly ? ' AND "verified"' : ''}',
    parameters: QueryParameters.named({
      'storage': fileStorage,
      'prefix': '$prefix%',
    }),
  );
  return rows.first.first! as int;
}
