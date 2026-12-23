import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';

/// [SealedRowGateway] in memory, whose rows a test changes as an instance
/// could, and shares between "devices" as the sync engine would.
class MemorySealedRowGateway() implements SealedRowGateway {
  /// The rows, as the instance holds them.
  final byId = <String, Envelope>{};
  final _remote = StreamController<void>.broadcast();

  /// How often every row was read.
  int reads = 0;

  /// Thrown by every write while set, as a local database failing would.
  Exception? failWrites;

  /// While set, every write waits for it to complete, so that a test sees
  /// what shows before the write is done.
  Completer<void>? holdWrites;

  /// As a sync bringing others' changes.
  void bringRemoteChanges() => _remote.add(null);

  Future<void> _write() async {
    await holdWrites?.future;
    if (failWrites case final error?) {
      throw error;
    }
  }

  @override
  Future<List<SealedRow>> rows() async {
    reads++;
    return [
      for (final MapEntry(:key, :value) in byId.entries)
        (id: key, envelope: value),
    ];
  }

  @override
  Future<void> insert(SealedRow row) async {
    await _write();
    byId[row.id] = row.envelope;
  }

  @override
  Future<void> update(String id, Envelope envelope) async {
    await _write();
    if (byId.containsKey(id)) {
      byId[id] = envelope;
    }
  }

  @override
  Future<void> delete(Iterable<String> ids) async {
    await _write();
    ids.forEach(byId.remove);
  }

  @override
  Stream<void> get remoteChanges => _remote.stream;
}
