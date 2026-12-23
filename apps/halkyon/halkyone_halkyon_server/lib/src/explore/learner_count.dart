import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/studyset/deleted_studysets.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// The fewest learners Explore shows: fewer could tell people apart.
const fewestLearnersShown = 5;

/// The days of the last 30 a person must have studied a copy on to count.
const learningDays = 3;

/// [learners] as Explore shows them: rounded down to 5, 10, 20, 50, 100,
/// 200, 500, …; null for fewer than [fewestLearnersShown].
int? learnersShown(int learners) {
  if (learners < fewestLearnersShown) {
    return null;
  }
  var shown = fewestLearnersShown;
  for (var step = 10; step <= learners; step *= 10) {
    for (final next in [step, step * 2, step * 5]) {
      if (next <= learners) {
        shown = next;
      }
    }
  }
  return shown;
}

/// Counts, for every published studyset, the people who learn it on this
/// instance (ADR 0005, rule 4; decided 2026-10-09): those with an identity
/// who chose to be counted ([CountedLearner]) and studied a copy of it on
/// [learningDays] or more days of the 30 before [now]. Which studysets are
/// copies of what, their devices report ([LearningCopy], ADR 0019, D3): a
/// private copy's origin is encrypted. Only a reported studyset that is the
/// person's own and not in Recently deleted counts. Learning activity is
/// shown, never ranked, and only a number the instance computes itself
/// counts: another instance could claim any. Nothing about a person leaves
/// the instance.
Future<void> countLearnersOf(Session session, {required DateTime now}) async {
  // SELECT … FROM "published_studyset"
  final published = await PublishedStudyset.db.find(session);
  if (published.isEmpty) {
    return;
  }
  final publications = {
    for (final studyset in published) studyset.publicId.uuid,
  };

  // The people who chose to be counted, of them those with an identity.
  // SELECT "authUserId" FROM "counted_learner"
  final counted = {
    for (final learner in await CountedLearner.db.find(session))
      learner.authUserId,
  };
  // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = ANY($1)
  final people = counted.isEmpty
      ? const <UuidValue>{}
      : {
          for (final person in await AuthUser.db.find(
            session,
            where: (t) => t.id.inSet(counted),
          ))
            if (person.scopeNames.contains(identified.name)) person.id!,
        };
  if (people.isEmpty) {
    await _store(session, published, const {});
    return;
  }
  // Their spaces: a space is its person's.
  // SELECT … FROM "offline_sync_spaces" WHERE "uuidSpaceId" = ANY($1)
  final spaceOfPerson = {
    for (final space in await OfflineSyncSpace.db.find(
      session,
      where: (t) => t.uuidSpaceId.inSet(people),
    ))
      space.uuidSpaceId: space.id!,
  };
  // Their studysets not waiting in Recently deleted, by space; read for
  // their tree alone, never their content.
  // SELECT … FROM "studyset" WHERE "spaceId" = ANY($1)
  final alive = {
    for (final studyset in notDeleted(
      await Studyset.db.find(
        session,
        where: (t) => t.spaceId.inSet(spaceOfPerson.values.toSet()),
      ),
    ))
      studyset.id!: studyset.spaceId!,
  };

  // The copies their devices reported, of a published studyset, each a
  // studyset of the reporter's own.
  // SELECT … FROM "learning_copy" WHERE "authUserId" = ANY($1)
  final publicationOf = <UuidValue, String>{};
  final spaceOf = <UuidValue, int>{};
  for (final copy in await LearningCopy.db.find(
    session,
    where: (t) => t.authUserId.inSet(people),
  )) {
    final space = spaceOfPerson[copy.authUserId];
    if (space != null &&
        alive[copy.studysetId] == space &&
        publications.contains(copy.publicationId)) {
      publicationOf[copy.studysetId] = copy.publicationId;
      spaceOf[copy.studysetId] = space;
    }
  }

  // The days each studied a card of them, fresh starts left out.
  final days = <(String, int), Set<String>>{};
  if (publicationOf.isNotEmpty) {
    final since = now
        .toUtc()
        .subtract(const Duration(days: 30))
        .toIso8601String()
        .replaceFirst('Z', '');
    final rows = await session.db.unsafeQuery(
      'SELECT c."studysetId", to_char(r."reviewedAt", \'YYYY-MM-DD\') '
      'FROM "review_log" r JOIN "card" c ON c."id" = r."cardId" '
      'WHERE r."reviewedAt" >= @since::timestamp AND r."mode" <> \'reset\' '
      'AND c."studysetId" = ANY(@studysets::uuid[]) GROUP BY 1, 2',
      parameters: QueryParameters.named({
        'since': since,
        'studysets': [for (final id in publicationOf.keys) id.uuid],
      }),
    );
    for (final row in rows) {
      final studyset = UuidValue.withValidation('${row[0]}');
      (days[(publicationOf[studyset]!, spaceOf[studyset]!)] ??= {}).add(
        '${row[1]}',
      );
    }
  }
  final learners = <String, int>{};
  for (final MapEntry(key: (publication, _), value: studied) in days.entries) {
    if (studied.length >= learningDays) {
      learners.update(publication, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  await _store(session, published, learners);
}

/// Stores each of [published]'s count of [learners] (by public id), none
/// for those without.
Future<void> _store(
  Session session,
  List<PublishedStudyset> published,
  Map<String, int> learners,
) async {
  final changed = [
    for (final studyset in published)
      if ((learners[studyset.publicId.uuid] ?? 0) != studyset.learners)
        studyset.copyWith(learners: learners[studyset.publicId.uuid] ?? 0),
  ];
  // UPDATE "published_studyset" SET "learners" = … WHERE "id" = …
  await PublishedStudyset.db.update(
    session,
    changed,
    columns: (t) => [t.learners],
  );
}
