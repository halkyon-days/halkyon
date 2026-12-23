import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/explore/learner_count.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:halkyone_halkyon_server/src/publish/release_tags.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// How many studysets a page of Explore lists.
const explorePageSize = 30;

/// The most JSON files a part of a release holds
/// ([ExploreEndpoint.releasePart]): some 750 KB of a language's words, well
/// within a request's 20 seconds on a slow phone.
const releasePartMost = 500;

/// The most published studysets [ExploreEndpoint.entries] answers at once.
const maxEntriesAsked = 200;

/// A language as a studyset names it (BCP 47, `ja`, `en-GB`).
final _language = RegExp(r'^[A-Za-z]{2,8}(-[A-Za-z0-9]{1,8})*$');

/// A prefix Explore's lookup of files takes: five lowercase hexadecimal
/// characters, nothing a pattern could widen (ADR 0048, D9).
final _hashPrefix = RegExp(r'^[0-9a-f]{5}$');

/// A file's SHA-256 as a release names it.
final _sha256 = RegExp(r'^[0-9a-f]{64}$');

/// Explore (ADR 0005, rule 4): the studysets published on this instance,
/// found by fit (search, languages, kinds of content, what the licence
/// allows), never by popularity,
/// the newest release first; and their releases, to learn from as a copy.
/// For everyone signed in: published content is public, and what a person
/// takes from it stays theirs alone. A studyset its author withdrew is
/// neither listed nor given out.
class ExploreEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// A page of published studysets answering [query], the newest release
  /// first.
  Future<List<ExploreEntry>> list(Session session, ExploreQuery query) async {
    final conditions = <String>[];
    final parameters = <String, Object?>{
      'limit': explorePageSize,
      'offset': query.offset < 0 ? 0 : query.offset,
    };
    final text = query.text.trim();
    if (text.isNotEmpty) {
      conditions.add(
        '(latest."title" ILIKE @pattern OR latest."secondaryTitle" ILIKE '
        '@pattern OR latest."handle" ILIKE @pattern OR '
        'latest."displayName" ILIKE @pattern)',
      );
      // LIKE's wildcards in what was typed are only themselves.
      parameters['pattern'] =
          '%${text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%';
    }
    for (final (name, language) in [
      ('front', query.frontLanguage),
      ('back', query.backLanguage),
    ]) {
      if (language == null || language.trim().isEmpty) {
        continue;
      }
      if (!_language.hasMatch(language.trim())) {
        return const [];
      }
      // A primary language takes its regional ones too: `ja` finds `ja-JP`.
      final column = 'lower(latest."${name}Language")';
      conditions.add("($column = @$name OR $column LIKE @$name || '-%')");
      parameters[name] = language.trim().toLowerCase();
    }
    for (final (wanted, column) in [
      (query.withCards, 'cardCount'),
      (query.withNotes, 'noteCount'),
      (query.withPaths, 'pathCount'),
      (query.withPdfs, 'pdfCount'),
    ]) {
      if (wanted) {
        conditions.add('latest."$column" > 0');
      }
    }
    // What a licence allows, as Creative Commons' identifiers say it: only
    // theirs forbid adapting (-ND-) or selling (-NC-), any version or port;
    // every licence a release may have allows passing it on
    // (`allowsPublishing`).
    if (query.adaptable) {
      conditions.add('upper(latest."license") NOT LIKE \'%-ND-%\'');
    }
    if (query.commercial) {
      conditions.add('upper(latest."license") NOT LIKE \'%-NC-%\'');
    }
    // One licence exactly, as [licenses] lists them (17 Nov 2026).
    if (query.license case final license? when license.isNotEmpty) {
      conditions.add('latest."license" = @license');
      parameters['license'] = license;
    }
    return await _latest(
      session,
      where: conditions,
      parameters: parameters,
      paged: true,
    );
  }

  /// The licences of what Explore lists, each once, in order: the latest
  /// release's of every published studyset not withdrawn whose author has
  /// a profile, as [list] finds them, so a licence offered always finds
  /// something (the developer's decision of 17 Nov 2026). An older
  /// release's licence counts no more once a newer one has another.
  Future<List<String>> licenses(Session session) async {
    // SELECT DISTINCT latest."license" FROM (the latest release of each
    // published studyset not withdrawn, its author with a profile) latest
    final rows = await session.db.unsafeQuery(
      'SELECT DISTINCT latest."license" FROM ('
      'SELECT DISTINCT ON (r."publishedStudysetId") r."license" '
      'FROM "studyset_release" r '
      'JOIN "published_studyset" p ON p."id" = r."publishedStudysetId" '
      'JOIN "public_profile" f ON f."authUserId" = p."authUserId" '
      'WHERE p."withdrawnAt" IS NULL '
      'ORDER BY r."publishedStudysetId", r."version" DESC'
      ') latest',
    );
    // Sorted here, by code unit, whatever the database's collation.
    return [for (final row in rows) row.first! as String]..sort();
  }

  /// The files of the latest releases of the studysets on Explore whose
  /// SHA-256 starts with [prefix] (Halkyon's ADR 0048, D9), each with the
  /// studyset holding it: a device asks by five characters of a file's hash
  /// and matches the rest itself, so the instance never learns which file.
  /// A [prefix] other than five lowercase hexadecimal characters finds
  /// nothing. Withdrawn studysets and earlier releases are never in it, nor
  /// is anything unpublished, private or shared, which the index never holds.
  Future<List<PublishedFileMatch>> filesWithPrefix(
    Session session,
    String prefix,
  ) async {
    if (!_hashPrefix.hasMatch(prefix)) {
      return const [];
    }
    final rows = await session.db.unsafeQuery(
      'SELECT f."sha256", p."publicId", r."title", f."version" '
      'FROM "published_file" f '
      'JOIN "published_studyset" p ON p."id" = f."publishedStudysetId" '
      'JOIN "studyset_release" r ON r."publishedStudysetId" = p."id" '
      'AND r."version" = f."version" '
      'WHERE f."prefix" = @prefix AND p."withdrawnAt" IS NULL '
      'ORDER BY f."sha256", p."publicId"',
      parameters: QueryParameters.named({'prefix': prefix}),
    );
    return [
      for (final row in rows)
        PublishedFileMatch(
          sha256: row[0]! as String,
          publicId: switch (row[1]) {
            final UuidValue id => id,
            final Object id => UuidValue.fromString('$id'),
            null => throw StateError('A published studyset without its id'),
          },
          title: row[2]! as String,
          version: row[3]! as int,
        ),
    ];
  }

  /// The published studysets [publicIds] as Explore lists them, those
  /// withdrawn or unknown left out: what a learner's copies follow, to see
  /// whether a newer release is out.
  Future<List<ExploreEntry>> entries(
    Session session,
    List<UuidValue> publicIds,
  ) async {
    if (publicIds.isEmpty) {
      return const [];
    }
    return await _latest(
      session,
      where: ['latest."publicId" = ANY(@ids::uuid[])'],
      parameters: {
        'ids': [for (final id in publicIds.take(maxEntriesAsked)) id.uuid],
      },
      paged: false,
    );
  }

  /// Release [version] of the published studyset [publicId], else its
  /// latest: to make a copy of, or to take into one from the release it
  /// last took. Throws [NotFoundException] for a release that doesn't
  /// exist, or a studyset withdrawn or never published.
  Future<ReleaseContent> release(
    Session session,
    UuidValue publicId, {
    int? version,
  }) async {
    final (:published, version: latest) = await _listed(session, publicId);
    if (version != null && (version < 1 || version > latest)) {
      throw NotFoundException(what: 'release');
    }
    version ??= latest;
    final items = await repositoryOf(published.publicId).readJson(version);
    final files = switch (items['files.json']) {
      final String index => [
        for (final file in (jsonDecode(index) as Map<String, Object?>).values)
          if (file case {'sha256': final String sha256}) sha256,
      ],
      null => const <String>[],
    };
    return ReleaseContent(
      publicId: publicId,
      version: version,
      items: [
        for (final MapEntry(key: path, value: json) in items.entries)
          ReleaseItem(path: path, json: json),
      ],
      files: files,
    );
  }

  /// Every release of the published studyset [publicId], the newest first,
  /// each with its author's tags (the developer's, 27 Nov 2026): to pick
  /// the one to add. Throws [NotFoundException] for a studyset withdrawn or
  /// never published.
  Future<List<ReleaseInfo>> releases(
    Session session,
    UuidValue publicId,
  ) async {
    final (:published, version: _) = await _listed(session, publicId);
    // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
    //   ORDER BY "version" DESC
    final releases = await StudysetRelease.db.find(
      session,
      where: (t) => t.publishedStudysetId.equals(published.id),
      orderBy: (t) => t.version.desc(),
    );
    final tags = await releaseTagsByVersion(session, published.id!);
    return [
      for (final release in releases)
        releaseInfoOf(release, tags[release.version] ?? const []),
    ];
  }

  /// [count] of the JSON files of release [version] of the published
  /// studyset [publicId], else of its latest, from the [offset]th in the
  /// order of their paths (decided 2026-10-16): a large release in parts,
  /// each within a request's time on a phone, the first naming the version
  /// the others ask for; at most [releasePartMost] files a part. Throws
  /// [NotFoundException] for a release that doesn't exist, a studyset
  /// withdrawn or never published, or a part before the first file or of
  /// none.
  Future<ReleasePart> releasePart(
    Session session,
    UuidValue publicId, {
    int? version,
    required int offset,
    required int count,
  }) async {
    if (offset < 0 || count < 1) {
      throw NotFoundException(what: 'release part');
    }
    final (:published, version: latest) = await _listed(session, publicId);
    if (version != null && (version < 1 || version > latest)) {
      throw NotFoundException(what: 'release');
    }
    version ??= latest;
    final repository = repositoryOf(published.publicId);
    final (:items, :total) = await repository.readJsonPart(
      version,
      start: offset,
      count: min(count, releasePartMost),
    );
    return ReleasePart(
      publicId: publicId,
      version: version,
      total: total,
      items: [
        for (final MapEntry(key: path, value: json) in items.entries)
          ReleaseItem(path: path, json: json),
      ],
      files: await _filesOf(repository, version),
    );
  }

  /// The files release [version] names, by SHA-256, as its `files.json`
  /// lists them; none without it.
  Future<List<String>> _filesOf(
    ReleaseRepository repository,
    int version,
  ) async {
    final String index;
    try {
      index = utf8.decode(await repository.readFile(version, 'files.json'));
    } on ProcessException {
      return const [];
    }
    return [
      for (final file in (jsonDecode(index) as Map<String, Object?>).values)
        if (file case {'sha256': final String sha256}) sha256,
    ];
  }

  /// The file [sha256] of release [version] of the published studyset
  /// [publicId]. Throws [NotFoundException] for a file the release doesn't
  /// hold, or a studyset withdrawn or never published.
  Future<ByteData> file(
    Session session,
    UuidValue publicId,
    int version,
    String sha256,
  ) async {
    if (!_sha256.hasMatch(sha256)) {
      throw NotFoundException(what: 'file');
    }
    final (:published, version: _) = await _listed(session, publicId);
    try {
      return ByteData.sublistView(
        await repositoryOf(
          published.publicId,
        ).readFile(version, 'files/$sha256'),
      );
    } on ProcessException {
      throw NotFoundException(what: 'file');
    }
  }

  /// The published studyset [publicId] and its latest version, unless it
  /// is withdrawn.
  Future<({PublishedStudyset published, int version})> _listed(
    Session session,
    UuidValue publicId,
  ) async {
    // SELECT … FROM "published_studyset"
    //   WHERE "publicId" = $1 AND "withdrawnAt" IS NULL
    final published = await PublishedStudyset.db.findFirstRow(
      session,
      where: (t) => t.publicId.equals(publicId) & t.withdrawnAt.equals(null),
    );
    // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
    //   ORDER BY "version" DESC LIMIT 1
    final latest = published == null
        ? null
        : await StudysetRelease.db.findFirstRow(
            session,
            where: (t) => t.publishedStudysetId.equals(published.id),
            orderBy: (t) => t.version.desc(),
          );
    if (published == null || latest == null) {
      throw NotFoundException(what: 'studyset');
    }
    return (published: published, version: latest.version);
  }

  /// The latest release of each published studyset not withdrawn, with its
  /// author, matching every one of [where] (SQL on `latest`), the newest
  /// first; a page at a time when [paged]. The authors' profiles are joined
  /// from the profiles' table, which is halkyone_base's: Halkyon holds
  /// the instance's register wherever it runs (ADR 0016), so its database has
  /// every profile, and the search over authors stays one query.
  Future<List<ExploreEntry>> _latest(
    Session session, {
    required List<String> where,
    required Map<String, Object?> parameters,
    required bool paged,
  }) async {
    final rows = await session.db.unsafeQuery(
      'SELECT * FROM ('
      'SELECT DISTINCT ON (r."publishedStudysetId") r.*, p."publicId", '
      'p."slug", p."learners", f."handle", f."displayName", f."avatarHash", '
      // The author's own studyset, for the author alone.
      'CASE WHEN p."authUserId"::text = @me THEN p."studysetId"::text '
      'END AS "yourStudysetId" '
      'FROM "studyset_release" r '
      'JOIN "published_studyset" p ON p."id" = r."publishedStudysetId" '
      'JOIN "public_profile" f ON f."authUserId" = p."authUserId" '
      'WHERE p."withdrawnAt" IS NULL '
      'ORDER BY r."publishedStudysetId", r."version" DESC'
      ') latest '
      '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')} '}'
      'ORDER BY latest."releasedAt" DESC, latest."id" DESC'
      '${paged ? ' LIMIT @limit OFFSET @offset' : ''}',
      parameters: QueryParameters.named({
        ...parameters,
        'me': session.authenticated!.authUserId.uuid,
      }),
    );
    final domain = accountDomain(session.serverpod);
    return [
      for (final row in rows)
        if (row.toColumnMap() case final latest)
          ExploreEntry(
            publicId: UuidValue.withValidation('${latest['publicId']}'),
            location: '$domain/@${latest['handle']}/${latest['slug']}',
            handle: latest['handle'] as String,
            displayName: latest['displayName'] as String,
            avatarUrl: switch (latest['avatarHash']) {
              final String hash => (await session.storage.publicDownloadUrl(
                storageId: avatarStorage,
                path: avatarPath(hash),
              )).toString(),
              _ => null,
            },
            version: latest['version'] as int,
            releasedAt: (latest['releasedAt'] as DateTime).toUtc(),
            notes: latest['notes'] as String,
            title: latest['title'] as String,
            secondaryTitle: latest['secondaryTitle'] as String?,
            description: latest['description'] as String?,
            frontLanguage: latest['frontLanguage'] as String?,
            backLanguage: latest['backLanguage'] as String?,
            basedOn: latest['basedOn'] as String?,
            colorName: latest['colorName'] as String?,
            license: latest['license'] as String,
            licenseHolder: latest['licenseHolder'] as String?,
            licenseYear: latest['licenseYear'] as int?,
            studysetCount: latest['studysetCount'] as int,
            cardCount: latest['cardCount'] as int,
            noteCount: latest['noteCount'] as int,
            pathCount: latest['pathCount'] as int,
            pdfCount: latest['pdfCount'] as int,
            learners: learnersShown(latest['learners'] as int),
            yourStudysetId: switch (latest['yourStudysetId']) {
              final String id => UuidValue.withValidation(id),
              _ => null,
            },
          ),
    ];
  }
}
