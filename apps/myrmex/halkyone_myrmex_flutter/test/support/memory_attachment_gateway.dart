import 'dart:async';

import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_gateway.dart';

/// [AttachmentGateway] in memory, whose rows a test changes as an instance
/// could, and shares between "devices" as the sync engine would.
class MemoryAttachmentGateway() implements AttachmentGateway {
  /// The rows, as the instance holds them, by ID.
  final byId = <String, AttachmentRow>{};
  final _remote = StreamController<void>.broadcast();

  /// As a sync bringing others' changes.
  void bringRemoteChanges() => _remote.add(null);

  @override
  Future<List<AttachmentRow>> rows() async => [...byId.values];

  @override
  Future<void> insert(AttachmentRow row) async => byId[row.id] = row;

  @override
  Future<void> delete(Iterable<String> ids) async => ids.forEach(byId.remove);

  @override
  Stream<void> get remoteChanges => _remote.stream;
}
