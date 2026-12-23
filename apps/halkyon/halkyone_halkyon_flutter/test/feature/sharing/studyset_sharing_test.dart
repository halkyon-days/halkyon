import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show
        SharedSpaceGateway,
        SpaceInfo,
        SpaceInvitation,
        SpaceJoinPreview,
        SpaceMember,
        SpaceRole;
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';
import '../../support/fake_path_answer_gateway.dart';
import '../../support/fake_review_gateway.dart';

/// Sharing a studyset (Halkyon's ADR 0044, D14, D27, D28): moved into a
/// new space by the archive's export and import, the old one deleted once
/// the copy is whole; refused before anything is made where it can't be;
/// taken back, the space with it, where it fails.
void main() {
  late StudysetRepository studysets;
  late CardRepository cards;
  late ReviewRepository reviews;
  late FakeReviewGateway reviewRows;
  late _Spaces spaces;
  late _Setup setup;
  late Map<String, Publication> publications;
  late StudysetSharing sharing;

  setUp(() {
    studysets = StudysetRepository(FakeStudysetGateway());
    cards = CardRepository(FakeCardGateway());
    final notes = NoteRepository(FakeNoteGateway());
    final paths = LearningPathRepository(FakeLearningPathGateway());
    final progress = PathProgressRepository(FakePathAnswerGateway());
    reviewRows = FakeReviewGateway();
    reviews = ReviewRepository(reviewRows);
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final tags = TagRepository(
      FakeTagGateway(),
      cardChanges: cards.changes,
      noteChanges: notes.changes,
      pathChanges: paths.changes,
    );
    final pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    final deletions = StudysetDeletions(
      studysets,
      cards,
      notes,
      paths,
      pdfs,
      PracticeRepository(FakePracticeGateway()),
    );
    spaces = _Spaces();
    setup = _Setup(studysets);
    publications = {};
    sharing = StudysetSharing(
      spaces,
      setup,
      studysets,
      (id) async => publications[id],
      ArchiveExporter(
        studysets,
        cards,
        notes,
        paths,
        progress,
        pdfs,
        tags,
        reviews,
        assets.fileOf,
      ),
      (files) async => readExportedArchive(files),
      ArchiveImporter(
        ReleaseCopier(studysets, cards, notes, paths, pdfs, tags, assets),
        DictionaryRepository(FakeDictionaryGateway(), noDeviceDictionaries()),
        reviews,
        progress,
        studysets,
        pdfs,
        deletions,
        assets,
      ),
      deletions,
    );
  });

  CardContent card(String front) =>
      CardContent(front: RichContent.plain(front), back: RichContent.plain(''));

  const fromExplore = PublishedRef(
    publication: 'genki',
    item: 'card-in-release',
    version: 3,
  );

  /// Japanese with Vocabulary inside: a card written here, one from Anki,
  /// one copied from Explore, and a review of the first.
  Future<({String top, String inside, String own})> japanese() async {
    final top = await studysets.create(StudysetContent.titled('Japanese'));
    final inside = await studysets.create(
      StudysetContent.titled('Vocabulary'),
      parentId: top,
    );
    final own = await cards.create(inside, card('mine'));
    await cards.create(inside, card('from Anki'), origin: 'anki');
    await cards.create(
      inside,
      card('from Explore').withField(CardField.published, fromExplore),
    );
    await reviews.record(
      cardId: own,
      rating: Rating.good,
      reviewedAt: DateTime.utc(2026, 11, 10),
      duration: const Duration(seconds: 4),
    );
    return (top: top, inside: inside, own: own);
  }

  test('moves the studyset with everything inside it into a new space, '
      'under new IDs, the old one gone', () async {
    final before = await japanese();

    final shared = await sharing.share(before.top);

    expect(spaces.made, ['space-1']);
    expect(spaces.deleted, isEmpty);
    expect(setup.readied, ['space-1']);
    // Placed before it was written, so its rows go in the space.
    expect(setup.placed, [(shared, 'space-1', existedThen: false)]);

    final all = await studysets.withDeleted();
    expect([for (final s in all) s.content.title]..sort(), [
      'Japanese',
      'Vocabulary',
    ]);
    expect(all.map((s) => s.id), isNot(contains(before.top)));
    expect(all.map((s) => s.id), isNot(contains(before.inside)));
    final top = all.singleWhere((s) => s.id == shared);
    expect(top.parentId, isNull);
    expect(top.content.title, 'Japanese');
    final inside = all.singleWhere((s) => s.parentId == shared);

    final moved = await cards.cardsOf(inside.id);
    expect(moved.map((c) => c.id), isNot(contains(before.own)));
    expect(
      {for (final c in moved) c.content.front.plainText: c.content.published},
      {'mine': null, 'from Anki': null, 'from Explore': fromExplore},
      reason: 'each item keeps its link to Explore',
    );
    final stamps = {
      for (final stamp in await cards.allCards()) stamp.id: stamp.imported,
    };
    expect(
      {
        for (final c in moved) c.content.front.plainText: stamps[c.id],
      },
      {'mine': false, 'from Anki': true, 'from Explore': false},
      reason: 'each card keeps where it came from',
    );

    final mine = moved.singleWhere(
      (c) => c.content.front.plainText == 'mine',
    );
    // The old card's reviews go with it in the card gateway (ADR 0044,
    // D26), which the fakes don't do.
    expect((await reviews.reviewsOf({mine.id})).length, 1);
  });

  test('each count names what it counts, from the studysets read to the '
      'reviews brought over, and the flashcards are written and counted 500 '
      'at a time', () async {
    final before = await japanese();
    await cards.createAll(before.top, [
      for (var i = 0; i < 1001; i++) card('card $i'),
    ]);
    final seen = <WorkProgress<SharingStage>>[];

    await sharing.share(before.top, onProgress: seen.add);

    expect(
      {for (final progress in seen) progress.stage}.toList(),
      SharingStage.values,
    );
    for (final (i, progress) in seen.indexed.skip(1)) {
      expect(
        progress.fraction,
        greaterThanOrEqualTo(seen[i - 1].fraction),
        reason: '$progress after ${seen[i - 1]}',
      );
    }
    expect(seen.last.percent, 100);
    (int, int) last(SharingStage stage, WorkUnit unit) {
      final progress = seen.lastWhere(
        (p) => p.stage == stage && p.unit == unit,
      );
      return (progress.done, progress.total);
    }

    expect(last(SharingStage.reading, WorkUnit.studysets), (2, 2));
    expect(last(SharingStage.content, WorkUnit.studysets), (2, 2));
    expect(last(SharingStage.content, WorkUnit.flashcards), (1004, 1004));
    expect(last(SharingStage.progress, WorkUnit.reviews), (1, 1));
    final written = [
      for (final progress in seen)
        if (progress.unit == WorkUnit.flashcards) progress.done,
    ];
    expect(written, containsAllInOrder([0, 500, 1000, 1001, 1004]));
    for (final (i, done) in written.indexed.skip(1)) {
      expect(done - written[i - 1], inInclusiveRange(0, 500));
    }
  });

  test('refuses a studyset with a publication anywhere in it, withdrawn too, '
      'before anything is made (D27)', () async {
    final before = await japanese();
    publications[before.inside] = _publication();

    await expectLater(
      sharing.share(before.top),
      throwsA(
        isA<SharingRefused>().having(
          (r) => r.reason,
          'reason',
          SharingRefusal.published,
        ),
      ),
    );
    expect(spaces.made, isEmpty);
    expect((await studysets.withDeleted()).length, 2);
  });

  test("refuses on a device that can't seal, before anything is made "
      '(D21)', () async {
    final before = await japanese();
    setup.canSeal = false;

    await expectLater(
      sharing.share(before.top),
      throwsA(
        isA<SharingRefused>().having(
          (r) => r.reason,
          'reason',
          SharingRefusal.keysMissing,
        ),
      ),
    );
    expect(spaces.made, isEmpty);
  });

  test("a space that doesn't reach the device is deleted, and nothing is "
      'written', () async {
    final before = await japanese();
    setup.reaches = false;

    await expectLater(
      sharing.share(before.top),
      throwsA(isA<SharingRefused>()),
    );
    expect(spaces.deleted, ['space-1']);
    expect(
      [for (final s in await studysets.withDeleted()) s.id],
      [
        before.top,
        before.inside,
      ],
    );
  });

  test('failing midway, or aborted, takes back what it wrote and deletes the '
      'space; the studyset stays as it was', () async {
    final before = await japanese();
    reviewRows.failWrites = Exception('the disk is full');

    await expectLater(sharing.share(before.top), throwsA(isA<Exception>()));
    expect(spaces.deleted, ['space-1']);
    expect(
      [for (final s in await studysets.withDeleted()) s.id],
      [
        before.top,
        before.inside,
      ],
    );
    expect((await cards.cardsOf(before.inside)).length, 3);

    reviewRows.failWrites = null;
    final abort = AbortSignal();
    await expectLater(
      sharing.share(
        before.top,
        abort: abort,
        onProgress: (progress) {
          if (progress.stage == SharingStage.content) {
            abort.abort();
          }
        },
      ),
      throwsA(isA<WorkAborted>()),
    );
    expect(spaces.deleted, ['space-1', 'space-2']);
    expect(
      [for (final s in await studysets.withDeleted()) s.id],
      [
        before.top,
        before.inside,
      ],
    );
  });
}

Publication _publication() => const Publication(
  publicId: 'public-1',
  slug: 'vocabulary',
  location: 'halkyon.eu/@ana/vocabulary',
  withdrawn: true,
);

/// The instance's shared spaces: those made and deleted, in order.
class _Spaces() implements SharedSpaceGateway {
  final made = <String>[];
  final deleted = <String>[];

  @override
  Future<String> create(String kind) async {
    expect(kind, 'studyset');
    final space = 'space-${made.length + 1}';
    made.add(space);
    return space;
  }

  @override
  Future<void> delete(String space) async => deleted.add(space);

  @override
  Future<List<SpaceInfo>> mine() => throw UnimplementedError();

  @override
  Future<List<SpaceMember>> members(String space) => throw UnimplementedError();

  @override
  Future<SpaceMember> invite(String space, String handle, SpaceRole role) =>
      throw UnimplementedError();

  @override
  Future<List<SpaceInvitation>> invitations() => throw UnimplementedError();

  @override
  Future<SpaceInfo> join(String invitation) => throw UnimplementedError();

  @override
  Future<void> decline(String invitation) => throw UnimplementedError();

  @override
  Future<void> setRole(String space, String member, SpaceRole role) =>
      throw UnimplementedError();

  @override
  Future<void> remove(String space, String member) =>
      throw UnimplementedError();

  @override
  Future<void> handOn(String space, String member) =>
      throw UnimplementedError();

  @override
  Future<void> leave(String space, {String? nextOwner}) =>
      throw UnimplementedError();

  @override
  Future<SpaceMember> inviteByEmail(
    String space,
    String address,
    SpaceRole role,
    String language,
  ) => throw UnimplementedError();

  @override
  Future<SpaceJoinPreview> preview(String token) => throw UnimplementedError();

  @override
  Future<String> sendJoinCode(String address, {required String language}) =>
      throw UnimplementedError();

  @override
  Future<SpaceInfo> acceptEmailInvitation(
    String token, {
    required String request,
    required String code,
  }) => throw UnimplementedError();

  @override
  Future<String?> joinLink(String space) => throw UnimplementedError();

  @override
  Future<String?> setJoinLink(String space, {required bool on}) =>
      throw UnimplementedError();

  @override
  Future<SpaceInfo> joinByLink(String token) => throw UnimplementedError();

  @override
  Future<void> markSeen(String space) => throw UnimplementedError();
}

/// The device's side of a new space: the spaces readied and the studysets
/// placed, with whether each existed when placed.
class _Setup(final StudysetRepository _studysets) implements SpaceSetup {
  @override
  bool canSeal = true;

  /// Whether a new space reaches the device.
  bool reaches = true;

  final readied = <String>[];
  final placed = <(String, String, {bool existedThen})>[];

  @override
  Future<void> ready(String space) async {
    if (!reaches) {
      throw const SharingRefused(SharingRefusal.notReached);
    }
    readied.add(space);
  }

  @override
  void placeIn(String studysetId, String space) {
    // Asked synchronously; whether it exists is looked up at once.
    placed.add((studysetId, space, existedThen: false));
    _studysets.withDeleted().then((all) {
      if (all.any((s) => s.id == studysetId)) {
        placed[placed.length - 1] = (studysetId, space, existedThen: true);
      }
    });
  }
}
