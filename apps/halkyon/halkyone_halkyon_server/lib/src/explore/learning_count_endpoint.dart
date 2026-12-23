import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The most reports a person's devices may send an hour: each device
/// reports after its syncs, when what it reports changed.
const copyReportsPerHour = 60;

final _copyReports = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'learning_count',
    source: 'copy_reports_per_person',
    maxAttempts: copyReportsPerHour,
    timeframe: const Duration(hours: 1),
  ),
);

/// Whether the caller is counted as learning what their copies come from
/// ("Learn this here", ADR 0005, rule 8), and which publications those are
/// (ADR 0019, D3): their settings and private copies are encrypted, so their
/// device says so here, and only while they chose to be counted. Only
/// people with an identity are counted.
class LearningCountEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// The most publications a report may name.
  static const maxPublications = 1000;

  /// The most studysets a report may name in all.
  static const maxStudysets = 10000;

  /// Whether the caller chose to be counted.
  Future<bool> counted(Session session) async =>
      // SELECT count(*) FROM "counted_learner" WHERE "authUserId" = $1
      await CountedLearner.db.count(
        session,
        where: (t) => t.authUserId.equals(session.authenticated!.authUserId),
      ) >
      0;

  /// Counts the caller from now on, or no longer ([counted] false), which
  /// also forgets the copies their device reported.
  Future<void> setCounted(Session session, bool counted) async {
    final person = session.authenticated!.authUserId;
    await session.db.transaction((transaction) async {
      if (counted) {
        // SELECT … FROM "counted_learner" WHERE "authUserId" = $1
        final existing = await CountedLearner.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(person),
          transaction: transaction,
        );
        if (existing == null) {
          // INSERT INTO "counted_learner" ("authUserId", "since") …
          await CountedLearner.db.insertRow(
            session,
            CountedLearner(authUserId: person, since: clock.now().toUtc()),
            transaction: transaction,
          );
        }
        return;
      }
      // DELETE FROM "counted_learner" WHERE "authUserId" = $1
      await CountedLearner.db.deleteWhere(
        session,
        where: (t) => t.authUserId.equals(person),
        transaction: transaction,
      );
      // DELETE FROM "learning_copy" WHERE "authUserId" = $1
      await LearningCopy.db.deleteWhere(
        session,
        where: (t) => t.authUserId.equals(person),
        transaction: transaction,
      );
    });
  }

  /// Replaces the copies the caller's device reported before with
  /// [copies]; whether they were kept, which they are only while the
  /// caller chose to be counted, and for at most [copyReportsPerHour]
  /// reports an hour. Which of them are really the caller's, and still
  /// there, the count works out from their own rows.
  Future<bool> reportCopies(Session session, List<CopyReport> copies) async {
    if (copies.length > maxPublications ||
        copies.fold(0, (sum, copy) => sum + copy.studysetIds.length) >
            maxStudysets) {
      throw ArgumentError.value(copies.length, 'copies', 'too many');
    }
    final person = session.authenticated!.authUserId;
    if (!await _copyReports.tryRecordAttempt(session, key: person.uuid)) {
      return false;
    }
    return await session.db.transaction((transaction) async {
      // SELECT count(*) FROM "counted_learner" WHERE "authUserId" = $1
      if (await CountedLearner.db.count(
            session,
            where: (t) => t.authUserId.equals(person),
            transaction: transaction,
          ) ==
          0) {
        return false;
      }
      // DELETE FROM "learning_copy" WHERE "authUserId" = $1
      await LearningCopy.db.deleteWhere(
        session,
        where: (t) => t.authUserId.equals(person),
        transaction: transaction,
      );
      // INSERT INTO "learning_copy" ("authUserId", "publicationId",
      //   "studysetId") VALUES …
      await LearningCopy.db.insert(session, [
        for (final copy in copies)
          for (final studyset in copy.studysetIds.toSet())
            LearningCopy(
              authUserId: person,
              publicationId: copy.publicationId,
              studysetId: studyset,
            ),
      ], transaction: transaction);
      return true;
    });
  }
}
