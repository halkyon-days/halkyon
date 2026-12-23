import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/studyset_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_progress_repository.dart';

import '../../../support/fake_path_answer_gateway.dart';
import '../../../support/fake_review_gateway.dart';
import '../../../support/fake_settings_gateway.dart';

void main() {
  late FakeStudysetGateway gateway;
  late StudysetRepository studysets;
  late FakeCardGateway cardGateway;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late ReviewRepository reviews;
  late StudysetListBloc bloc;
  late FakeSettingsGateway settingsGateway;
  late SettingsRepository settings;
  late FakePdfSourceGateway pdfGateway;
  late PdfSourceRepository pdfs;
  late PathProgressRepository pathProgress;
  late PracticeRepository practice;
  late StudysetProgressRepository progressOfAll;

  setUp(() {
    gateway = FakeStudysetGateway();
    studysets = StudysetRepository(gateway);
    cardGateway = FakeCardGateway();
    cards = CardRepository(cardGateway);
    notes = NoteRepository(FakeNoteGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    reviews = ReviewRepository(FakeReviewGateway());
    pathProgress = PathProgressRepository(FakePathAnswerGateway());
    settingsGateway = FakeSettingsGateway();
    settings = SettingsRepository(settingsGateway);
    pdfGateway = FakePdfSourceGateway();
    pdfs = fakePdfSources(
      pdfGateway,
      AssetRepository(
        FakeAssetGateway(),
        FakeFileServerGateway(),
        MemoryFileCache(),
        FakeAssetSealing(),
      ),
    );
    practice = PracticeRepository(FakePracticeGateway());
    progressOfAll = StudysetProgressRepository(
      studysets: studysets,
      cards: cards,
      notes: notes,
      paths: paths,
      pdfs: pdfs,
      practice: practice,
      reviews: reviews,
      settings: settings,
    );
  });
  tearDown(() async {
    await bloc.close();
    await progressOfAll.dispose();
    await studysets.dispose();
    await cards.dispose();
    await notes.dispose();
    await paths.dispose();
    await settings.dispose();
    await pdfs.dispose();
    await pathProgress.dispose();
    await practice.dispose();
  });

  /// Waits, a moment at a time, until [done].
  Future<void> until(Future<bool> Function() done) async {
    for (var tries = 0; tries < 100; tries++) {
      if (await done()) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('Never came about');
  }

  /// Opens the library, or inside the studyset [parentId] its topics.
  void start({String? parentId}) {
    bloc = StudysetListBloc(
      studysets,
      progressOfAll,
      cards,
      paths,
      pdfs,
      reviews,
      pathProgress,
      parentId: parentId,
    )..add(const StudysetListEventStarted());
  }

  /// The next state that lists [titles], each studyset with its progress.
  Future<StudysetListStateLoaded> listing(List<String> titles) async {
    bool matches(StudysetListState state) =>
        state is StudysetListStateLoaded &&
        state.studysets.map((studyset) => studyset.content.title).join('|') ==
            titles.join('|') &&
        state.studysets.every(
          (studyset) => state.progress.containsKey(studyset.id),
        );
    if (matches(bloc.state)) {
      return bloc.state as StudysetListStateLoaded;
    }
    return await bloc.stream.firstWhere(matches) as StudysetListStateLoaded;
  }

  CardContent newCard() => CardContent(
    front: RichContent.empty(),
    back: RichContent.empty(),
  );

  test("lists the studysets, each with its cards' progress", () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final german = await studysets.create(StudysetContent.titled('German'));
    await cards.create(japanese, newCard());

    start();
    // German changed last: it was created after Japanese.
    final state = await listing(['German', 'Japanese']);

    expect(state.progress, {
      japanese: const StudyProgress(cards: 1, due: 1, reviewsDue: 0, mature: 0),
      german: const StudyProgress(cards: 0, due: 0, reviewsDue: 0, mature: 0),
    });
  });

  test("counts a studyset's new cards as its study options let it start "
      "them, and others' as the person's settings do", () async {
    final japanese = await studysets.create(
      StudysetContent.titled(
        'Japanese',
      ).withStudyOptions(const StudysetStudyOptions(newPerDay: 2)),
    );
    final german = await studysets.create(StudysetContent.titled('German'));
    for (var i = 0; i < 4; i++) {
      await cards.create(japanese, newCard());
      await cards.create(german, newCard());
    }
    await settings.update(
      (current) => current.withStudy(current.study.copyWith(newPerDay: 3)),
    );

    start();
    final state = await listing(['German', 'Japanese']);

    expect(state.progress[japanese]?.due, 2);
    expect(state.progress[german]?.due, 3);
  });

  test('counts a card written by hand as due on its written schedule, as a '
      'session studies it', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kanji = await cards.create(
      japanese,
      CardContent(
        type: CardType.character,
        front: RichContent.plain('猫'),
        back: RichContent.empty(),
        meanings: const ['cat'],
      ),
    );
    // Recalled easily front to back just now: not due that way for days;
    // never written by hand.
    await reviews.record(
      cardId: kanji,
      rating: Rating.easy,
      reviewedAt: clock.now(),
      duration: const Duration(seconds: 3),
    );

    start();
    expect((await listing(['Japanese'])).progress[japanese]?.due, 0);
    await bloc.close();

    await settings.update(
      (current) => current.withStudy(current.study.copyWith(writeByHand: true)),
    );
    start();
    // Worked out again as the settings change.
    await until(
      () async => switch (bloc.state) {
        StudysetListStateLoaded(:final progress) =>
          progress[japanese]?.due == 1,
        _ => false,
      },
    );
  });

  test('leaves a card buried today out of what is due', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final buried = await cards.create(japanese, newCard());
    await cards.create(japanese, newCard());
    await cards.bury(buried, clock.now());

    start();
    final state = await listing(['Japanese']);

    expect(state.progress[japanese]?.cards, 2);
    expect(state.progress[japanese]?.due, 1);
  });

  test("counts what is inside a studyset, but for archived studysets' "
      'cards, which rest', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kana = await studysets.create(
      StudysetContent.titled('Kana'),
      parentId: japanese,
    );
    final kanji = await studysets.create(
      StudysetContent.titled('Kanji'),
      parentId: japanese,
    );
    await studysets.archive(kanji);
    await cards.create(japanese, newCard());
    await cards.create(kana, newCard());
    await cards.create(kanji, newCard());

    start();
    final state = await listing(['Japanese']);

    expect(
      state.progress[japanese],
      const StudyProgress(cards: 2, due: 2, reviewsDue: 0, mature: 0),
    );
  });

  test('lists the starred studysets first', () async {
    await studysets.create(StudysetContent.titled('Japanese'));
    final german = await studysets.create(StudysetContent.titled('German'));
    await studysets.star(german);

    start();

    await listing(['German', 'Japanese']);
  });

  test(
    'lists the most recently changed first, a favourite too (the '
    "developer's, 17 Nov 2026)",
    () async {
      DateTime at(int hour) => DateTime.utc(2026, 10, 1, hour);
      gateway
        ..receiveRemoteChange(
          'old',
          encodeStudysetPayload(StudysetContent.titled('Old')),
        )
        ..receiveRemoteChange(
          'earlier',
          encodeStudysetPayload(StudysetContent.titled('Earlier')),
          updatedAt: at(8),
        )
        ..receiveRemoteChange(
          'starred',
          encodeStudysetPayload(StudysetContent.titled('Starred')),
          starredAt: at(7),
          updatedAt: at(7),
        )
        ..receiveRemoteChange(
          'later',
          encodeStudysetPayload(StudysetContent.titled('Later')),
          updatedAt: at(9),
        );

      start();

      await listing(['Later', 'Earlier', 'Starred', 'Old']);
    },
  );

  test('lists only the top level', () async {
    await studysets.create(StudysetContent.titled('Japanese'));
    gateway.receiveRemoteChange(
      'kana',
      encodeStudysetPayload(StudysetContent.titled('Kana')),
      parentId: 'studyset-1',
    );

    start();

    await listing(['Japanese']);
  });

  test('follows what is created, and the progress as cards change', () async {
    start();
    await listing([]);

    bloc.add(
      StudysetListEventCreateRequested(StudysetContent.titled('Japanese')),
    );
    final created = await listing(['Japanese']);
    final id = created.studysets.single.id;
    expect(created.progress[id]?.cards, 0);

    await cards.create(id, newCard());

    await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded && state.progress[id]?.cards == 1,
    );
  });

  test('counts the notes of a studyset with what is inside it, as notes '
      'change', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kana = await studysets.create(
      StudysetContent.titled('Kana'),
      parentId: japanese,
    );
    await notes.create(japanese, NoteContent(body: RichContent.empty()));
    start();
    final listed = await listing(['Japanese']);
    expect(listed.progress[japanese]?.notes, 1);

    await notes.create(kana, NoteContent(body: RichContent.empty()));

    await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded &&
          state.progress[japanese]?.notes == 2,
    );
  });

  test('counts the files of a studyset with what is inside it, as they '
      'change', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kana = await studysets.create(
      StudysetContent.titled('Kana'),
      parentId: japanese,
    );
    ByteData pdf(String title) => encodePdfSourcePayload(
      PdfSourceContent(title: title, fileName: '$title.pdf', assetId: 'a'),
    );
    pdfGateway.receiveRemote(
      id: 'pdf-1',
      studysetId: japanese,
      payload: pdf('Genki'),
    );
    start();
    expect((await listing(['Japanese'])).progress[japanese]?.files, 1);

    pdfGateway.receiveRemote(
      id: 'pdf-2',
      studysetId: kana,
      payload: pdf('Kana'),
    );

    await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded &&
          state.progress[japanese]?.files == 2,
    );
  });

  test('counts the paths of a studyset with what is inside it, as paths '
      'change', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kana = await studysets.create(
      StudysetContent.titled('Kana'),
      parentId: japanese,
    );
    start();
    await listing(['Japanese']);

    await paths.createPath(kana, LearningPathContent.titled('Hiragana'));
    await paths.createPath(japanese, LearningPathContent.titled('Particles'));

    await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded &&
          state.progress[japanese]?.paths == 2,
    );
  });

  test("changes a studyset's content", () async {
    final id = await studysets.create(StudysetContent.titled('Japanese'));
    start();
    await listing(['Japanese']);

    bloc.add(
      StudysetListEventContentChanged(id, StudysetContent.titled('日本語')),
    );

    await listing(['日本語']);
  });

  test('says so when the studysets cannot be read, then recovers', () async {
    gateway.failReads = Exception('Disk unavailable');
    start();

    await expectLater(bloc.stream, emits(const StudysetListStateFailed()));
    gateway.failReads = null;
    await studysets.create(StudysetContent.titled('Japanese'));

    await listing(['Japanese']);
  });

  test('stars a studyset and takes the star away', () async {
    await studysets.create(StudysetContent.titled('Japanese'));
    start();
    final studyset = (await listing(['Japanese'])).studysets.single;

    bloc.add(StudysetListEventStarToggled(studyset));
    final starred = await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded && state.studysets.single.isStarred,
    );

    bloc.add(
      StudysetListEventStarToggled(
        (starred as StudysetListStateLoaded).studysets.single,
      ),
    );
    await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded && !state.studysets.single.isStarred,
    );
  });

  test('archives a studyset and takes it out again', () async {
    final id = await studysets.create(StudysetContent.titled('Japanese'));
    start();
    await listing(['Japanese']);

    bloc.add(StudysetListEventArchiveRequested(id));
    await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded && state.studysets.single.isArchived,
    );
    bloc.add(StudysetListEventUnarchiveRequested(id));

    await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded &&
          !state.studysets.single.isArchived,
    );
  });

  test('a deleted studyset leaves the list for Recently deleted, and '
      'comes back restored', () async {
    final id = await studysets.create(StudysetContent.titled('Japanese'));
    start();
    await listing(['Japanese']);

    await studysets.markDeleted(id);
    final waiting = await bloc.stream.firstWhere(
      (state) =>
          state is StudysetListStateLoaded &&
          state.studysets.isEmpty &&
          state.deleted.isNotEmpty,
    );
    expect(
      (waiting as StudysetListStateLoaded).deleted.single.content.title,
      'Japanese',
    );

    bloc.add(StudysetListEventRestoreRequested(id));
    await listing(['Japanese']);
    expect(
      bloc.state,
      isA<StudysetListStateLoaded>().having(
        (state) => state.deleted,
        'deleted',
        isEmpty,
      ),
    );
    expect(gateway.deleted, isEmpty);
  });

  group('inside a studyset', () {
    test('lists its children in their order, each with its progress, and '
        "works out the studyset's own", () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      final kanji = await studysets.create(
        StudysetContent.titled('Kanji'),
        parentId: japanese,
      );
      final kana = await studysets.create(
        StudysetContent.titled('Kana'),
        parentId: japanese,
      );
      await studysets.reorder(kana, toIndex: 0);
      await cards.create(japanese, newCard());
      await cards.create(kana, newCard());

      start(parentId: japanese);
      final state = await listing(['Kana', 'Kanji']);

      expect(state.progress, {
        kana: const StudyProgress(cards: 1, due: 1, reviewsDue: 0, mature: 0),
        kanji: const StudyProgress(cards: 0, due: 0, reviewsDue: 0, mature: 0),
        japanese: const StudyProgress(
          cards: 2,
          due: 2,
          reviewsDue: 0,
          mature: 0,
        ),
      });
      expect(state.studysets.map((studyset) => studyset.id), [kana, kanji]);
    });

    test('moves a studyset somewhere else', () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      final kana = await studysets.create(
        StudysetContent.titled('Kana'),
        parentId: japanese,
      );
      start(parentId: japanese);
      await listing(['Kana']);

      bloc.add(StudysetListEventMoveRequested(kana, parentId: null));

      await listing([]);
      expect(topLevel(await studysets.all()), hasLength(2));
    });

    test('creates studysets inside it and reorders them', () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      start(parentId: japanese);
      await listing([]);

      bloc
        ..add(StudysetListEventCreateRequested(StudysetContent.titled('Kana')))
        ..add(
          StudysetListEventCreateRequested(StudysetContent.titled('Kanji')),
        );
      final created = await listing(['Kana', 'Kanji']);
      bloc.add(
        StudysetListEventReorderRequested(
          created.studysets.last.id,
          toIndex: 0,
        ),
      );

      await listing(['Kanji', 'Kana']);
    });
  });

  test('resetting starts the progress of a studyset and what is inside it '
      'afresh; an undo takes it back', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kanji = await studysets.create(
      StudysetContent.titled('Kanji'),
      parentId: japanese,
    );
    for (final studyset in [japanese, kanji]) {
      final id = await cards.create(studyset, newCard());
      await reviews.record(
        cardId: id,
        rating: Rating.easy,
        reviewedAt: DateTime.now().toUtc(),
        duration: Duration.zero,
      );
    }
    start();
    Future<int> dueIn(String id) async => (await bloc.stream.firstWhere(
      (s) => s is StudysetListStateLoaded && s.progress.containsKey(id),
    ) as StudysetListStateLoaded).progress[id]!.due;
    await listing(['Japanese']);

    bloc.add(StudysetListEventResetRequested(japanese));
    expect(await dueIn(japanese), 2);

    bloc.add(const StudysetListEventResetUndone());
    expect(await dueIn(japanese), 0);
  });

  test('resetting starts reading the PDFs and the learning paths afresh '
      'too, as chosen, and says what has progress; an undo takes all of '
      'it back', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    await cards.create(japanese, newCard());
    pdfGateway.receiveRemote(
      id: 'pdf-1',
      studysetId: japanese,
      payload: encodePdfSourcePayload(
        const PdfSourceContent(
          title: 'Genki',
          fileName: 'Genki.pdf',
          assetId: 'a',
        ),
      ),
    );
    await pdfs.reached('pdf-1', 12);
    final path = await paths.createPath(
      japanese,
      LearningPathContent.titled('Kana'),
    );
    final step = await paths.createStep(
      path,
      StepKind.info,
      StepContent.empty(StepKind.info),
    );
    await pathProgress.record(step.stepId, AnswerOutcome.continued);
    start();
    await listing(['Japanese']);

    expect(await bloc.progressParts(japanese), (cards: 1, pdfs: 1, paths: 1));

    bloc.add(
      StudysetListEventResetRequested(japanese, cards: false, pdfs: true),
    );
    await until(() async => (await pdfs.furthestPages())['pdf-1'] == null);
    expect(await bloc.progressParts(japanese), (cards: 1, pdfs: 0, paths: 1));

    bloc.add(const StudysetListEventResetUndone());
    await until(() async => (await pdfs.furthestPages())['pdf-1'] == 12);

    bloc.add(
      StudysetListEventResetRequested(japanese, cards: false, paths: true),
    );
    await until(
      () async => (await bloc.progressParts(japanese)).paths == 0,
    );
    expect((await pdfs.furthestPages())['pdf-1'], 12);
    bloc.add(const StudysetListEventResetUndone());
    await until(
      () async => (await bloc.progressParts(japanese)).paths == 1,
    );
  });
}
