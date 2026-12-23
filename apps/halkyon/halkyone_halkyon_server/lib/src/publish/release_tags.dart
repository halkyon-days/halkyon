import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// The longest tag of a release, in characters.
const maxReleaseTagLength = 60;

/// The most tags one release carries.
const maxReleaseTags = 5;

/// [tags] trimmed, each once whatever its case (the first spelling kept),
/// in the order given. Throws [PublishRefusedException] for an empty tag,
/// one longer than [maxReleaseTagLength] or more than [maxReleaseTags].
List<String> releaseTagsOf(List<String> tags) {
  final named = <String, String>{};
  for (final tag in tags) {
    final name = tag.trim();
    if (name.isEmpty || name.length > maxReleaseTagLength) {
      throw PublishRefusedException(reason: PublishRefusal.tagInvalid);
    }
    named.putIfAbsent(name.toLowerCase(), () => name);
  }
  if (named.length > maxReleaseTags) {
    throw PublishRefusedException(reason: PublishRefusal.tagInvalid);
  }
  return [...named.values];
}

/// Gives release [version] of the published studyset [publishedId]
/// exactly [tags] (as [releaseTagsOf] gives them), each taken from
/// whichever release of it carried it: a tag names one release at a time.
Future<void> setReleaseTags(
  Session session, {
  required int publishedId,
  required int version,
  required List<String> tags,
  required Transaction transaction,
}) async {
  final keys = {for (final tag in tags) tag.toLowerCase()};
  // DELETE FROM "release_tag" WHERE "publishedStudysetId" = $1
  //   AND ("version" = $2 OR "nameKey" IN (…))
  await ReleaseTag.db.deleteWhere(
    session,
    where: (t) =>
        t.publishedStudysetId.equals(publishedId) &
        (t.version.equals(version) | t.nameKey.inSet(keys)),
    transaction: transaction,
  );
  // INSERT INTO "release_tag" (…) VALUES (…), …
  await ReleaseTag.db.insert(session, [
    for (final tag in tags)
      ReleaseTag(
        publishedStudysetId: publishedId,
        version: version,
        name: tag,
        nameKey: tag.toLowerCase(),
      ),
  ], transaction: transaction);
}

/// The tags of each release of the published studyset [publishedId], by
/// version, each release's in the order given; a release without tags is
/// left out.
Future<Map<int, List<String>>> releaseTagsByVersion(
  Session session,
  int publishedId,
) async {
  // SELECT … FROM "release_tag" WHERE "publishedStudysetId" = $1
  //   ORDER BY "id"
  final rows = await ReleaseTag.db.find(
    session,
    where: (t) => t.publishedStudysetId.equals(publishedId),
    orderBy: (t) => t.id,
  );
  final byVersion = <int, List<String>>{};
  for (final row in rows) {
    (byVersion[row.version] ??= []).add(row.name);
  }
  return byVersion;
}

/// [release] as the app shows it, with [tags].
ReleaseInfo releaseInfoOf(StudysetRelease release, List<String> tags) =>
    ReleaseInfo(
      version: release.version,
      notes: release.notes,
      license: release.license,
      studysetCount: release.studysetCount,
      cardCount: release.cardCount,
      noteCount: release.noteCount,
      pathCount: release.pathCount,
      pdfCount: release.pdfCount,
      releasedAt: release.releasedAt,
      description: release.description,
      tags: tags,
    );
