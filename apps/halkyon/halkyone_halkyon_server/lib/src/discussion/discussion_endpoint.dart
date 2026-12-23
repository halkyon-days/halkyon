import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_delete.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_read.dart';
import 'package:halkyone_halkyon_server/src/discussion/discussion_rules.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// A published studyset's discussions (ADR 0013), for everyone signed in to
/// read: questions about it, a topic in it or one of its items, with their
/// answers and comments; but for what its author hid, and what people the
/// author blocked wrote.
class DiscussionsEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The questions on the published studyset [publicId], those last active
  /// first, [discussionPage] to a [page] (the first without): within [topic] (a studyset of
  /// the release, by its id: questions about it and what is inside it),
  /// about [item] alone, or with [query] in their titles. A page may hold
  /// fewer than it could, when the caller may not see some. Throws
  /// [NotFoundException] for a studyset never published.
  Future<List<DiscussionSummary>> list(
    Session session,
    UuidValue publicId, {
    String? topic,
    DiscussionTarget? item,
    String? query,
    int? page,
  }) async {
    final viewer = session.authenticated!.authUserId;
    final published = await publishedStudyset(session, publicId);
    String escaped(String text) =>
        text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');
    // SELECT … FROM "discussion_post" WHERE "publishedStudysetId" = $1
    //   AND "kind" = 'question' [AND "topics" LIKE '%|<topic>|%']
    //   [AND "targetKind" = $2 AND "targetItem" = $3]
    //   [AND "title" ILIKE '%<query>%']
    //   ORDER BY "activeAt" DESC LIMIT 30 OFFSET $4
    final questions = await DiscussionPost.db.find(
      session,
      where: (t) {
        var where =
            t.publishedStudysetId.equals(published.id) &
            t.kind.equals('question');
        if (topic != null && topic.isNotEmpty) {
          where &= t.topics.like('%|${escaped(topic)}|%');
        }
        if (item != null) {
          where &=
              t.targetKind.equals(item.kind) & t.targetItem.equals(item.item);
        }
        if (query != null && query.trim().isNotEmpty) {
          where &= t.title.ilike('%${escaped(query.trim())}%');
        }
        return where;
      },
      orderByList: (t) => [t.activeAt.desc()],
      limit: discussionPage,
      offset: (page ?? 0).clamp(0, 1000) * discussionPage,
    );
    final reading = await DiscussionReading.of(
      session,
      viewer: viewer,
      questions: questions,
    );
    return [
      for (final question in questions)
        if (reading.sees(question)) await reading.summaryOf(question),
    ];
  }

  /// The question [questionId] with its answers and comments, as the caller
  /// may see them. Throws [NotFoundException] for one they may not see.
  Future<DiscussionView> read(Session session, UuidValue questionId) async {
    final viewer = session.authenticated!.authUserId;
    // SELECT … FROM "discussion_post" WHERE "id" = $1
    final question = await DiscussionPost.db.findById(session, questionId);
    if (question == null || question.kind != 'question') {
      throw NotFoundException(what: 'question');
    }
    final reading = await DiscussionReading.of(
      session,
      viewer: viewer,
      questions: [question],
    );
    if (!reading.sees(question)) {
      throw NotFoundException(what: 'question');
    }
    return await reading.viewOf(question, session.authenticated!.scopes);
  }

  /// Why the caller may not ask about the published studyset [publicId];
  /// null when they may. Throws [NotFoundException] for one never
  /// published.
  Future<DiscussionRefusal?> askRefusal(
    Session session,
    UuidValue publicId,
  ) async {
    final published = await publishedStudyset(session, publicId);
    if (published.withdrawnAt != null) {
      return DiscussionRefusal.withdrawn;
    }
    final reading = await DiscussionReading.of(
      session,
      viewer: session.authenticated!.authUserId,
      questions: const [],
      on: published,
    );
    return reading.refusalOn(published, session.authenticated!.scopes);
  }
}

/// Writing in published studysets' discussions (ADR 0013), and the inbox
/// of those a person follows. For people with an identity and a public
/// profile, whom the studyset's author hasn't blocked: posts name their
/// writer.
class DiscussionEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Asks [title], with [body] (rich text), about [target] of the published
  /// studyset [publicId] (the studyset as a whole when it names no item);
  /// returns the question's id. Throws
  /// [DiscussionRefusedException] when the caller may not, the text won't
  /// do, the release lacks the target or the studyset was withdrawn, and
  /// [NotFoundException] for a studyset never published.
  Future<UuidValue> ask(
    Session session,
    UuidValue publicId,
    DiscussionTarget target,
    String title,
    String body,
  ) async {
    final writer = session.authenticated!.authUserId;
    final published = await publishedStudyset(session, publicId);
    if (published.withdrawnAt != null) {
      throw DiscussionRefusedException(reason: DiscussionRefusal.withdrawn);
    }
    await _mayWrite(session, writer, published);
    final checkedTitleText = checkedTitle(title);
    final checkedBody = checkedRichText(body);
    // A question about the published studyset as a whole may name no item.
    final about = target.kind == 'studyset' && target.item.isEmpty
        ? target.copyWith(item: published.studysetId.uuid)
        : target;
    final topics = await topicsOf(published, about);
    final now = clock.now().toUtc();
    return await session.db.transaction((transaction) async {
      final question = await DiscussionPost.db.insertRow(
        session,
        DiscussionPost(
          publishedStudysetId: published.id!,
          kind: 'question',
          authUserId: writer,
          targetKind: about.kind,
          targetItem: about.item,
          targetVersion: about.version,
          topics: topics,
          title: checkedTitleText,
          body: checkedBody,
          createdAt: now,
          activeAt: now,
        ),
        transaction: transaction,
      );
      await markRead(session, writer, question.id!, now, transaction);
      return question.id!;
    });
  }

  /// Answers the question [questionId] with [body] (rich text); returns the
  /// answer's id. Throws [NotFoundException] for a question the caller
  /// can't see, or one deleted, and [DiscussionRefusedException] when they
  /// may not write or the text won't do.
  Future<UuidValue> answer(
    Session session,
    UuidValue questionId,
    String body,
  ) async {
    final writer = session.authenticated!.authUserId;
    final question = await _visible(session, writer, questionId);
    if (question.kind != 'question' || question.deletedAt != null) {
      throw NotFoundException(what: 'question');
    }
    await _mayWrite(session, writer, await _publishedOf(session, question));
    final checkedBody = checkedRichText(body);
    return await _reply(
      session,
      question,
      DiscussionPost(
        publishedStudysetId: question.publishedStudysetId,
        kind: 'answer',
        questionId: question.id,
        authUserId: writer,
        body: checkedBody,
        createdAt: clock.now().toUtc(),
        activeAt: clock.now().toUtc(),
      ),
    );
  }

  /// Comments [text] (plain text) on [onId], a question or an answer;
  /// returns the comment's id. Throws [NotFoundException] for something the
  /// caller can't see, a comment, or something deleted, and
  /// [DiscussionRefusedException] when they may not write or the text won't
  /// do.
  Future<UuidValue> comment(
    Session session,
    UuidValue onId,
    String text,
  ) async {
    final writer = session.authenticated!.authUserId;
    final on = await _visible(session, writer, onId);
    if (on.kind == 'comment' || on.deletedAt != null) {
      throw NotFoundException(what: 'post');
    }
    final question = on.kind == 'question'
        ? on
        : await _visible(session, writer, on.questionId!);
    if (question.deletedAt != null) {
      throw NotFoundException(what: 'post');
    }
    await _mayWrite(session, writer, await _publishedOf(session, question));
    final checkedText = checkedComment(text);
    return await _reply(
      session,
      question,
      DiscussionPost(
        publishedStudysetId: question.publishedStudysetId,
        kind: 'comment',
        questionId: question.id,
        parentId: on.id,
        authUserId: writer,
        body: checkedText,
        createdAt: clock.now().toUtc(),
        activeAt: clock.now().toUtc(),
      ),
    );
  }

  /// Changes what the caller's post [postId] says to [body] (rich text, a
  /// comment's plain text), a question's title to [title] where given.
  /// Throws [NotFoundException] for a post that isn't theirs, or one
  /// deleted, and [DiscussionRefusedException] when the text won't do.
  Future<void> edit(
    Session session,
    UuidValue postId,
    String body, {
    String? title,
  }) async {
    final post = await _own(session, postId);
    final now = clock.now().toUtc();
    final edited = post.copyWith(
      title: post.kind == 'question' && title != null
          ? checkedTitle(title)
          : post.title,
      body: post.kind == 'comment'
          ? checkedComment(body)
          : checkedRichText(body),
      editedAt: now,
    );
    await session.db.transaction((transaction) async {
      // UPDATE "discussion_post" SET "title", "body", "editedAt" WHERE "id"
      await DiscussionPost.db.updateRow(
        session,
        edited,
        columns: (t) => [t.title, t.body, t.editedAt],
        transaction: transaction,
      );
      await _active(session, post.questionId ?? post.id!, now, transaction);
      await markRead(
        session,
        post.authUserId!,
        post.questionId ?? post.id!,
        now,
        transaction,
      );
    });
  }

  /// Deletes the caller's post [postId]: for good when nobody else replied
  /// under it, else its title, text and writer go and it stays for the
  /// replies. Throws [NotFoundException] for a post that isn't theirs.
  Future<void> delete(Session session, UuidValue postId) async {
    final post = await _own(session, postId);
    await session.db.transaction(
      (transaction) =>
          deleteDiscussionPost(session, post, transaction: transaction),
    );
  }

  /// Accepts [answerId] as the answer to the caller's question
  /// [questionId], in place of any before; null accepts none. Throws
  /// [NotFoundException] for a question that isn't theirs, or an answer
  /// that isn't one of its own.
  Future<void> accept(
    Session session,
    UuidValue questionId,
    UuidValue? answerId,
  ) async {
    final question = await _own(session, questionId);
    if (question.kind != 'question') {
      throw NotFoundException(what: 'question');
    }
    if (answerId != null) {
      // SELECT … FROM "discussion_post" WHERE "id" = $1
      final answer = await DiscussionPost.db.findById(session, answerId);
      if (answer == null ||
          answer.kind != 'answer' ||
          answer.questionId != question.id ||
          answer.deletedAt != null) {
        throw NotFoundException(what: 'answer');
      }
    }
    final now = clock.now().toUtc();
    await session.db.transaction((transaction) async {
      // UPDATE "discussion_post" SET "acceptedAnswerId", "acceptedAt",
      //   "activeAt" WHERE "id" = $1
      await DiscussionPost.db.updateRow(
        session,
        question.copyWith(
          acceptedAnswerId: answerId,
          acceptedAt: answerId == null ? null : now,
          activeAt: now,
        ),
        columns: (t) => [t.acceptedAnswerId, t.acceptedAt, t.activeAt],
        transaction: transaction,
      );
      await markRead(
        session,
        question.authUserId!,
        question.id!,
        now,
        transaction,
      );
    });
  }

  /// Hides the post [postId] on one of the caller's published studysets
  /// ([hidden]), or shows it again: hidden, only its writer and the author
  /// see it. Throws [NotFoundException] for a post on anyone else's.
  Future<void> hide(Session session, UuidValue postId, bool hidden) async {
    final author = session.authenticated!.authUserId;
    // SELECT … FROM "discussion_post" WHERE "id" = $1
    final post = await DiscussionPost.db.findById(session, postId);
    if (post == null ||
        (await _publishedOf(session, post)).authUserId != author) {
      throw NotFoundException(what: 'post');
    }
    // UPDATE "discussion_post" SET "hiddenAt" WHERE "id" = $1
    await DiscussionPost.db.updateRow(
      session,
      post.copyWith(hiddenAt: hidden ? clock.now().toUtc() : null),
      columns: (t) => [t.hiddenAt],
    );
  }

  /// The discussions the caller follows, those last active first: those on
  /// their published studysets, and those they asked, answered or commented
  /// in; each saying whether others wrote in it since they last read it.
  Future<List<DiscussionSummary>> inbox(Session session) async {
    final viewer = session.authenticated!.authUserId;
    // SELECT "id" FROM "published_studyset" WHERE "authUserId" = $1
    final mine = <int>{
      for (final published in await PublishedStudyset.db.find(
        session,
        where: (t) => t.authUserId.equals(viewer),
      ))
        published.id!,
    };
    // SELECT "questionId" FROM "discussion_post" WHERE "authUserId" = $1
    final wroteIn = <UuidValue>{
      for (final post in await DiscussionPost.db.find(
        session,
        where: (t) =>
            t.authUserId.equals(viewer) & t.questionId.notEquals(null),
      ))
        post.questionId!,
    };
    // SELECT … FROM "discussion_post" WHERE "kind" = 'question' AND
    //   ("publishedStudysetId" = ANY($1) OR "authUserId" = $2
    //   OR "id" = ANY($3)) ORDER BY "activeAt" DESC LIMIT 100
    final questions = await DiscussionPost.db.find(
      session,
      where: (t) =>
          t.kind.equals('question') &
          (t.publishedStudysetId.inSet(mine) |
              t.authUserId.equals(viewer) |
              t.id.inSet(wroteIn)),
      orderByList: (t) => [t.activeAt.desc()],
      limit: 100,
    );
    final reading = await DiscussionReading.of(
      session,
      viewer: viewer,
      questions: questions,
    );
    return [
      for (final question in questions)
        if (reading.sees(question)) await reading.summaryOf(question),
    ];
  }

  /// How many discussions of the caller's inbox have something new.
  Future<int> unseen(Session session) async =>
      (await inbox(session)).where((summary) => summary.unseen).length;

  /// Records that the caller has read the discussion [questionId] as it is
  /// now. Throws [NotFoundException] for a question there isn't.
  Future<void> markSeen(Session session, UuidValue questionId) async {
    final viewer = session.authenticated!.authUserId;
    await session.db.transaction((transaction) async {
      // SELECT … FROM "discussion_post" WHERE "id" = $1
      final question = await DiscussionPost.db.findById(
        session,
        questionId,
        transaction: transaction,
      );
      if (question == null || question.kind != 'question') {
        throw NotFoundException(what: 'question');
      }
      await markRead(
        session,
        viewer,
        questionId,
        clock.now().toUtc(),
        transaction,
      );
    });
  }

  /// Inserts [reply] in [question], which is then active.
  Future<UuidValue> _reply(
    Session session,
    DiscussionPost question,
    DiscussionPost reply,
  ) => session.db.transaction((transaction) async {
    final inserted = await DiscussionPost.db.insertRow(
      session,
      reply,
      transaction: transaction,
    );
    await _active(session, question.id!, reply.createdAt, transaction);
    await markRead(
      session,
      reply.authUserId!,
      question.id!,
      reply.createdAt,
      transaction,
    );
    return inserted.id!;
  });

  /// Refuses [writer] on [published] when they may not write there, or
  /// have written as much as an hour allows.
  Future<void> _mayWrite(
    Session session,
    UuidValue writer,
    PublishedStudyset published,
  ) async {
    final reading = await DiscussionReading.of(
      session,
      viewer: writer,
      questions: const [],
      on: published,
    );
    if (reading.refusalOn(published, session.authenticated!.scopes)
        case final refusal?) {
      throw DiscussionRefusedException(reason: refusal);
    }
    // SELECT count(*) FROM "discussion_post"
    //   WHERE "authUserId" = $1 AND "createdAt" > $2
    final lastHour = await DiscussionPost.db.count(
      session,
      where: (t) =>
          t.authUserId.equals(writer) &
          (t.createdAt >
              clock.now().toUtc().subtract(const Duration(hours: 1))),
    );
    if (lastHour >= maxPostsAnHour) {
      throw DiscussionRefusedException(reason: DiscussionRefusal.tooMany);
    }
  }
}

/// The published studyset [publicId]; throws [NotFoundException] for one
/// never published.
Future<PublishedStudyset> publishedStudyset(
  Session session,
  UuidValue publicId,
) async {
  // SELECT … FROM "published_studyset" WHERE "publicId" = $1
  final published = await PublishedStudyset.db.findFirstRow(
    session,
    where: (t) => t.publicId.equals(publicId),
  );
  if (published == null) {
    throw NotFoundException(what: 'studyset');
  }
  return published;
}

Future<PublishedStudyset> _publishedOf(
  Session session,
  DiscussionPost post,
) async =>
    // SELECT … FROM "published_studyset" WHERE "id" = $1
    (await PublishedStudyset.db.findById(session, post.publishedStudysetId))!;

/// The post [postId], when [viewer] sees it and what it is in; throws
/// [NotFoundException] otherwise.
Future<DiscussionPost> _visible(
  Session session,
  UuidValue viewer,
  UuidValue postId,
) async {
  // SELECT … FROM "discussion_post" WHERE "id" = $1
  final post = await DiscussionPost.db.findById(session, postId);
  final question = post == null || post.questionId == null
      ? post
      : await DiscussionPost.db.findById(session, post.questionId!);
  if (post == null || question == null) {
    throw NotFoundException(what: 'post');
  }
  final reading = await DiscussionReading.of(
    session,
    viewer: viewer,
    questions: [question],
  );
  if (!reading.sees(question) ||
      (post != question &&
          !reading.visibleIn(question).any((each) => each.id == post.id))) {
    throw NotFoundException(what: 'post');
  }
  return post;
}

/// The caller's own post [postId], not deleted; throws [NotFoundException]
/// for any other.
Future<DiscussionPost> _own(Session session, UuidValue postId) async {
  final writer = session.authenticated!.authUserId;
  // SELECT … FROM "discussion_post" WHERE "id" = $1 AND "authUserId" = $2
  final post = await DiscussionPost.db.findFirstRow(
    session,
    where: (t) => t.id.equals(postId) & t.authUserId.equals(writer),
  );
  if (post == null || post.deletedAt != null) {
    throw NotFoundException(what: 'post');
  }
  return post;
}

/// Marks the question [questionId] active [at].
Future<void> _active(
  Session session,
  UuidValue questionId,
  DateTime at,
  Transaction transaction,
) async {
  // UPDATE "discussion_post" SET "activeAt" = $2 WHERE "id" = $1
  await DiscussionPost.db.updateWhere(
    session,
    columnValues: (t) => [t.activeAt(at)],
    where: (t) => t.id.equals(questionId),
    transaction: transaction,
  );
}
