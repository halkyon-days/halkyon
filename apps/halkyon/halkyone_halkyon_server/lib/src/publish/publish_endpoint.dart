import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/explore/learner_count.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_gather.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/published_files.dart';
import 'package:halkyone_halkyon_server/src/publish/release_files.dart';
import 'package:halkyone_halkyon_server/src/publish/release_license.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:halkyone_halkyon_server/src/publish/release_tags.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The name of a published studyset in its location: 1 to 50 lower-case
/// letters, digits or hyphens, starting with a letter or digit.
final _slug = RegExp(r'^[a-z0-9][a-z0-9-]{0,49}$');

/// When the row whose id is the UUID v7 [id] was written, in UTC.
DateTime _timeOfV7(String id) => DateTime.fromMillisecondsSinceEpoch(
  int.parse(id.replaceAll('-', '').substring(0, 12), radix: 16),
  isUtc: true,
);

/// A UUID as text.
final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// A note's or a PDF's file in a release (`notes/<id>.json`,
/// `<studyset>/pdfs/<id>.json`), its id caught.
final _materialFile = RegExp(
  '(?:^|/)(?:notes|pdfs)/([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-'
  r'[0-9a-f]{12})\.json$',
);

/// The longest release notes, in characters.
const maxReleaseNotesLength = 5000;

/// The studysets being published right now, by person and studyset: one
/// release at a time each.
final _publishing = <String>{};

/// Publishing your studysets (ADR 0005, rule 3): each release a commit and
/// a tag in a git repository of the studyset's own, which the server builds
/// from your synced rows. Only for people with an identity and a public
/// profile: a release names its author.
///
/// The person always comes from the session, never from the client: a
/// studyset that isn't the caller's can't be told from one that doesn't
/// exist.
class PublishEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Your studyset [studysetId] as published, with its releases, the newest
  /// first; null while it never was.
  Future<Publication?> publication(
    Session session,
    UuidValue studysetId,
  ) async {
    final person = session.authenticated!.authUserId;
    // SELECT … FROM "published_studyset"
    //   WHERE "authUserId" = $1 AND "studysetId" = $2
    final published = await PublishedStudyset.db.findFirstRow(
      session,
      where: (t) =>
          t.authUserId.equals(person) & t.studysetId.equals(studysetId),
    );
    return published == null ? null : await _publicationOf(session, published);
  }

  /// The notes, PDFs and other files your studyset [studysetId]'s latest
  /// release holds, by id, which the next release's confirmation ticks
  /// from the start (ADR 0044, D9); none while it was never published, as
  /// for a studyset that isn't yours.
  Future<List<UuidValue>> releasedMaterial(
    Session session,
    UuidValue studysetId,
  ) async {
    final person = session.authenticated!.authUserId;
    // SELECT … FROM "published_studyset"
    //   WHERE "authUserId" = $1 AND "studysetId" = $2
    final published = await PublishedStudyset.db.findFirstRow(
      session,
      where: (t) =>
          t.authUserId.equals(person) & t.studysetId.equals(studysetId),
    );
    if (published == null) {
      return const [];
    }
    // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
    //   ORDER BY "version" DESC LIMIT 1
    final latest = await StudysetRelease.db.findFirstRow(
      session,
      where: (t) => t.publishedStudysetId.equals(published.id),
      orderBy: (t) => t.version.desc(),
    );
    if (latest == null) {
      return const [];
    }
    return [
      for (final path in await repositoryOf(
        published.publicId,
      ).paths(latest.version))
        if (_materialFile.firstMatch(path) case final match?)
          UuidValue.fromString(match[1]!),
    ];
  }

  /// Your studysets out on Explore: published and not withdrawn, which the
  /// library marks as public.
  Future<List<UuidValue>> published(Session session) async {
    final person = session.authenticated!.authUserId;
    // SELECT … FROM "published_studyset"
    //   WHERE "authUserId" = $1 AND "withdrawnAt" IS NULL
    final published = await PublishedStudyset.db.find(
      session,
      where: (t) => t.authUserId.equals(person) & t.withdrawnAt.equals(null),
    );
    return [for (final row in published) row.studysetId];
  }

  /// Publishes your studyset [studysetId] with everything inside it as its
  /// next release, [notes] saying what changed; at the first, under the
  /// name [slug] in its location, which stays its name from then on.
  /// [description] (rich text, as its JSON) is what Explore shows of it,
  /// when given: a studyset may introduce itself to strangers otherwise
  /// than in the library (decided 2026-10-14); without, the studyset's
  /// own description. One that isn't rich text, or is larger than
  /// [maxExploreDescription], counts as not given. [tagNames] names the
  /// tags its items carry (tag id to name), as the device reads them: the
  /// person's tags are encrypted (ADR 0019, D2). The notes, PDFs and
  /// other files in [leftOut] stay out of it (ADR 0044, D9), as the person
  /// confirmed before; null, as from apps before that step, leaves nothing
  /// out.
  ///
  /// Only a top-level studyset is published: a topic goes with its
  /// studyset ([PublishRefusal.topic], the developer's, 17 Nov 2026), and a
  /// topic published before gets no new release, nor comes back once
  /// withdrawn; [withdraw] still takes it off Explore.
  ///
  /// Throws [PublishRefusedException] when it can't be published (see
  /// [PublishRefusal]), and [NotFoundException] for a studyset that isn't
  /// yours.
  Future<Publication> publish(
    Session session,
    UuidValue studysetId,
    String slug,
    String notes, {
    String? description,
    Map<String, String>? tagNames,
    List<UuidValue>? leftOut,
    List<String>? releaseTags,
  }) async {
    final person = session.authenticated!.authUserId;
    final tags = releaseTagsOf(releaseTags ?? const []);
    final key = '${person.uuid}/${studysetId.uuid}';
    if (!_publishing.add(key)) {
      throw PublishRefusedException(reason: PublishRefusal.busy);
    }
    try {
      return await _publish(
        session,
        person: person,
        studysetId: studysetId,
        slug: slug.trim(),
        notes: notes.trim(),
        description: _richText(description),
        tagNames: tagNames,
        leftOut: {...?leftOut},
        releaseTags: tags,
      );
    } finally {
      _publishing.remove(key);
    }
  }

  /// Takes your published studyset [studysetId] off Explore: nobody can
  /// add it any more, and copies get no updates; its releases stay as they
  /// are. Publishing it again brings it back. Throws [NotFoundException]
  /// for a studyset you haven't published.
  Future<Publication> withdraw(Session session, UuidValue studysetId) async {
    final person = session.authenticated!.authUserId;
    // SELECT … FROM "published_studyset"
    //   WHERE "authUserId" = $1 AND "studysetId" = $2
    final published = await PublishedStudyset.db.findFirstRow(
      session,
      where: (t) =>
          t.authUserId.equals(person) & t.studysetId.equals(studysetId),
    );
    if (published == null) {
      throw NotFoundException(what: 'publication');
    }
    // Its files leave the index with it (ADR 0048, D8).
    final withdrawn = await session.db.transaction((transaction) async {
      await unindexRelease(session, published, transaction: transaction);
      // UPDATE "published_studyset" SET "withdrawnAt" = $1 WHERE "id" = $2
      return await PublishedStudyset.db.updateRow(
        session,
        published.copyWith(withdrawnAt: published.withdrawnAt ?? clock.now()),
        transaction: transaction,
      );
    });
    return await _publicationOf(session, withdrawn);
  }

  /// Gives release [version] of your published studyset [studysetId]
  /// exactly [tags], its author's names for it (the developer's, 27 Nov
  /// 2026): each names one release at a time, whatever its case, so one
  /// another release carried moves here. Throws [PublishRefusedException]
  /// for a tag empty or longer than 60 characters or more than 5, and
  /// [NotFoundException] for a studyset you haven't published or a release
  /// it doesn't have.
  Future<Publication> tagRelease(
    Session session,
    UuidValue studysetId,
    int version,
    List<String> tags,
  ) async {
    final person = session.authenticated!.authUserId;
    final named = releaseTagsOf(tags);
    // SELECT … FROM "published_studyset"
    //   WHERE "authUserId" = $1 AND "studysetId" = $2
    final published = await PublishedStudyset.db.findFirstRow(
      session,
      where: (t) =>
          t.authUserId.equals(person) & t.studysetId.equals(studysetId),
    );
    if (published == null) {
      throw NotFoundException(what: 'publication');
    }
    // SELECT count(*) FROM "studyset_release"
    //   WHERE "publishedStudysetId" = $1 AND "version" = $2
    if (await StudysetRelease.db.count(
          session,
          where: (t) =>
              t.publishedStudysetId.equals(published.id) &
              t.version.equals(version),
        ) ==
        0) {
      throw NotFoundException(what: 'release');
    }
    await session.db.transaction(
      (transaction) => setReleaseTags(
        session,
        publishedId: published.id!,
        version: version,
        tags: named,
        transaction: transaction,
      ),
    );
    return await _publicationOf(session, published);
  }

  Future<Publication> _publish(
    Session session, {
    required UuidValue person,
    required UuidValue studysetId,
    required String slug,
    required String notes,
    required String? description,
    required Map<String, String>? tagNames,
    required Set<UuidValue> leftOut,
    required List<String> releaseTags,
  }) async {
    // Their public profile, which the instance's register keeps (ADR 0016).
    final profile = await profileOf(session, person);
    if (profile == null) {
      throw PublishRefusedException(reason: PublishRefusal.noProfile);
    }
    if (notes.length > maxReleaseNotesLength) {
      throw PublishRefusedException(reason: PublishRefusal.notesTooLong);
    }
    // SELECT … FROM "published_studyset"
    //   WHERE "authUserId" = $1 AND "studysetId" = $2
    final existing = await PublishedStudyset.db.findFirstRow(
      session,
      where: (t) =>
          t.authUserId.equals(person) & t.studysetId.equals(studysetId),
    );
    if (existing != null && existing.slug != slug) {
      throw PublishRefusedException(reason: PublishRefusal.slugFixed);
    }
    if (existing == null) {
      if (!_slug.hasMatch(slug)) {
        throw PublishRefusedException(reason: PublishRefusal.slugInvalid);
      }
      // SELECT … FROM "published_studyset"
      //   WHERE "authUserId" = $1 AND "slug" = $2
      if (await PublishedStudyset.db.count(
            session,
            where: (t) => t.authUserId.equals(person) & t.slug.equals(slug),
          ) >
          0) {
        throw PublishRefusedException(reason: PublishRefusal.slugTaken);
      }
    }

    final content = await readReleaseFiles(
      session,
      person: person,
      studysetId: studysetId,
      tagNames: tagNames,
      leftOut: leftOut,
    );
    final closed = [
      for (final MapEntry(key: id, value: license) in content.licenses.entries)
        if (!allowsPublishing(license)) id,
    ];
    if (closed.isNotEmpty) {
      throw PublishRefusedException(
        reason: PublishRefusal.licenseNotOpen,
        items: closed,
      );
    }

    final basedOn = await _forkRules(session, person, content);

    final publicId = existing?.publicId ?? const Uuid().v4obj();
    final repository = repositoryOf(publicId);
    // A version git has but the database lacks (it failed to record one
    // and the release couldn't be taken back) is never given again.
    // SELECT max("version") … FROM "studyset_release"
    //   WHERE "publishedStudysetId" = $1
    final recorded = existing == null
        ? 0
        : (await StudysetRelease.db.findFirstRow(
                session,
                where: (t) => t.publishedStudysetId.equals(existing.id),
                orderBy: (t) => t.version.desc(),
              ))?.version ??
              0;
    final tagged = await repository.latestVersion();
    final version = (recorded > tagged ? recorded : tagged) + 1;
    final domain = accountDomain(Serverpod.instance);
    final now = clock.now().toUtc();

    final credits = existing == null
        ? const <String>[]
        : await _credits(session, existing, domain);
    // The handle is fixed from the first publish on (ADR 0005, rule 2), by
    // the instance's register (ADR 0016), so in a call of its own rather than
    // this publish's transaction: before the release that names it, so a
    // publish failing from here on leaves the handle fixed, and a release
    // never names a handle that could still change.
    await fixHandle(session, person);
    final released = await repository.release(
      files: content.files,
      version: version,
      message: [
        'v$version',
        if (notes.isNotEmpty) notes,
        if (credits.isNotEmpty) credits.join('\n'),
      ].join('\n\n'),
      author: (
        name: profile.displayName.isEmpty
            ? profile.handle
            : profile.displayName,
        email: '${profile.handle}@$domain',
      ),
      committer: (name: domain, email: 'noreply@$domain'),
      at: now,
    );
    if (released == null) {
      // Publishing a withdrawn studyset again brings it back as it was.
      if (existing?.withdrawnAt != null) {
        // Its latest release's files come back into the index (ADR 0048, D8).
        final hashes = releasedHashes(await repository.paths(recorded));
        final back = await session.db.transaction((transaction) async {
          // UPDATE "published_studyset" SET "withdrawnAt" = NULL
          //   WHERE "id" = $1
          final back = await PublishedStudyset.db.updateRow(
            session,
            existing!.copyWith(
              // Not the default: the generated copyWith tells an explicit null
              // (clear it) from no argument (keep it).
              withdrawnAt: null,
            ),
            transaction: transaction,
          );
          await indexRelease(
            session,
            published: back,
            version: recorded,
            hashes: hashes,
            transaction: transaction,
          );
          return back;
        });
        return await _publicationOf(session, back);
      }
      throw PublishRefusedException(reason: PublishRefusal.nothingChanged);
    }
    final root = content.root;
    String? text(String key) => switch (root[key]) {
      final String value when value.trim().isNotEmpty => value.trim(),
      _ => null,
    };

    try {
      final published = await session.db.transaction((transaction) async {
        final published = switch (existing) {
          // A new release brings a withdrawn studyset back.
          // UPDATE "published_studyset" SET "withdrawnAt" = NULL
          //   WHERE "id" = $1
          PublishedStudyset(withdrawnAt: _?) =>
            await PublishedStudyset.db.updateRow(
              session,
              existing.copyWith(
                // Not the default: the generated copyWith tells an explicit null
                // (clear it) from no argument (keep it).
                withdrawnAt: null,
              ),
              transaction: transaction,
            ),
          final existing? => existing,
          null =>
            // INSERT INTO "published_studyset" (…) VALUES (…)
            await PublishedStudyset.db.insertRow(
              session,
              PublishedStudyset(
                publicId: publicId,
                studysetId: studysetId,
                authUserId: person,
                slug: slug,
                createdAt: now,
              ),
              transaction: transaction,
            ),
        };
        // INSERT INTO "studyset_release" (…) VALUES (…)
        await StudysetRelease.db.insertRow(
          session,
          StudysetRelease(
            publishedStudysetId: published.id!,
            version: version,
            commit: released.commit,
            tree: released.tree,
            notes: notes,
            license: content.licenses[studysetId]!,
            studysetCount: content.studysets,
            cardCount: content.cards,
            noteCount: content.notes,
            pathCount: content.paths,
            pdfCount: content.pdfs,
            releasedAt: now,
            title: text('title') ?? '',
            secondaryTitle: text('secondaryTitle'),
            description:
                description ??
                switch (root['description']) {
                  final Map<String, Object?> description => jsonEncode(
                    description,
                  ),
                  _ => null,
                },
            frontLanguage: text('frontLanguage'),
            backLanguage: text('backLanguage'),
            licenseHolder: text('licenseHolder'),
            licenseYear: switch (root['licenseYear']) {
              final int year => year,
              _ => null,
            },
            basedOn: basedOn,
            colorName: text('color'),
          ),
          transaction: transaction,
        );
        if (releaseTags.isNotEmpty) {
          await setReleaseTags(
            session,
            publishedId: published.id!,
            version: version,
            tags: releaseTags,
            transaction: transaction,
          );
        }
        // The index of published files holds this release's alone (ADR 0048,
        // D8).
        await indexRelease(
          session,
          published: published,
          version: version,
          hashes: releasedHashes(content.files.keys),
          transaction: transaction,
        );
        return published;
      });
      return await _publicationOf(session, published);
    } on Object catch (error) {
      await repository.undo(released, version);
      // Another publish of the person took the name in between.
      if (error is DatabaseQueryException && error.code == '23505') {
        throw PublishRefusedException(reason: PublishRefusal.slugTaken);
      }
      rethrow;
    }
  }

  /// The writers of the suggestions the author of [published] accepted
  /// since its latest release (ADR 0005, rule 6), as git credits them:
  /// `Co-authored-by: Name <handle@domain>`, each once, in the order
  /// accepted.
  Future<List<String>> _credits(
    Session session,
    PublishedStudyset published,
    String domain,
  ) async {
    // SELECT "releasedAt" FROM "studyset_release"
    //   WHERE "publishedStudysetId" = $1 ORDER BY "version" DESC LIMIT 1
    final since = (await StudysetRelease.db.findFirstRow(
      session,
      where: (t) => t.publishedStudysetId.equals(published.id),
      orderBy: (t) => t.version.desc(),
    ))?.releasedAt;
    final suggestions = [
      for (final thread in await gatherFeedback(
        session,
        viewer: published.authUserId,
        publicIds: {published.publicId},
      ))
        if (thread.kind == 'suggestion' && thread.status == 'accepted') thread,
    ];
    if (suggestions.isEmpty) {
      return const [];
    }
    // When each was accepted: the author's latest decision on it.
    // SELECT … FROM "feedback_decision" WHERE "threadId" = ANY($1)
    //   AND "decision" = 'accepted'
    final acceptedAt = <UuidValue, String>{};
    for (final decision in await FeedbackDecision.db.find(
      session,
      where: (t) =>
          t.threadId.inSet({
            for (final thread in suggestions) thread.threadId,
          }) &
          t.decision.equals('accepted'),
    )) {
      final id = decision.id!.uuid;
      if (id.compareTo(acceptedAt[decision.threadId] ?? '') > 0) {
        acceptedAt[decision.threadId] = id;
      }
    }
    final credits = <String>[];
    for (final thread
        in suggestions..sort(
          (a, b) => (acceptedAt[a.threadId] ?? '').compareTo(
            acceptedAt[b.threadId] ?? '',
          ),
        )) {
      final accepted = acceptedAt[thread.threadId];
      if (accepted == null ||
          (since != null && _timeOfV7(accepted).isBefore(since))) {
        continue;
      }
      final writer = thread.writer;
      final credit =
          'Co-authored-by: '
          '${writer.displayName.isEmpty ? writer.handle : writer.displayName} '
          '<${writer.handle}@$domain>';
      if (!credits.contains(credit)) {
        credits.add(credit);
      }
    }
    return credits;
  }

  /// For a copy of a published studyset ([content]'s top studyset names
  /// it): where that one is, having checked its licence lets [person]
  /// publish the copy (decided 2026-10-09): never under "no derivatives",
  /// under a ShareAlike licence only under that one, in every studyset of
  /// it. Null for a studyset of the person's own; for the copy of one this
  /// instance doesn't know (another instance's), the location only.
  Future<String?> _forkRules(
    Session session,
    UuidValue person,
    ReleaseFiles content,
  ) async {
    final origin = content.root['published'];
    if (origin is! Map<String, Object?>) {
      return null;
    }
    final location = switch (origin['location']) {
      final String location => location,
      _ => null,
    };
    final publicId = switch (origin['publication']) {
      final String id when _uuid.hasMatch(id) => UuidValue.withValidation(id),
      _ => null,
    };
    // SELECT … FROM "published_studyset" WHERE "publicId" = $1
    final original = publicId == null
        ? null
        : await PublishedStudyset.db.findFirstRow(
            session,
            where: (t) => t.publicId.equals(publicId),
          );
    // A person publishing what they copied of their own is its author.
    if (original == null || original.authUserId == person) {
      return location;
    }
    // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
    //   ORDER BY "version" DESC LIMIT 1
    final license = (await StudysetRelease.db.findFirstRow(
      session,
      where: (t) => t.publishedStudysetId.equals(original.id),
      orderBy: (t) => t.version.desc(),
    ))?.license;
    if (license == null) {
      return location;
    }
    if (forbidsAdaptations(license)) {
      throw PublishRefusedException(reason: PublishRefusal.forkForbidden);
    }
    if (keepsAdaptations(license) &&
        content.licenses.values.any(
          (own) => own?.toUpperCase() != license.toUpperCase(),
        )) {
      throw PublishRefusedException(
        reason: PublishRefusal.licenseMustStay,
        license: license,
      );
    }
    return location ?? await _locationOf(session, original);
  }

  /// Where [published] is.
  Future<String> _locationOf(
    Session session,
    PublishedStudyset published,
  ) async {
    final profile = await profileOf(session, published.authUserId);
    return '${accountDomain(Serverpod.instance)}/@${profile?.handle}/'
        '${published.slug}';
  }

  Future<Publication> _publicationOf(
    Session session,
    PublishedStudyset published,
  ) async {
    final profile = await profileOf(session, published.authUserId);
    // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = $1
    //   ORDER BY "version" DESC
    final releases = await StudysetRelease.db.find(
      session,
      where: (t) => t.publishedStudysetId.equals(published.id),
      orderBy: (t) => t.version.desc(),
    );
    final tags = await releaseTagsByVersion(session, published.id!);
    return Publication(
      publicId: published.publicId,
      studysetId: published.studysetId,
      slug: published.slug,
      location:
          '${accountDomain(Serverpod.instance)}/@${profile?.handle}/'
          '${published.slug}',
      releases: [
        for (final release in releases)
          releaseInfoOf(release, tags[release.version] ?? const []),
      ],
      withdrawn: published.withdrawnAt != null,
      learners: learnersShown(published.learners),
    );
  }
}

/// The largest description for Explore taken, as its JSON: some 50 pages
/// of text, far beyond what Explore shows.
const maxExploreDescription = 100000;

/// [json] when it is rich text as the app writes it, `{"formatVersion": …,
/// "editor": …}`, within [maxExploreDescription]; else null.
String? _richText(String? json) {
  if (json == null || json.length > maxExploreDescription) {
    return null;
  }
  try {
    return switch (jsonDecode(json)) {
      {'formatVersion': int(), 'editor': Map<String, Object?>()} => json,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}
