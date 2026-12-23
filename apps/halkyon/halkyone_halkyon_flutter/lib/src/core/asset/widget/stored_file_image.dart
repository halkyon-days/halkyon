import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';

/// The image in the person's file [assetId], as [assets] has it: from this
/// device, else downloaded.
///
/// Flutter's image cache keeps it by the file and the person's repository, so
/// nothing of one person's shows for another's. One that can't be had now is
/// not kept, so showing it again asks again.
@immutable
class const StoredFileImage(
  /// The person's files.
  final AssetRepository assets,

  /// The image's asset row.
  final String assetId,
) extends ImageProvider<StoredFileImage> {
  @override
  Future<StoredFileImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    StoredFileImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(key, decode), scale: 1);

  Future<Codec> _load(StoredFileImage key, ImageDecoderCallback decode) async {
    final file = await assets.fileOf(assetId);
    if (file == null) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      throw FileNotHereException(assetId);
    }
    return await decode(await ImmutableBuffer.fromUint8List(file.bytes));
  }

  @override
  bool operator ==(Object other) =>
      other is StoredFileImage &&
      identical(other.assets, assets) &&
      other.assetId == assetId;

  @override
  int get hashCode => Object.hash(identityHashCode(assets), assetId);
}

/// The file [assetId] is neither on this device nor to be had from the
/// server now: not uploaded yet, or no connection.
final class const FileNotHereException(
  /// The file's asset row.
  final String assetId,
) implements Exception {
  @override
  String toString() => 'The file $assetId is not available.';
}
