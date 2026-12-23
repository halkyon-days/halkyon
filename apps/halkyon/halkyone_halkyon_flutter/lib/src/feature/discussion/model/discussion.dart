import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';

// A published studyset's discussions (ADR 0013, decided 2026-10-15): questions
// about it, a topic in it or one of its cards, notes or steps, answered by
// anyone, the asker accepting one; comments under a question and each
// answer. Held by the instance, read by everyone signed in.

/// What kind of item a question is about.
enum DiscussionTargetKind() {
  /// The published studyset itself, or a topic in it.
  studyset,
  card,
  note,
  step,
}

/// What a question is about: an item by its id in release [version].
final class const DiscussionTarget({
  required final DiscussionTargetKind kind,
  required final String item,
  required final int version,
}) with Equatable {
  @override
  List<Object?> get props => [kind, item, version];
}

/// Why writing in a discussion was refused, or why someone may not.
enum DiscussionRefusal() {
  /// Signed in without an identity: writing needs one.
  noIdentity,

  /// No public profile: posts name their writer.
  noProfile,

  /// The studyset's author keeps the person from writing on their studysets.
  blocked,

  /// The studyset is off Explore: nothing new is asked about it.
  withdrawn,

  /// The release doesn't hold what the question is about.
  notInRelease,

  /// A title or text left empty.
  empty,

  /// A title, text or comment too long.
  tooLong,

  /// More posts in the last hour than allowed.
  tooMany,

  /// Images or sounds in a post: the person's files are theirs alone, so
  /// nobody else could see them (the app's own check).
  withFiles,
}

/// Writing in a discussion was refused, for [reason]; nothing changed.
final class DiscussionRefusedException(final DiscussionRefusal reason)
    implements Exception {
  @override
  String toString() => 'DiscussionRefusedException: ${reason.name}';
}

/// A question as a list shows it: on which published studyset, its title,
/// who asked it and what about, how many answers it has and whether one is
/// accepted; deleted (its title gone), hidden by the author, the person's
/// own, and whether something in it is new to them.
final class const DiscussionSummary({
  required final String questionId,
  required final String publicId,
  required final String studysetTitle,
  required final String title,
  required final PublicPerson? asker,
  required final bool askerIsAuthor,
  required final DiscussionTarget target,
  required final DateTime createdAt,
  required final DateTime activeAt,
  required final int answers,
  required final bool accepted,
  final bool deleted = false,
  final bool hidden = false,
  final bool mine = false,
  final bool unseen = false,
}) with Equatable {
  @override
  List<Object?> get props => [
    questionId,
    publicId,
    studysetTitle,
    title,
    asker,
    askerIsAuthor,
    target,
    createdAt,
    activeAt,
    answers,
    accepted,
    deleted,
    hidden,
    mine,
    unseen,
  ];
}

/// What a post is.
enum DiscussionPostKind() {
  question,
  answer,
  comment,
}

/// A question, an answer or a comment: who wrote it ([by]; null once
/// deleted, or without a public profile), whether the studyset's author did,
/// a question's [title], what it says ([content] for a question or an
/// answer, [text] for a comment), when, and whether it was edited, deleted,
/// hidden by the author or is the person's own. A comment is on [parentId].
final class const DiscussionPost({
  required final String id,
  required final DiscussionPostKind kind,
  required final DateTime createdAt,
  final String? parentId,
  final PublicPerson? by,
  final bool fromAuthor = false,
  final String title = '',
  final RichContent? content,
  final String text = '',
  final DateTime? editedAt,
  final bool deleted = false,
  final bool hidden = false,
  final bool mine = false,
}) with Equatable {
  /// This post deleted, or hidden or shown again, as the instance will
  /// have it once it has done so.
  DiscussionPost copyWith({bool? deleted, bool? hidden}) => DiscussionPost(
    id: id,
    kind: kind,
    createdAt: createdAt,
    parentId: parentId,
    by: by,
    fromAuthor: fromAuthor,
    title: title,
    content: content,
    text: text,
    editedAt: editedAt,
    deleted: deleted ?? this.deleted,
    hidden: hidden ?? this.hidden,
    mine: mine,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    createdAt,
    parentId,
    by,
    fromAuthor,
    title,
    content,
    text,
    editedAt,
    deleted,
    hidden,
    mine,
  ];
}

/// A discussion: its [question], on which published studyset (its title and
/// location), about what, its [answers] (the accepted one first, then the
/// oldest first) and the [comments] under both; whether the person asked it
/// (and may accept an answer) or is the studyset's author (and may hide
/// posts), and why they may not write in it ([refusal]; null when they
/// may).
final class const Discussion({
  required final DiscussionPost question,
  required final String publicId,
  required final String studysetTitle,
  required final String location,
  required final DiscussionTarget target,
  final List<DiscussionPost> answers = const [],
  final List<DiscussionPost> comments = const [],
  final String? acceptedAnswerId,
  final bool asker = false,
  final bool author = false,
  final DiscussionRefusal? refusal,
}) with Equatable {
  /// This discussion with [answerId] accepted (none where null), the
  /// accepted answer first and the others oldest first, as the instance
  /// will have it once it has done so: shown before it has (optimistic
  /// state).
  Discussion withAccepted(String? answerId) => _with(
    answers: [...answers]
      ..sort((a, b) {
        if ((a.id == answerId) != (b.id == answerId)) {
          return a.id == answerId ? -1 : 1;
        }
        return a.createdAt.compareTo(b.createdAt);
      }),
    acceptedAnswerId: answerId,
  );

  /// This discussion with the post [postId] (the question, an answer or a
  /// comment) changed by [change], as [withAccepted] shows it.
  Discussion withPost(
    String postId,
    DiscussionPost Function(DiscussionPost post) change,
  ) {
    DiscussionPost changed(DiscussionPost post) =>
        post.id == postId ? change(post) : post;
    return _with(
      question: changed(question),
      answers: [for (final answer in answers) changed(answer)],
      comments: [for (final comment in comments) changed(comment)],
      acceptedAnswerId: acceptedAnswerId,
    );
  }

  Discussion _with({
    required String? acceptedAnswerId,
    DiscussionPost? question,
    List<DiscussionPost>? answers,
    List<DiscussionPost>? comments,
  }) => Discussion(
    question: question ?? this.question,
    publicId: publicId,
    studysetTitle: studysetTitle,
    location: location,
    target: target,
    answers: answers ?? this.answers,
    comments: comments ?? this.comments,
    acceptedAnswerId: acceptedAnswerId,
    asker: asker,
    author: author,
    refusal: refusal,
  );

  /// The comments on [postId], the question or an answer, oldest first.
  List<DiscussionPost> commentsOn(String postId) => [
    for (final comment in comments)
      if (comment.parentId == postId) comment,
  ];

  @override
  List<Object?> get props => [
    question,
    publicId,
    studysetTitle,
    location,
    target,
    answers,
    comments,
    acceptedAnswerId,
    asker,
    author,
    refusal,
  ];
}

/// [target] as a location's `ask` names it: `<kind>:<item>:<version>`.
String targetQuery(DiscussionTarget target) =>
    '${target.kind.name}:${target.item}:${target.version}';

/// The target [query] names, as [targetQuery] wrote it; null for none, or
/// what isn't one.
DiscussionTarget? targetFromQuery(String? query) {
  final parts = query?.split(':');
  if (parts == null || parts.length != 3) {
    return null;
  }
  final kind = DiscussionTargetKind.values.asNameMap()[parts[0]];
  final version = int.tryParse(parts[2]);
  return kind == null || version == null || parts[1].isEmpty
      ? null
      : DiscussionTarget(kind: kind, item: parts[1], version: version);
}
