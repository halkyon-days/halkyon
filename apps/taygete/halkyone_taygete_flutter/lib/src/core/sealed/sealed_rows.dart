import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart' show Uuid;
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';

/// A row as opened: its `id` and what it holds, or `content` null where it
/// doesn't open here (readable, as only the instance could have made it; of
/// another key; of a newer schema): shown as locked, never half.
typedef Opened<T> = ({String id, T? content});

/// The rows of one of Taygete's synced tables on Serverpod's engine (ADR
/// 0030, D7), each sealed with the person's key for its table and row
/// ([PayloadEnvelope]), so the instance can neither read one nor move it to
/// another row: as Myrmex's `SealedRows`, without shared
/// spaces, as Taygete shares none. The sealed gateways of plans, strength
/// plans, routes, places and weights are built on it.
class SealedRows<T>(
  final SealedRowGateway _gateway,

  /// The person's key.
  final TaygeteKeys keys, {

  /// The table, which every payload is sealed for.
  required final String table,

  /// [T] as its payload, before sealing.
  required final ByteData Function(T content) encode,

  /// The [T] a payload holds; null where it can't be read.
  required final T? Function(ByteData payload) decode,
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

  /// Keeps a new row, sealed, under [id] where given (the one it had where
  /// it was exported, ADR 0075, D4), and returns its ID; throws [KeysMissing]
  /// where this device can't seal, nothing written.
  Future<String> insert(T content, {String? id}) async {
    final kept = id ?? const Uuid().v7();
    await _gateway.insert((id: kept, envelope: await _sealed(kept, content)));
    _changes.add(null);
    return kept;
  }

  /// Replaces the row [id]'s content; throws [KeysMissing] where this device
  /// can't seal.
  Future<void> update(String id, T content) async {
    await _gateway.update(id, await _sealed(id, content));
    _changes.add(null);
  }

  Future<void> delete(String id) async {
    await _gateway.delete(id);
    _changes.add(null);
  }

  /// Closes what it holds open.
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
