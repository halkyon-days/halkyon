import 'package:equatable/equatable.dart';

/// A file attached to the task [taskId]'s description, or to its comment
/// [commentId] (Halkyon's ADR 0043, D1, D8): its [name], [mimeType] and
/// [byteSize] as it was added, and [sha256], the hash of the file before it
/// was sealed, which tells the file opened from one changed.
final class const AttachmentContent({
  required final String taskId,
  final String? commentId,
  required final String name,
  required final String mimeType,
  required final int byteSize,
  required final String sha256,
  required final DateTime addedAt,
}) with Equatable {
  /// Whether it shows as a picture: an image the app can draw.
  bool get isImage => _drawn.contains(mimeType);

  static const _drawn = {
    'image/png',
    'image/jpeg',
    'image/gif',
    'image/webp',
    'image/bmp',
  };

  @override
  List<Object?> get props => [
    taskId,
    commentId,
    name,
    mimeType,
    byteSize,
    sha256,
    addedAt,
  ];
}

/// An attachment as kept: its [id], the hash of its sealed file as the
/// server keeps it ([storedSha256]), and [content] null where it doesn't
/// open here.
final class const StoredAttachment(
  final String id,
  final String storedSha256,
  final AttachmentContent? content,
) with Equatable {
  @override
  List<Object?> get props => [id, storedSha256, content];
}
