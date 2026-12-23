import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_row_gateway.dart';

/// [SealedRowGateway] in memory, whose rows a test changes as an instance
/// could, and shares between "devices" as the sync engine would.
class MemorySealedRowGateway() implements SealedRowGateway {
  /// The rows, as the instance holds them.
  final byId = <String, Envelope>{};
  final _remote = StreamController<void>.broadcast();

  /// As a sync bringing others' changes.
  void bringRemoteChanges() => _remote.add(null);

  @override
  Future<List<SealedRow>> rows() async => [
    for (final MapEntry(:key, :value) in byId.entries)
      (id: key, envelope: value),
  ];

  @override
  Future<void> insert(SealedRow row) async => byId[row.id] = row.envelope;

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (byId.containsKey(id)) {
      byId[id] = envelope;
    }
  }

  @override
  Future<void> delete(Iterable<String> ids) async => ids.forEach(byId.remove);

  @override
  Stream<void> get remoteChanges => _remote.stream;
}
