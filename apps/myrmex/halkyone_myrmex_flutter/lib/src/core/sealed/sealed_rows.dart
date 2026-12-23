import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' show Uuid;
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';

/// A row as opened: its `id` and what it holds, or `content` null where it
/// doesn't open here (another person's, readable, moved from another row,
/// of a newer schema): shown as locked, never half.
typedef Opened<T> = ({String id, T? content});

/// The rows of one of Todo's synced tables (ADR 0033, D5, D6), each sealed
/// with the person's key for its table and row ([PayloadEnvelope]), so the
/// instance can neither read one nor move it to another row; a readable row
/// is one the instance made up. The repositories of projects, sections,
/// tasks and labels are built on it.
class SealedRows<T>(
  final SealedRowGateway _gateway,

  /// The person's key.
  final MyrmexKeys keys, {

  /// The table, which every payload is sealed for.
  required final String table,

  /// [T] as its payload, before sealing.
  required final ByteData Function(T content) encode,

  /// The [T] a payload holds; null where it can't be read.
  required final T? Function(ByteData payload) decode,

  /// Which shared space each row is in (ADR 0052, D15); none: every row is
  /// the person's own.
  final RowSpaces? spaces,
}) {
  StreamSubscription<void>? _remote;

  /// This device's changes, and those a sync brings while anyone listens.
  late final StreamController<void> _changes = StreamController.broadcast(
    onListen: () => _remote = _gateway.remoteChanges.listen(_changes.add),
    onCancel: () => _remote?.cancel(),
  );

  late final _envelope = PayloadEnvelope(keys.cipher);

  /// Fires when the rows changed, here or on the person's other devices.
  Stream<void> get changes => _changes.stream;

  /// Every row, opened where it opens, by ID (so by when it was made, as
  /// UUID v7 tells).
  Future<List<Opened<T>>> all() async {
    await keys.refresh();
    final rows = await _gateway.rows()
      ..sort((a, b) => a.id.compareTo(b.id));
    return [
      for (final row in rows)
        (
          id: row.id,
          content: switch (_open(row.envelope, row.id)) {
            final payload? => decode(payload),
            null => null,
          },
        ),
    ];
  }

  /// Whether a row [id] is kept, opened or not.
  Future<bool> has(String id) async =>
      (await _gateway.rows()).any((row) => row.id == id);

  /// Keeps a new row, under [id] where given (a keyed one), in the shared
  /// [space] where given, sealed with its key, and returns its ID; throws
  /// [KeysMissing] where this device can't seal, and [SpaceKeyMissing]
  /// where [space] has no key open here, nothing written.
  Future<String> insert(T content, {String? id, String? space}) async {
    await _writable([space]);
    final rowId = id ?? const Uuid().v7();
    final envelope = await _sealed(rowId, content, space);
    if (space != null) {
      spaces!.place(rowId, space);
    }
    await _gateway.insert((id: rowId, envelope: envelope));
    _changes.add(null);
    return rowId;
  }

  /// Replaces the row [id]'s content; throws [KeysMissing] where this device
  /// can't seal.
  Future<void> update(String id, T content) async {
    final space = await _spaceOf(id);
    await _writable([space]);
    await _gateway.update(id, await _sealed(id, content, space));
    _changes.add(null);
  }

  /// Replaces the content of each row [contents] names, firing [changes]
  /// once for all of them rather than once a row; seals them all before
  /// writing any, so it throws [KeysMissing] where this device can't seal
  /// with nothing written.
  Future<void> updateAll(Map<String, T> contents) async {
    if (contents.isEmpty) {
      return;
    }
    final spaceOf = {
      for (final id in contents.keys) id: await _spaceOf(id),
    };
    await _writable(spaceOf.values);
    final sealed = {
      for (final MapEntry(:key, :value) in contents.entries)
        key: await _sealed(key, value, spaceOf[key]),
    };
    try {
      for (final MapEntry(:key, :value) in sealed.entries) {
        await _gateway.update(key, value);
      }
    } finally {
      // Those written before a failure are changed too.
      _changes.add(null);
    }
  }

  /// Deletes the rows [ids] together.
  Future<void> delete(Iterable<String> ids) async {
    await _writable([for (final id in ids) await _spaceOf(id)]);
    await _gateway.delete(ids);
    _changes.add(null);
  }

  /// Closes what it holds open.
  Future<void> dispose() => _changes.close();

  /// Throws [ViewOnly] where any of [spaces] is one the person only views
  /// (ADR 0052, D12), before anything is written.
  Future<void> _writable(Iterable<String?> spaces) async {
    if (spaces.every((space) => space == null)) {
      return;
    }
    final viewOnly = await this.spaces!.viewOnly();
    for (final space in spaces) {
      if (space != null && viewOnly.contains(space)) {
        throw ViewOnly(space);
      }
    }
  }

  /// The shared space the row [id] is in, whose key it is sealed with
  /// again as it changes; null for the person's own.
  Future<String?> _spaceOf(String id) async => await spaces?.of(table, id);

  Future<Envelope> _sealed(String id, T content, String? space) async =>
      _envelope.seal(
        encode(content),
        keyId: await keys.keyToWrite(space: space),
        table: table,
        id: id,
      );

  ByteData? _open(Envelope envelope, String id) {
    if (envelope.keyId == null) {
      return null;
    }
    return switch (_envelope.open(envelope, table: table, id: id)) {
      Readable(:final payload) => payload,
      Locked() => null,
    };
  }
}
