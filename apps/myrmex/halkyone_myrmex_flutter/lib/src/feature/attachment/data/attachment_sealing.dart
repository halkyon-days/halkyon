import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';

/// How attachments are sealed where they are kept, as Halkyon's
/// `AssetSealing`: their rows and files sealed with the person's key or their
/// shared space's ([KeyedAttachmentSealing]).
abstract interface class AttachmentSealing() {
  /// Reads what sealing needs anew (the keys) before rows are opened.
  Future<void> refresh();

  /// The envelope [payload] is kept in, for the row [id], in the shared
  /// [space] where given; throws where this device can't seal.
  Future<Envelope> sealRow(
    ByteData payload, {
    required String id,
    String? space,
  });

  /// What the row [id]'s [envelope] holds; null where it doesn't open here.
  ByteData? openRow(Envelope envelope, {required String id});

  /// [bytes] as kept and uploaded, for the row [id], in the shared [space]
  /// where given.
  Future<Uint8List> sealFile(
    Uint8List bytes, {
    required String id,
    String? space,
  });

  /// What [kept] holds, for the row [id]; null where it doesn't open here.
  Uint8List? openFile(Uint8List kept, {required String id});
}

/// Sealed with the person's key, or their shared space's (ADR 0033, D5; ADR
/// 0052, D13): a row for its table and ID, a file for its row
/// (halkyone_app's [SealedFile]), so the instance sees neither, and a row no
/// key sealed is one the instance made up.
class KeyedAttachmentSealing(final MyrmexKeys _keys)
    implements AttachmentSealing {
  /// The table every payload is sealed for.
  static const _table = 'attachment';

  late final _envelope = PayloadEnvelope(_keys.cipher);

  @override
  Future<void> refresh() => _keys.refresh();

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<Envelope> sealRow(
    ByteData payload, {
    required String id,
    String? space,
  }) async => _envelope.seal(
    payload,
    keyId: await _keys.keyToWrite(space: space),
    table: _table,
    id: id,
  );

  @override
  ByteData? openRow(Envelope envelope, {required String id}) {
    if (envelope.keyId == null) {
      // Readable: one the instance made up.
      return null;
    }
    return switch (_envelope.open(envelope, table: _table, id: id)) {
      Readable(:final payload) => payload,
      Locked() => null,
    };
  }

  @override
  Future<Uint8List> sealFile(
    Uint8List bytes, {
    required String id,
    String? space,
  }) async => SealedFile.seal(
    _keys.cipher,
    bytes,
    keyId: await _keys.keyToWrite(space: space),
    context: _fileContext(id),
  );

  @override
  Uint8List? openFile(Uint8List kept, {required String id}) =>
      SealedFile.open(_keys.cipher, kept, context: _fileContext(id));

  /// What a file is sealed for: its row, so it opens for no other.
  static List<int> _fileContext(String id) => utf8.encode('$_table|$id|file');
}
