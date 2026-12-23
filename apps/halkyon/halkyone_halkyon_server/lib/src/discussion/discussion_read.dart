import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// What a person sees of a published studyset's discussions (ADR 0013), and
// whether they may write in them.
//
// Everyone signed in reads them, but for what the studyset's author hid
// (then only its writer and the author see it) and what a person the author
// blocked wrote (then only they see it). A comment shows only with what it
// is on, and what is in a question only with the question.

/// Some questions with what is in them, as one person ([viewer]) may see
/// them.
final class DiscussionReading {
  DiscussionReading._(this._session, this.viewer);

  /// Reads what is in [questions], and who wrote it, with the published
  /// studysets they are on and [on].
  static Future<DiscussionReading> of(
    Session session, {
    required UuidValue viewer,
    required List<DiscussionPost> questions,
    PublishedStudyset? on,
  }) async {
    final reading = DiscussionReading._(session, viewer);
    final ids = <UuidValue>{for (final question in questions) question.id!};
    // SELECT … FROM "discussion_post" WHERE "questionId" = ANY($1)
    for (final post
        in ids.isEmpty
            ? const <DiscussionPost>[]
            : await DiscussionPost.db.find(
                session,
                where: (t) => t.questionId.inSet(ids),
                orderBy: (t) => t.createdAt,
              )) {
      (reading._inQuestion[post.questionId!] ??= []).add(post);
    }
    if (on != null) {
      reading._published[on.id!] = on;
    }
    // SELECT … FROM "published_studyset" WHERE "id" = ANY($1)
    for (final published in await PublishedStudyset.db.find(
      session,
      where: (t) => t.id.inSet(<int>{
        for (final question in questions) question.publishedStudysetId,
      }),
    )) {
      reading._published[published.id!] = published;
    }
    // The latest release's title of each.
    // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = ANY($1)
    final versions = <int, int>{};
    for (final release in await StudysetRelease.db.find(
      session,
      where: (t) =>
          t.publishedStudysetId.inSet(reading._published.keys.toSet()),
    )) {
      if (release.version > (versions[release.publishedStudysetId] ?? 0)) {
        versions[release.publishedStudysetId] = release.version;
        reading._titles[release.publishedStudysetId] = release.title;
      }
    }
    final people = {
      viewer,
      for (final published in reading._published.values) published.authUserId,
      for (final question in questions) ?question.authUserId,
      for (final posts in reading._inQuestion.values)
        for (final post in posts) ?post.authUserId,
    };
    // Their public profiles, which the instance's register keeps (ADR 0016).
    reading._profiles.addAll(await profilesOf(session, people));
    // SELECT … FROM "feedback_block" WHERE "authorId" = ANY($1)
    for (final block in await FeedbackBlock.db.find(
      session,
      where: (t) => t.authorId.inSet(<UuidValue>{
        for (final published in reading._published.values) published.authUserId,
      }),
    )) {
      reading._blocked.add((block.authorId, block.blockedId));
    }
    // SELECT … FROM "discussion_seen"
    //   WHERE "authUserId" = $1 AND "questionId" = ANY($2)
    for (final seen
        in ids.isEmpty
            ? const <DiscussionSeen>[]
            : await DiscussionSeen.db.find(
                session,
                where: (t) =>
                    t.authUserId.equals(viewer) & t.questionId.inSet(ids),
              )) {
      reading._seen[seen.questionId] = seen.seenAt;
    }
    return reading;
  }

  final Session _session;

  /// Who reads.
  final UuidValue viewer;

  final _inQuestion = <UuidValue, List<DiscussionPost>>{};
  final _published = <int, PublishedStudyset>{};
  final _titles = <int, String>{};
  final _profiles = <UuidValue, Profile>{};
  final _blocked = <(UuidValue, UuidValue)>{};
  final _seen = <UuidValue, DateTime>{};

  /// The published studyset [post] is on.
  PublishedStudyset publishedOf(DiscussionPost post) =>
      _published[post.publishedStudysetId]!;

  /// Whether [viewer] sees [post], leaving aside what it is in.
  bool sees(DiscussionPost post) {
    final author = publishedOf(post).authUserId;
    final writer = post.authUserId;
    if (writer != null &&
        writer != viewer &&
        _blocked.contains((author, writer))) {
      return false;
    }
    return post.hiddenAt == null || writer == viewer || author == viewer;
  }

  /// What is in [question] that [viewer] sees: its answers, and the
  /// comments on it and on those answers.
  List<DiscussionPost> visibleIn(DiscussionPost question) {
    final posts = _inQuestion[question.id] ?? const <DiscussionPost>[];
    final answers = {
      for (final post in posts)
        if (post.kind == 'answer' && sees(post)) post.id!,
    };
    return [
      for (final post in posts)
        if (sees(post) &&
            (post.kind == 'answer' ||
                post.parentId == question.id ||
                answers.contains(post.parentId)))
          post,
    ];
  }

  /// Why [viewer], with [scopes], may not write on [published]; null when
  /// they may.
  DiscussionRefusal? refusalOn(
    PublishedStudyset published,
    Set<Scope> scopes,
  ) {
    if (!scopes.contains(identified)) {
      return DiscussionRefusal.noIdentity;
    }
    if (!_profiles.containsKey(viewer)) {
      return DiscussionRefusal.noProfile;
    }
    if (_blocked.contains((published.authUserId, viewer))) {
      return DiscussionRefusal.blocked;
    }
    return null;
  }

  /// [question] as a list shows it.
  Future<DiscussionSummary> summaryOf(DiscussionPost question) async {
    final published = publishedOf(question);
    final author = published.authUserId;
    final within = visibleIn(question);
    final answers = [
      for (final post in within)
        if (post.kind == 'answer' && post.deletedAt == null) post,
    ];
    final follows =
        author == viewer ||
        question.authUserId == viewer ||
        (_inQuestion[question.id] ?? const []).any(
          (post) => post.authUserId == viewer,
        );
    // What others did in it: what is new to the viewer.
    final theirs = [
      if (question.authUserId != viewer) question.createdAt,
      for (final post in within)
        if (post.authUserId != viewer) post.createdAt,
      if (question.authUserId != viewer) ?question.acceptedAt,
    ];
    final seen = _seen[question.id];
    return DiscussionSummary(
      questionId: question.id!,
      publicId: published.publicId,
      studysetTitle: _titles[published.id] ?? '',
      title: question.title ?? '',
      asker: await _personOf(question.authUserId),
      askerIsAuthor: question.authUserId == author,
      target: _targetOf(question),
      createdAt: question.createdAt,
      activeAt: question.activeAt,
      answers: answers.length,
      accepted: answers.any((answer) => answer.id == question.acceptedAnswerId),
      deleted: question.deletedAt != null,
      hidden: question.hiddenAt != null,
      mine: question.authUserId == viewer,
      unseen: follows && theirs.any((at) => seen == null || at.isAfter(seen)),
    );
  }

  /// [question] with what is in it, as [viewer], with [scopes], sees it.
  Future<DiscussionView> viewOf(
    DiscussionPost question,
    Set<Scope> scopes,
  ) async {
    final published = publishedOf(question);
    final within = visibleIn(question);
    final accepted = within
        .where(
          (post) =>
              post.id == question.acceptedAnswerId && post.deletedAt == null,
        )
        .firstOrNull;
    final answers = [
      ?accepted,
      for (final post in within)
        if (post.kind == 'answer' && post != accepted) post,
    ];
    return DiscussionView(
      question: await _postView(question),
      publicId: published.publicId,
      studysetTitle: _titles[published.id] ?? '',
      location:
          '${accountDomain(_session.serverpod)}/@'
          '${_profiles[published.authUserId]?.handle ?? ''}/${published.slug}',
      target: _targetOf(question),
      answers: [for (final answer in answers) await _postView(answer)],
      comments: [
        for (final post in within)
          if (post.kind == 'comment') await _postView(post),
      ],
      acceptedAnswerId: accepted?.id,
      asker: question.authUserId == viewer,
      author: published.authUserId == viewer,
      refusal: refusalOn(published, scopes),
    );
  }

  Future<DiscussionPostView> _postView(DiscussionPost post) async =>
      DiscussionPostView(
        id: post.id!,
        kind: post.kind,
        parentId: post.parentId,
        by: await _personOf(post.authUserId),
        fromAuthor: post.authUserId == publishedOf(post).authUserId,
        title: post.title,
        body: post.body,
        createdAt: post.createdAt,
        editedAt: post.editedAt,
        deleted: post.deletedAt != null,
        hidden: post.hiddenAt != null,
        mine: post.authUserId == viewer,
      );

  static DiscussionTarget _targetOf(DiscussionPost question) =>
      DiscussionTarget(
        kind: question.targetKind ?? 'studyset',
        item: question.targetItem ?? '',
        version: question.targetVersion ?? 0,
      );

  /// [person] as their public profile shows them; null for nobody, or a
  /// person without one.
  Future<FeedbackPerson?> _personOf(UuidValue? person) async {
    final profile = person == null ? null : _profiles[person];
    if (profile == null) {
      return null;
    }
    return FeedbackPerson(
      handle: profile.handle,
      displayName: profile.displayName,
      avatarUrl: profile.avatarUrl,
      agentOf: profile.agentOf,
    );
  }
}
