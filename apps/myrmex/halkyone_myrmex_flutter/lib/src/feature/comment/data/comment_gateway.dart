import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';

/// A comment as kept: its `id` and its content, null where it doesn't open.
typedef KeptComment = ({String id, CommentContent? content});

/// Where the comments on the person's tasks are kept (ADR 0033, D36):
/// sealed rows synced with Serverpod's engine (`SealedCommentGateway`), each
/// in its task's space.
abstract interface class CommentGateway() {
  /// Every comment, by when it was made.
  Future<List<KeptComment>> all();

  /// Keeps a new comment, under [id] where given, in the shared [space] where
  /// given (its task's), and returns its ID.
  Future<String> insert(CommentContent content, {String? id, String? space});

  /// Replaces the comment [id]'s content.
  Future<void> update(String id, CommentContent content);

  /// Deletes the comments [ids] together.
  Future<void> delete(Iterable<String> ids);

  /// Fires when the comments changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
