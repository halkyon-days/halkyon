import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/privacy/data/content_key_gateway.dart';

/// [ContentKeyGateway] in memory; several devices of one person share one,
/// as their sync would.
class FakeContentKeyGateway() implements ContentKeyGateway {
  /// The keys kept.
  final List<ContentKeyRow> rows = [];

  @override
  Future<List<ContentKeyRow>> all() async => [...rows];

  @override
  Future<void> insert({
    required String dataKeyId,
    required ContentKeyKind kind,
    required String? studysetId,
    required Uint8List sealedKey,
    required DateTime createdAt,
  }) async => rows.add((
    id: 'key-${rows.length + 1}',
    dataKeyId: dataKeyId,
    kind: kind,
    studysetId: studysetId,
    sealedKey: sealedKey,
    createdAt: createdAt,
  ));
}
