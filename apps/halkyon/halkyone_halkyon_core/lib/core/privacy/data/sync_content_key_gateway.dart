import 'dart:typed_data';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/content_key_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [ContentKeyGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices.
class SyncContentKeyGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
) implements ContentKeyGateway {
  @override
  Future<List<ContentKeyRow>> all() async => [
    for (final key in await protocol.ContentKey.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      if (ContentKeyKind.values.asNameMap()[key.kind] case final kind?)
        (
          id: key.id!.uuid,
          dataKeyId: key.dataKeyId,
          kind: kind,
          studysetId: key.studysetId?.uuid,
          sealedKey: Uint8List.sublistView(key.sealedKey),
          createdAt: key.createdAt,
        ),
  ];

  @override
  Future<void> insert({
    required String dataKeyId,
    required ContentKeyKind kind,
    required String? studysetId,
    required Uint8List sealedKey,
    required DateTime createdAt,
  }) async {
    await protocol.ContentKey.db.insertRow(
      _db,
      protocol.ContentKey(
        dataKeyId: dataKeyId,
        kind: kind.name,
        studysetId: studysetId == null
            ? null
            : protocol.UuidValue.withValidation(studysetId),
        sealedKey: ByteData.sublistView(sealedKey),
        createdAt: createdAt.toUtc(),
      ),
    );
    _sync.requestSync();
  }
}
