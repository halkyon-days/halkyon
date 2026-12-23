import 'dart:typed_data';

import 'package:serverpod_client/serverpod_client.dart' show UuidValue;
import 'package:serverpod_database/serverpod_database.dart'
    show Table, Transaction;
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// What every write here is handed.
export 'package:serverpod_database/serverpod_database.dart' show Transaction;

/// Writes in the space each belongs in (ADR 0084, Q6). Offline sync reads
/// every space the person is a member of, but writes, outside a
/// transaction naming one, in the person's own: an update of a shared row
/// fails, a delete of one does nothing, and a new row lands in their space
/// (`upstream_spaces_test.dart`, in Halkyon's tests). So every write of what
/// may be shared names its space through here, and a write of the person's
/// own rows names theirs (null): a new row where the app places it
/// ([forNew], the app's router), a stored row where it is ([forRows], read
/// from the database). A row never changes space: what would move into
/// another is copied there, or not offered.
///
/// A space the person only views, or isn't a member of, refuses the write
/// before anything is written (`OfflineSyncSpaceRoleException`). Never call
/// one of these inside another's write: offline sync locks the person's
/// clock for each, and the two would wait for each other.
class SpaceWrites(
  final OfflineSyncDatabaseSession _db,

  /// The person writing; their own space is named by their id.
  final UuidValue _person, {

  /// The shared space the app puts a new row in, null for the
  /// person's own: what belongs to a studyset in its space, say.
  final Future<String?> Function(Object row) placeOf = _own,
}) {
  /// How many rows one statement asks for at most.
  static const _chunk = 500;

  /// Runs [write] in [space], the person's own for null.
  Future<R> inSpace<R>(
    String? space,
    Future<R> Function(Transaction transaction) write,
  ) => _db.db.transactionForUser(_person, write, spaceId: _idOf(space));

  /// Runs [write], inserting the new [row], in the space the app puts it
  /// in ([placeOf]).
  Future<R> forNew<R>(
    Object row,
    Future<R> Function(Transaction transaction) write,
  ) async => await inSpace(await placeOf(row), write);

  /// Runs [write] once in each space the app puts some of the new [rows]
  /// in ([placeOf]), given that space's rows in their order, all in one
  /// commit: a failure in one space writes in none.
  Future<void> forNewRows<T extends Object>(
    Iterable<T> rows,
    Future<void> Function(Transaction transaction, List<T> rows) write,
  ) async {
    final bySpace = <String?, List<T>>{};
    for (final row in rows) {
      bySpace.putIfAbsent(await placeOf(row), () => []).add(row);
    }
    await _inSpaces(bySpace, write);
  }

  /// Runs [write] in the space the stored row [id] of [table] is in, so that
  /// what belongs to it goes there: a practice item in its studyset's, a
  /// revision in its item's. A row not stored here refuses it
  /// ([StateError]), as nothing could say where the write belongs.
  Future<R> inSpaceOf<R>(
    Table<UuidValue?> table,
    UuidValue id,
    Future<R> Function(Transaction transaction) write,
  ) async => switch ((await spacesOf(table, [id])).keys.toList()) {
    [final space] => await inSpace(space, write),
    _ => throw StateError('${table.tableName} $id is not stored here'),
  };

  /// The rows of [table] among [ids] by the space each is in, the person's
  /// own as null; rows not stored here are left out.
  Future<Map<String?, Set<UuidValue>>> spacesOf(
    Table<UuidValue?> table,
    Iterable<UuidValue> ids,
  ) async {
    final wanted = ids.toSet().toList();
    final found = <String?, Set<UuidValue>>{};
    for (var at = 0; at < wanted.length; at += _chunk) {
      final chunk = wanted.skip(at).take(_chunk);
      // The device's SQLite keeps a UUID as its 16 bytes; the ids are
      // UuidValues, so nothing but hex digits goes into the statement.
      final rows = await _db.db.unsafeQuery(
        'SELECT r."id", s."uuidSpaceId" FROM "${table.tableName}" r '
        'JOIN "${OfflineSyncSpace.t.tableName}" s ON s."id" = r."spaceId" '
        'WHERE r."id" IN (${chunk.map(_blobOf).join(', ')})',
      );
      for (final row in rows) {
        final id = _uuidOf(row[0]);
        final space = _uuidOf(row[1]);
        found
            .putIfAbsent(space == _person ? null : space.uuid, () => {})
            .add(id);
      }
    }
    return found;
  }

  /// Runs [write] once in each space holding some of the rows of [table]
  /// among [ids], given that space's rows, all in one commit: a failure in
  /// one space writes in none. Nothing runs where none of them is stored.
  Future<void> forRows(
    Table<UuidValue?> table,
    Iterable<UuidValue> ids,
    Future<void> Function(Transaction transaction, Set<UuidValue> ids) write,
  ) async {
    await _inSpaces(await spacesOf(table, ids), write);
  }

  /// Runs [write] once in each of [spaces] (the person's own for null), all
  /// in one commit: a failure in one space writes in none. For what goes
  /// from one space to another, copied there and deleted here at once.
  Future<void> inSpaces(
    Set<String?> spaces,
    Future<void> Function(Transaction transaction, String? space) write,
  ) => _inSpaces({for (final space in spaces) space: space}, write);

  /// Runs [write] once in each space of [bySpace] with its part, all in one
  /// commit.
  Future<void> _inSpaces<T>(
    Map<String?, T> bySpace,
    Future<void> Function(Transaction transaction, T part) write,
  ) async {
    switch (bySpace.entries.toList()) {
      case []:
        return;
      case [MapEntry(key: final space, value: final rows)]:
        await inSpace(space, (transaction) => write(transaction, rows));
      case final entries:
        await _db.db.transactionForSpaces(
          _person,
          {
            for (final MapEntry(key: space) in entries) _idOf(space) ?? _person,
          },
          (spaces) async {
            for (final MapEntry(key: space, value: rows) in entries) {
              await spaces.runForSpace(
                _idOf(space) ?? _person,
                (transaction) => write(transaction, rows),
              );
            }
          },
        );
    }
  }

  static Future<String?> _own(Object row) async => null;

  static UuidValue? _idOf(String? space) =>
      space == null ? null : UuidValue.withValidation(space);

  static String _blobOf(UuidValue id) =>
      "x'${[
        for (final byte in id.toBytes()) byte.toRadixString(16).padLeft(2, '0'),
      ].join()}'";

  static UuidValue _uuidOf(Object? bytes) =>
      UuidValue.fromByteList(Uint8List.fromList(bytes! as List<int>));
}
