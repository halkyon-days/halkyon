import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// Deleting what people wrote in discussions (ADR 0013): a post nobody else
// replied under goes for good; one with others' replies under it stays for
// them, its title, text and writer gone.

/// Records that [person] read the discussion [questionId] [at]: when they
/// ask it, write in it or say they read it.
Future<void> markRead(
  Session session,
  UuidValue person,
  UuidValue questionId,
  DateTime at,
  Transaction transaction,
) async {
  // SELECT … FROM "discussion_seen"
  //   WHERE "authUserId" = $1 AND "questionId" = $2
  final row = await DiscussionSeen.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(person) & t.questionId.equals(questionId),
    transaction: transaction,
  );
  if (row == null) {
    // INSERT INTO "discussion_seen" …
    await DiscussionSeen.db.insertRow(
      session,
      DiscussionSeen(authUserId: person, questionId: questionId, seenAt: at),
      transaction: transaction,
    );
  } else {
    // UPDATE "discussion_seen" SET "seenAt" = $2 WHERE "id" = $1
    await DiscussionSeen.db.updateRow(
      session,
      row.copyWith(seenAt: at),
      columns: (t) => [t.seenAt],
      transaction: transaction,
    );
  }
}

/// Deletes [post], as its writer asked or with their account: for good when
/// nobody else replied under it (with the writer's own replies), else its
/// title, text and writer go and it stays for the replies. An answer deleted
/// is accepted no more.
Future<void> deleteDiscussionPost(
  Session session,
  DiscussionPost post, {
  required Transaction transaction,
}) async {
  final writer = post.authUserId;
  // SELECT count(*) FROM "discussion_post" WHERE ("questionId" = $1, for a
  //   question; "parentId" = $1, for an answer)
  //   AND ("authUserId" <> $2 OR "authUserId" IS NULL)
  final othersReplies = post.kind == 'comment'
      ? 0
      : await DiscussionPost.db.count(
          session,
          where: (t) =>
              (post.kind == 'question'
                  ? t.questionId.equals(post.id)
                  : t.parentId.equals(post.id)) &
              (t.authUserId.notEquals(writer) | t.authUserId.equals(null)),
          transaction: transaction,
        );
  if (othersReplies > 0) {
    // UPDATE "discussion_post" SET "authUserId" = NULL, "title" = '' (a
    //   question's), "body" = '', "editedAt" = NULL, "deletedAt" = $2
    //   WHERE "id" = $1
    await DiscussionPost.db.updateWhere(
      session,
      columnValues: (t) => [
        t.authUserId(null),
        if (post.kind == 'question') t.title(''),
        t.body(''),
        t.editedAt(null),
        t.deletedAt(clock.now().toUtc()),
      ],
      where: (t) => t.id.equals(post.id),
      transaction: transaction,
    );
  } else {
    // DELETE FROM "discussion_post" WHERE "id" = $1, and what is under it.
    await DiscussionPost.db.deleteRow(session, post, transaction: transaction);
  }
  if (post.kind == 'answer') {
    // UPDATE "discussion_post" SET "acceptedAnswerId" = NULL,
    //   "acceptedAt" = NULL WHERE "acceptedAnswerId" = $1
    await DiscussionPost.db.updateWhere(
      session,
      columnValues: (t) => [t.acceptedAnswerId(null), t.acceptedAt(null)],
      where: (t) => t.acceptedAnswerId.equals(post.id),
      transaction: transaction,
    );
  }
}

/// Deletes what [person] wrote in discussions, with their account: their
/// comments, answers and questions in that order, each for good or, with
/// others' replies under it, kept without them; and what they read.
Future<void> deleteDiscussionsOf(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async {
  for (final kind in const ['comment', 'answer', 'question']) {
    // SELECT … FROM "discussion_post" WHERE "authUserId" = $1 AND "kind" = $2
    for (final post in await DiscussionPost.db.find(
      session,
      where: (t) => t.authUserId.equals(person) & t.kind.equals(kind),
      transaction: transaction,
    )) {
      // Gone with a post deleted before it.
      if (await DiscussionPost.db.findById(
            session,
            post.id!,
            transaction: transaction,
          ) ==
          null) {
        continue;
      }
      await deleteDiscussionPost(session, post, transaction: transaction);
    }
  }
  // DELETE FROM "discussion_seen" WHERE "authUserId" = $1
  await DiscussionSeen.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
}
