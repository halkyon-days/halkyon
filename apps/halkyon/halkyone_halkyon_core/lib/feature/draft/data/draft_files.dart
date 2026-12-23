import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';

/// The files a suggestion brings, as its pack's `files.json` lists them by
/// the writer's asset IDs, each fetched through [_fetch] when first read:
/// so a suggestion's PDF opens in the reader, and its images show, before
/// it is accepted (Halkyon's ADR 0065, D17).
final class DraftFiles(
  final Map<String, Object?> _index,
  final Future<Uint8List> Function(String assetId) _fetch,
) implements ForeignFiles {
  /// The files of [pack], fetched through [fetch].
  factory of(
    DraftPack pack,
    Future<Uint8List> Function(String assetId) fetch,
  ) => DraftFiles(switch (pack.items['files.json']) {
    final Map<String, Object?> index => index,
    _ => const {},
  }, fetch);

  @override
  ({String sha256, String mimeType, String fileName, int? byteSize})? describe(
    String id,
  ) => switch (_index[id]) {
    {'sha256': final String sha256, 'mimeType': final String mimeType} &&
        final Map<String, Object?> file =>
      (
        sha256: sha256,
        mimeType: mimeType,
        fileName: switch (file['payload']) {
          {'fileName': final String name} => name,
          _ => '',
        },
        byteSize: switch (file['byteSize']) {
          final int size => size,
          _ => null,
        },
      ),
    _ => null,
  };

  @override
  Future<Uint8List> bytesOf(String id) => _fetch(id);
}
