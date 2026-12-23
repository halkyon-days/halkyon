import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/asset/data/asset_gateway.dart';

/// An asset row as tests write one: readable, unless
/// `FakeAssetGateway.receiveRemote` is told its key.
typedef FakeAssetRow = ({
  String id,
  String sha256,
  String mimeType,
  int byteSize,
  ByteData payload,
});

/// An [AssetGateway] in memory: ids are `asset-001`, `asset-002`, … in the
/// order of creation. Payloads are kept as given: sealing them is the
/// envelope's, which its own tests cover. Where [spaces] is given (each
/// studyset's space), it keeps rows by space: one added in a studyset in its space, any other in the person's
/// own, and a studyset's files are looked for in its space alone.
class FakeAssetGateway({final Map<String, String>? spaces})
    implements AssetGateway {
  final _rows = <String, AssetRow>{};

  /// The space each row is in, where [spaces] is given; the person's own
  /// is ''.
  final _spaceOfRow = <String, String>{};

  String _spaceOfStudyset(String? studysetId) =>
      studysetId == null ? '' : spaces?[studysetId] ?? studysetId;
  var _next = 1;

  /// The rows, in the order they were stored.
  List<AssetRow> get rows => [..._rows.values];

  /// The rows deleted, in order.
  final deleted = <String>[];

  /// Stores [row] as if another device had written it and a sync had
  /// brought it here, sealed with [keyId] if given, [locked] where that key
  /// doesn't open here.
  void receiveRemote(FakeAssetRow row, {String? keyId, bool locked = false}) =>
      _rows[row.id] = (
        id: row.id,
        sha256: row.sha256,
        mimeType: row.mimeType,
        byteSize: row.byteSize,
        payload: row.payload,
        keyId: keyId,
        locked: locked,
      );

  @override
  Future<AssetRow?> byId(String id) async => _rows[id];

  @override
  // anywhere where rows go by their key; in the studyset's space alone where
  // rows are kept by space
  Future<AssetRow?> bySha256(String sha256, {String? studysetId}) async => _rows
      .values
      .where(
        (row) =>
            row.sha256 == sha256 &&
            (spaces == null ||
                studysetId == null ||
                (_spaceOfRow[row.id] ?? '') == _spaceOfStudyset(studysetId)),
      )
      .firstOrNull;

  /// The studyset each row was added in, where one was named.
  final studysetOf = <String, String>{};

  @override
  Future<List<AssetRow>> all() async => [..._rows.values];

  @override
  String newId() => 'asset-${'${_next++}'.padLeft(3, '0')}';

  @override
  Future<String> insert({
    required String id,
    required String sha256,
    required String mimeType,
    required int byteSize,
    required ByteData payload,
    String? keyId,
    String? studysetId,
  }) async {
    if (studysetId != null) {
      studysetOf[id] = studysetId;
    }
    if (spaces != null) {
      _spaceOfRow[id] = _spaceOfStudyset(studysetId);
    }
    _rows[id] = (
      id: id,
      sha256: sha256,
      mimeType: mimeType,
      byteSize: byteSize,
      payload: payload,
      keyId: keyId,
      locked: false,
    );
    return id;
  }

  @override
  Future<void> delete(String id) async {
    if (_rows.remove(id) != null) {
      deleted.add(id);
    }
  }
}
