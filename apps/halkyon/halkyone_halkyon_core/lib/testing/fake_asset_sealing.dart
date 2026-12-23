import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_content/testing.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_sealing.dart';

/// [AssetSealing] for tests: the studysets in [keys] are private, sealed
/// with the key named; the others readable. Files are sealed with
/// [FakeContentCipher], bound to their row as the real ones are, behind a
/// header naming their key.
class FakeAssetSealing({
  /// Each private studyset's key, by its id.
  final Map<String, String> keys = const {},

  /// Each private item's key, by its id.
  final Map<String, String> itemKeys = const {},
}) implements AssetSealing {
  /// The cipher the keys are open in; [keys]' keys are opened on first use.
  final cipher = FakeContentCipher();

  var _unlocked = false;

  void _unlock() {
    if (_unlocked) {
      return;
    }
    _unlocked = true;
    unawaited(
      cipher.unlock(
        UnlockedAccountKeys(
          encryptionPublicKey: Uint8List.fromList(List.filled(32, 1)),
          encryptionSecretKey: Uint8List.fromList(List.filled(32, 2)),
          signingPublicKey: Uint8List.fromList(List.filled(32, 3)),
          signingSecretKey: Uint8List.fromList(List.filled(64, 4)),
        ),
      ),
    );
    <String>{...keys.values, ...itemKeys.values}.forEach(cipher.newKey);
  }

  @override
  Future<String?> keyOfStudyset(String studysetId) async => keys[studysetId];

  @override
  Future<String?> keyToWriteIn(String studysetId) async => keys[studysetId];

  @override
  Future<String?> keyOfItem(ItemKind kind, String id) async => itemKeys[id];

  @override
  Uint8List sealFile(
    Uint8List plain, {
    required String keyId,
    required String assetId,
  }) {
    _unlock();
    final sealed = cipher.seal(
      plain,
      keyId: keyId,
      context: utf8.encode('asset|$assetId|file'),
    );
    final id = utf8.encode(keyId);
    return Uint8List.fromList([id.length, ...id, ...sealed.payload]);
  }

  @override
  Uint8List? openFile(Uint8List sealed, {required String assetId}) {
    _unlock();
    if (sealed.isEmpty || sealed.length < 1 + sealed[0]) {
      return null;
    }
    final keyId = utf8.decode(
      Uint8List.sublistView(sealed, 1, 1 + sealed[0]),
      allowMalformed: true,
    );
    return cipher.unseal(
      SealedPayload(
        keyId: keyId,
        nonce: Uint8List(24),
        payload: Uint8List.sublistView(sealed, 1 + sealed[0]),
      ),
      context: utf8.encode('asset|$assetId|file'),
    );
  }
}
