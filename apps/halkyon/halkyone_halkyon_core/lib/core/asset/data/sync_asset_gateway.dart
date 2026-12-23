import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/asset/data/asset_gateway.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [AssetGateway] on the person's local database, which the sync engine keeps
/// in step with their other devices. A file of a private studyset has its
/// row's payload sealed with its tree's key ([Privacy], ADR 0019).
class SyncAssetGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final Privacy _privacy,
  final SpaceWrites _writes,
) implements AssetGateway {
  @override
  Future<AssetRow?> byId(String id) async {
    final protocol.UuidValue uuid;
    try {
      uuid = protocol.UuidValue.withValidation(id);
    } on FormatException {
      // Content can name anything; a name that is no id names no row.
      return null;
    }
    await _privacy.keys.refresh();
    return _row(await protocol.Asset.db.findById(_db, uuid));
  }

  @override
  Future<AssetRow?> bySha256(String sha256, {String? studysetId}) async {
    await _privacy.keys.refresh();
    return _row(
      await protocol.Asset.db.findFirstRow(
        _db,
        where: (t) => t.sha256.equals(sha256),
      ),
    );
  }

  @override
  Future<List<AssetRow>> all() async {
    await _privacy.keys.refresh();
    return [
      for (final asset in await protocol.Asset.db.find(_db)) ?_row(asset),
    ];
  }

  @override
  String newId() => Privacy.newId().uuid;

  @override
  Future<String> insert({
    required String id,
    required String sha256,
    required String mimeType,
    required int byteSize,
    required ByteData payload,
    String? keyId,
    // the sync engine places a row by its key: a shared studyset's files go
    // with its space's key
    String? studysetId,
  }) async {
    final sealed = _privacy.seal(
      payload,
      keyId: keyId,
      table: 'asset',
      bound: '',
      id: id,
      item: 'asset:$id',
    );
    final assetRow = protocol.Asset(
      id: protocol.UuidValue.withValidation(id),
      sha256: sha256,
      mimeType: mimeType,
      byteSize: byteSize,
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
    final asset = await _writes.forNew(
      assetRow,
      (transaction) => protocol.Asset.db.insertRow(
        _db,
        assetRow,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
    return asset.id!.uuid;
  }

  @override
  Future<void> delete(String id) async {
    final uuid = protocol.UuidValue.withValidation(id);
    if (await protocol.Asset.db.findById(_db, uuid) case final asset?) {
      // The name it came with is content (ADR 0002, rule 2).
      await _writes.forRows(
        protocol.Asset.t,
        [asset.id!],
        (transaction, _) => protocol.Asset.db.updateRow(
          _db,
          asset.copyWith(payload: redactedPayload),
          columns: (t) => [t.payload],
          transaction: transaction,
        ),
      );
      await _writes.forRows(
        protocol.Asset.t,
        [uuid],
        (transaction, _) => protocol.Asset.db.deleteWhere(
          _db,
          where: (t) => t.id.equals(uuid),
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  AssetRow? _row(protocol.Asset? asset) {
    if (asset == null) {
      return null;
    }
    // A file this device saw sealed never counts as readable again (the
    // reading of 22 Oct): a readable row in its place nobody signed is
    // locked.
    final opened = _privacy.openItem(
      (keyId: asset.keyId, nonce: asset.nonce, payload: asset.payload),
      table: 'asset',
      bound: '',
      id: asset.id!.uuid,
      item: 'asset:${asset.id!.uuid}',
      treeKey: null,
    );
    return (
      id: asset.id!.uuid,
      sha256: asset.sha256,
      mimeType: asset.mimeType,
      byteSize: asset.byteSize,
      payload: switch (opened) {
        Readable(:final payload) => payload,
        Locked() => redactedPayload,
      },
      keyId: asset.keyId,
      locked: opened is Locked,
    );
  }
}
