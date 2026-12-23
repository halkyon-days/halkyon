import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// A file of the person's content (an image or a sound), on this device and
/// ready to show or play.
class const StoredFile({
  /// Its content.
  required final Uint8List bytes,

  /// Its media type, e.g. 'image/png' or 'audio/mpeg'.
  required final String mimeType,

  /// The name it came with.
  required final String fileName,

  /// Where it is on this device, for players that read files.
  required final String path,
}) with Equatable {
  @override
  List<Object?> get props => [bytes, mimeType, fileName, path];
}
