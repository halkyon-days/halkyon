import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';

/// The boundary to the instance's discussions (ADR 0013). Writing throws
/// [DiscussionRefusedException] when refused, and [DiscussionMissing] for
/// something the person can't see; tests replace it with a fake.
abstract interface class DiscussionGateway() {
  /// The questions on the published studyset [publicId], those last active
  /// first, a [page] at a time: within the topic [topic] (a studyset's id in
  /// the release), about [item] alone, or with [query] in their titles.
  Future<List<DiscussionSummary>> list(
    String publicId, {
    String? topic,
    DiscussionTarget? item,
    String? query,
    int page = 0,
  });

  /// The question [questionId] with its answers and comments.
  Future<Discussion> read(String questionId);

  /// Why the person may not ask about [publicId]; null when they may.
  Future<DiscussionRefusal?> askRefusal(String publicId);

  /// Asks [title], saying [content], about [target] of [publicId]; returns
  /// the question's id.
  Future<String> ask(
    String publicId,
    DiscussionTarget target,
    String title,
    RichContent content,
  );

  /// Answers the question [questionId]; returns the answer's id.
  Future<String> answer(String questionId, RichContent content);

  /// Comments [text] on [onId], a question or an answer; returns the
  /// comment's id.
  Future<String> comment(String onId, String text);

  /// Changes what the person's question or answer [postId] says, and a
  /// question's [title] where given.
  Future<void> edit(String postId, RichContent content, {String? title});

  /// Changes what the person's comment [commentId] says.
  Future<void> editComment(String commentId, String text);

  /// Deletes the person's post [postId].
  Future<void> delete(String postId);

  /// Accepts [answerId] as the answer to the person's question
  /// [questionId]; null accepts none.
  Future<void> accept(String questionId, String? answerId);

  /// Hides the post [postId] on the person's published studyset, or shows
  /// it again.
  Future<void> hide(String postId, {required bool hidden});

  /// The discussions the person follows, those last active first.
  Future<List<DiscussionSummary>> inbox();

  /// How many of them have something new.
  Future<int> unseen();

  /// Records that the person read the discussion [questionId].
  Future<void> markSeen(String questionId);

  /// Keeps the person with [handle] from writing on the person's published
  /// studysets: what they wrote there shows to them alone. The same block
  /// as reports' and suggestions'.
  Future<void> block(String handle);
}

/// What was asked for isn't there, or isn't the person's to see or change.
final class DiscussionMissing() implements Exception;
