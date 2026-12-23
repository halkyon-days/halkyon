import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_row_gateway.dart';

/// [ProfileRowGateway] in memory, whose rows a test changes as an instance
/// could.
class MemoryProfileGateway() implements ProfileRowGateway {
  final rows = <String, Envelope>{};
  final _remote = StreamController<void>.broadcast();

  /// As a sync bringing others' changes.
  void bringRemoteChanges() => _remote.add(null);

  @override
  Future<Envelope?> read(String id) async => rows[id];

  @override
  Future<void> write(String id, Envelope envelope) async => rows[id] = envelope;

  @override
  Stream<void> get remoteChanges => _remote.stream;
}
