import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_client/halkyone_enhydra_client.dart' show Uuid;
import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/records/enhydra_records.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_row_gateway.dart';

/// The rows of one of Enhydra's synced tables (ADR 0038, D7), each sealed
/// with the person's key for its table and row ([PayloadEnvelope]), so the
/// instance can neither read one nor move it to another row; a readable row
/// is one the instance made up.
class SealedRows<T>(
  final SealedRowGateway _gateway,

  /// The person's key.
  final EnhydraKeys keys, {

  /// The table, which every payload is sealed for.
  required final String table,

  /// [T] as its payload, before sealing.
  required final ByteData Function(T content) encode,

  /// The [T] a payload holds; null where it can't be read.
  required final T? Function(ByteData payload) decode,

  /// What the names of [idOf]'s rows begin with, before their parts, each
  /// keyed by the account ([EnhydraKeys.rowId]): never changed, or a row
  /// kept is written again under another ID.
  final String keyedAs = 'meditate',
}) implements EnhydraRecords<T> {
  StreamSubscription<void>? _remote;

  /// This device's changes, and those a sync brings while anyone listens.
  late final StreamController<void> _changes = StreamController.broadcast(
    onListen: () => _remote = _gateway.remoteChanges.listen(_changes.add),
    onCancel: () => _remote?.cancel(),
  );

  late final _envelope = PayloadEnvelope(keys.cipher);

  @override
  Stream<void> get changes => _changes.stream;

  @override
  String idOf(List<String> parts) => keys.rowId([keyedAs, ...parts].join('/'));

  @override
  bool get readable => keys.unlocked;

  @override
  Future<List<KeptRecord<T>>> all() async {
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

  @override
  Future<bool> has(String id) async =>
      (await _gateway.rows()).any((row) => row.id == id);

  @override
  Future<String> insert(T content, {String? id}) async {
    final rowId = id ?? const Uuid().v7();
    await _gateway.insert((id: rowId, envelope: await _sealed(rowId, content)));
    _changes.add(null);
    return rowId;
  }

  @override
  Future<void> update(String id, T content) async {
    await _gateway.update(id, await _sealed(id, content));
    _changes.add(null);
  }

  @override
  Future<void> delete(Iterable<String> ids) async {
    await _gateway.delete(ids);
    _changes.add(null);
  }

  @override
  Future<void> dispose() => _changes.close();

  Future<Envelope> _sealed(String id, T content) async => _envelope.seal(
    encode(content),
    keyId: await keys.keyToWrite(),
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
