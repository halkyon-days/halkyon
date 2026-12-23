import 'dart:async';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';

/// Published studysets' discussions (ADR 0013), on the instance: what the
/// person reads and writes there. Written text is checked here first: never
/// blank, and no images or sounds, which live in the person's own files
/// and nobody else could see. Says when it wrote something ([changes]), so
/// lists and the inbox read anew.
class DiscussionRepository(final DiscussionGateway _gateway) {
  final _changes = StreamController<void>.broadcast();

  /// Fires whenever the person wrote or changed something.
  Stream<void> get changes => _changes.stream;

  /// The questions on the published studyset [publicId], those last active
  /// first, a [page] at a time: within [topic], about [item], or with
  /// [query] in their titles.
  Future<List<DiscussionSummary>> list(
    String publicId, {
    String? topic,
    DiscussionTarget? item,
    String? query,
    int page = 0,
  }) => _gateway.list(
    publicId,
    topic: topic,
    item: item,
    query: query,
    page: page,
  );

  /// How many questions a page of [list] holds at most.
  static const page = 30;

  /// The question [questionId] with its answers and comments.
  Future<Discussion> read(String questionId) => _gateway.read(questionId);

  /// Why the person may not ask about [publicId]; null when they may.
  Future<DiscussionRefusal?> askRefusal(String publicId) =>
      _gateway.askRefusal(publicId);

  /// Asks [title], saying [content], about [target] of [publicId]; returns
  /// the question's id.
  Future<String> ask(
    String publicId,
    DiscussionTarget target,
    String title,
    RichContent content,
  ) => _written(() {
    _check(content);
    if (title.trim().isEmpty) {
      throw DiscussionRefusedException(DiscussionRefusal.empty);
    }
    return _gateway.ask(publicId, target, title.trim(), content);
  });

  /// Answers the question [questionId]; returns the answer's id.
  Future<String> answer(String questionId, RichContent content) => _written(() {
    _check(content);
    return _gateway.answer(questionId, content);
  });

  /// Comments [text] on [onId], a question or an answer.
  Future<String> comment(String onId, String text) => _written(() {
    if (text.trim().isEmpty) {
      throw DiscussionRefusedException(DiscussionRefusal.empty);
    }
    return _gateway.comment(onId, text.trim());
  });

  /// Changes what the person's question or answer [postId] says, and a
  /// question's [title] where given.
  Future<void> edit(String postId, RichContent content, {String? title}) =>
      _written(() {
        _check(content);
        return _gateway.edit(postId, content, title: title?.trim());
      });

  /// Changes what the person's comment [commentId] says.
  Future<void> editComment(String commentId, String text) => _written(() {
    if (text.trim().isEmpty) {
      throw DiscussionRefusedException(DiscussionRefusal.empty);
    }
    return _gateway.editComment(commentId, text.trim());
  });

  /// Deletes the person's post [postId].
  Future<void> delete(String postId) => _written(() => _gateway.delete(postId));

  /// Accepts [answerId] for the person's question [questionId]; null
  /// accepts none.
  Future<void> accept(String questionId, String? answerId) =>
      _written(() => _gateway.accept(questionId, answerId));

  /// Hides the post [postId] on the person's published studyset, or shows
  /// it again.
  Future<void> hide(String postId, {required bool hidden}) =>
      _written(() => _gateway.hide(postId, hidden: hidden));

  /// The discussions the person follows, those last active first.
  Future<List<DiscussionSummary>> inbox() => _gateway.inbox();

  /// How many of them have something new.
  Future<int> unseen() => _gateway.unseen();

  /// Records that the person read the discussion [questionId]; lists then
  /// read anew, as what is new in them changed.
  Future<void> markSeen(String questionId) =>
      _written(() => _gateway.markSeen(questionId));

  /// Keeps [person] from writing on the person's published studysets.
  Future<void> block(PublicPerson person) =>
      _written(() => _gateway.block(person.handle));

  Future<void> dispose() => _changes.close();

  /// Runs [write], then says something changed.
  Future<T> _written<T>(Future<T> Function() write) async {
    final result = await write();
    if (!_changes.isClosed) {
      _changes.add(null);
    }
    return result;
  }

  /// Refuses blank [content], or content holding images or sounds.
  static void _check(RichContent content) {
    if (content.isBlank) {
      throw DiscussionRefusedException(DiscussionRefusal.empty);
    }
    if (content.hasImages || content.hasSounds) {
      throw DiscussionRefusedException(DiscussionRefusal.withFiles);
    }
  }
}
