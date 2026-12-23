import 'dart:typed_data';

import 'package:halkyone_enhydra_flutter/src/core/privacy/content_key_gateway.dart';

/// [ContentKeyGateway] in memory, which tests share between "devices" as the
/// sync engine would, and change as an instance could.
class MemoryContentKeyGateway() implements ContentKeyGateway {
  /// The rows, as the instance holds them.
  final rows = <ContentKeyRow>[];

  @override
  Future<List<ContentKeyRow>> all() async => List.of(rows);

  @override
  Future<void> insert({
    required String dataKeyId,
    required Uint8List sealedKey,
  }) async => rows.add((dataKeyId: dataKeyId, sealedKey: sealedKey));
}
