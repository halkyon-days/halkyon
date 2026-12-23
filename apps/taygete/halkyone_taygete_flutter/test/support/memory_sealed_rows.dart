import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';

/// [SealedRowGateway] in memory, whose rows ([kept]) a test changes as an
/// instance could.
class MemorySealedRows() implements SealedRowGateway {
  final kept = <String, Envelope>{};
  final _remote = StreamController<void>.broadcast();

  /// As a sync bringing others' changes.
  void bringRemoteChanges() => _remote.add(null);

  @override
  Future<List<SealedRow>> rows() async => [
    for (final MapEntry(:key, :value) in kept.entries)
      (id: key, envelope: value),
  ];

  @override
  Future<void> insert(SealedRow row) async => kept[row.id] = row.envelope;

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (kept.containsKey(id)) {
      kept[id] = envelope;
    }
  }

  @override
  Future<void> delete(String id) async => kept.remove(id);

  @override
  Stream<void> get remoteChanges => _remote.stream;
}
