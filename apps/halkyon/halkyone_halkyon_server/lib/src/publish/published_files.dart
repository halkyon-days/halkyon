import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/serverpod.dart';

/// The SHA-256 of each file in a release with [paths] (`files/<sha256>`).
Set<String> releasedHashes(Iterable<String> paths) => {
  for (final path in paths)
    if (path.startsWith('files/')) path.substring('files/'.length),
};

/// Makes the index of published files (Halkyon's ADR 0048, D8) hold
/// [hashes] as release [version] of [published]'s, in place of what it held
/// of it.
Future<void> indexRelease(
  Session session, {
  required PublishedStudyset published,
  required int version,
  required Set<String> hashes,
  Transaction? transaction,
}) async {
  await unindexRelease(session, published, transaction: transaction);
  if (hashes.isEmpty) {
    return;
  }
  // INSERT INTO "published_file" (…) VALUES (…), …
  await PublishedFile.db.insert(session, [
    for (final hash in hashes)
      PublishedFile(
        publishedStudysetId: published.id!,
        version: version,
        sha256: hash,
        prefix: hash.substring(0, 5),
      ),
  ], transaction: transaction);
}

/// Takes [published]'s files out of the index, as it is withdrawn.
Future<void> unindexRelease(
  Session session,
  PublishedStudyset published, {
  Transaction? transaction,
}) async {
  // DELETE FROM "published_file" WHERE "publishedStudysetId" = $1
  await PublishedFile.db.deleteWhere(
    session,
    where: (t) => t.publishedStudysetId.equals(published.id),
    transaction: transaction,
  );
}

/// Indexes the latest release of every listed studyset the index holds
/// nothing of, from its repository (D8: releases from before the index;
/// a migration's SQL can't read git). One with no files is read again at
/// each start, which costs a `git ls-tree`.
Future<void> indexPublishedFiles(Session session) async {
  // SELECT DISTINCT "publishedStudysetId" FROM "published_file"
  final indexed = {
    for (final row in await session.db.unsafeQuery(
      'SELECT DISTINCT "publishedStudysetId" FROM "published_file"',
    ))
      row.first! as int,
  };
  // SELECT … FROM "published_studyset" WHERE "withdrawnAt" IS NULL
  final listed = await PublishedStudyset.db.find(
    session,
    where: (t) => t.withdrawnAt.equals(null),
  );
  for (final published in listed) {
    if (indexed.contains(published.id)) {
      continue;
    }
    // SELECT max("version") FROM "studyset_release"
    //   WHERE "publishedStudysetId" = $1
    final latest = await StudysetRelease.db.findFirstRow(
      session,
      where: (t) => t.publishedStudysetId.equals(published.id),
      orderBy: (t) => t.version.desc(),
    );
    if (latest == null) {
      continue;
    }
    await indexRelease(
      session,
      published: published,
      version: latest.version,
      hashes: releasedHashes(
        await repositoryOf(published.publicId).paths(latest.version),
      ),
    );
  }
}
