import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_client/halkyone_enhydra_client.dart'
    as protocol;
import 'package:halkyone_enhydra_flutter/src/core/privacy/content_key_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [ContentKeyGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices.
class SyncContentKeyGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements ContentKeyGateway {
  @override
  Future<List<ContentKeyRow>> all() async => [
    for (final key in await protocol.ContentKey.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      (
        dataKeyId: key.dataKeyId,
        sealedKey: Uint8List.sublistView(key.sealedKey),
      ),
  ];

  @override
  Future<void> insert({
    required String dataKeyId,
    required Uint8List sealedKey,
  }) async {
    await protocol.ContentKey.db.insertRow(
      _db,
      protocol.ContentKey(
        dataKeyId: dataKeyId,
        sealedKey: ByteData.sublistView(sealedKey),
      ),
    );
    _sync.requestSync();
  }
}
