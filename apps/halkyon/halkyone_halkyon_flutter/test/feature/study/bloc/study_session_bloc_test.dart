import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/bloc/study_session_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/round_order.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

import '../../../support/eventually.dart';
import '../../../support/fake_review_gateway.dart';
import '../../../support/fake_settings_gateway.dart';

RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

CardContent card(String front) =>
    CardContent(front: text(front), back: text('$front back'));

void main() {
  late FakeStudysetGateway studysetGateway;
  late StudysetRepository studysets;
  late CardRepository cards;
  late CardDeletions deletions;
  late FakeReviewGateway reviewGateway;
  late ReviewRepository reviews;
  late TagRepository tags;
  late LearningPathRepository paths;
  late SettingsRepository settings;
  late DateTime now;

  setUp(() {
    studysetGateway = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    studysets = StudysetRepository(studysetGateway);
    cards = CardRepository(FakeCardGateway());
    deletions = CardDeletions(cards, undoWindow: Duration.zero);
    reviewGateway = FakeReviewGateway();
    reviews = ReviewRepository(reviewGateway);
    tags = TagRepository(FakeTagGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    settings = SettingsRepository(FakeSettingsGateway());
    now = DateTime.utc(2026, 10, 5, 9);
  });
  tearDown(() async {
    await deletions.dispose();
    await studysets.dispose();
    await cards.dispose();
    await tags.dispose();
    await paths.dispose();
    await settings.dispose();
  });

  /// A study session of the studyset `japanese`.
  StudySessionBloc session() => StudySessionBloc(
    studysets,
    cards,
    deletions,
    reviews,
    tags,
    paths,
    settings,
    'japanese',
    random: math.Random(1),
  )..add(const StudySessionEventStarted());

  Future<void> study(StudyOptions options) =>
      settings.update((s) => s.withStudy(options));

  /// The next state (or the current one) [test] holds for.
  Future<StudySessionState> until(
    StudySessionBloc bloc,
    bool Function(StudySessionState) test,
  ) => test(bloc.state)
      ? Future.value(bloc.state)
      : bloc.stream.firstWhere(test);

  /// The next card shown with [front].
  Future<StudySessionStateShowing> showing(
    StudySessionBloc bloc,
    String front,
  ) async => await until(
    bloc,
    (s) => s is StudySessionStateShowing && s.card.content.front == text(front),
  ) as StudySessionStateShowing;

  /// The card on screen again, after it was rated [rating].
  Future<void> back(StudySessionBloc bloc, Rating rating) => until(
    bloc,
    (s) =>
        s is StudySessionStateShowing &&
        s.pills.any(
          (pill) => pill.state == PillState.active && pill.rating == rating,
        ),
  );

  /// Shows the answer and rates the card on screen.
  void rate(StudySessionBloc bloc, Rating rating) => bloc
    ..add(const StudySessionEventAnswerShown())
    ..add(StudySessionEventRated(rating));

  test('shows the due cards one by one, each with when it would come back '
      'after each rating; a rating records how long answering took', () async {
    await cards.create('japanese', card('猫'));
    await cards.create('japanese', card('犬'));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      final neko = await showing(bloc, '猫');
      expect(neko.pills.map((pill) => pill.state), [
        PillState.active,
        PillState.pending,
      ]);
      expect(neko.answerShown, isFalse);
      expect(neko.nextDue.keys, Rating.values);

      now = now.add(const Duration(seconds: 7));
      bloc.add(const StudySessionEventRated(Rating.easy));
      await showing(bloc, '犬');
    });

    final review = reviewGateway.rows.single;
    expect(review.durationMs, 7000);
    expect(review.mode, 'review');
  });

  test('tapping the card shows the answer, and hides it again', () async {
    await cards.create('japanese', card('猫'));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      await showing(bloc, '猫');

      bloc.add(const StudySessionEventAnswerToggled());
      await until(bloc, (s) => s is StudySessionStateShowing && s.answerShown);
      bloc.add(const StudySessionEventAnswerToggled());
      final hidden = await until(
        bloc,
        (s) => s is StudySessionStateShowing && !s.answerShown,
      ) as StudySessionStateShowing;
      expect(hidden.nextDue.keys, Rating.values);
    });
  });

  group('The card on screen', () {
    test('shows its tags and its studyset, and takes new tags', () async {
      final verb = await tags.create('verb');
      final id = await cards.create('japanese', card('食べる'));
      await tags.setTagsOf(id, {verb});

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final shown = await showing(bloc, '食べる');
        expect(shown.tags.map((tag) => tag.name), ['verb']);
        expect(shown.studysetId, 'japanese');

        bloc.add(const StudySessionEventTagsChanged({}));
        await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.tags.isEmpty,
        );
      });

      expect((await tags.read()).of(id), isEmpty);
    });

    test('deleted, leaves the round and every list at once, and goes for '
        'good once the session ends', () async {
      final id = await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        await showing(bloc, '猫');

        bloc.add(const StudySessionEventCardDeleted());
        expect((await showing(bloc, '犬')).pills, hasLength(1));
        expect(deletions.pending, {id});
        // Past the time to undo a deletion elsewhere, it still waits.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(await cards.cardsOf('japanese'), hasLength(2));

        await bloc.close();
      });
      await eventually(() => deletions.pending.isEmpty);

      expect(
        (await cards.cardsOf('japanese')).map((each) => each.content.front),
        [text('犬')],
      );
    });

    test(
      'buried, leaves the round for the day, and comes back with Undo',
      () async {
        final id = await cards.create('japanese', card('猫'));
        await cards.create('japanese', card('犬'));

        await withClock(Clock(() => now), () async {
          final bloc = session();
          addTearDown(bloc.close);
          await showing(bloc, '猫');

          bloc.add(const StudySessionEventBuried());
          expect((await showing(bloc, '犬')).pills, hasLength(1));

          bloc.add(StudySessionEventUnburied(id));
          await until(
            bloc,
            (s) => s is StudySessionStateShowing && s.pills.length == 2,
          );

          bloc.add(const StudySessionEventBuried());
          await until(
            bloc,
            (s) => s is StudySessionStateShowing && s.pills.length == 1,
          );
          final later = session();
          addTearDown(later.close);
          // Another session the same day leaves it out.
          expect(
            (await until(
              later,
              (s) => s is StudySessionStateShowing,
            ) as StudySessionStateShowing).pills,
            hasLength(1),
          );
        });
      },
    );

    test('reported, keeps the report and stays to be studied', () async {
      await cards.create('japanese', card('猫'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');

        final report = CardReport(
          category: ReportCategory.content,
          note: 'Wrong animal',
          at: now,
        );
        bloc.add(StudySessionEventReported(report));
        await until(
          bloc,
          (s) =>
              s is StudySessionStateShowing && s.card.content.report == report,
        );
      });

      expect(
        (await cards.cardsOf('japanese')).single.content.report?.note,
        'Wrong animal',
      );
    });

    test('edited elsewhere, shows as it was saved', () async {
      final id = await cards.create('japanese', card('猫'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final shown = await showing(bloc, '猫');

        await cards.saveEdit(id, card('ねこ'), basedOn: shown.card.heads);
        bloc.add(const StudySessionEventCardEdited());
        await showing(bloc, 'ねこ');
      });
    });
  });

  test(
    "locked, the session shows it, and the time locked doesn't count",
    () async {
      await cards.create('japanese', card('猫'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        now = now.add(const Duration(seconds: 10));

        bloc.add(const StudySessionEventLockToggled());
        await until(bloc, (s) => s is StudySessionStateShowing && s.locked);
        now = now.add(const Duration(minutes: 5));
        bloc.add(const StudySessionEventLockToggled());
        await until(bloc, (s) => s is StudySessionStateShowing && !s.locked);

        now = now.add(const Duration(seconds: 5));
        bloc.add(const StudySessionEventRated(Rating.easy));
        final done = await until(
          bloc,
          (s) => s is StudySessionStateRoundDone,
        ) as StudySessionStateRoundDone;
        expect(done.duration, const Duration(seconds: 15));
      });
    },
  );

  group('Undoing', () {
    test('takes back the last rating: its review goes, and the card shows '
        'again as it did', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        expect((await showing(bloc, '猫')).canUndo, isFalse);
        bloc.add(const StudySessionEventRated(Rating.easy));
        final dog = await showing(bloc, '犬');
        expect(dog.canUndo, isTrue);
        expect(reviewGateway.rows, hasLength(1));

        bloc.add(const StudySessionEventUndone());
        final neko = await showing(bloc, '猫');
        expect(neko.pills.map((pill) => pill.state), [
          PillState.active,
          PillState.pending,
        ]);
        expect(neko.canUndo, isFalse);
      });

      expect(reviewGateway.rows, isEmpty);
    });

    test('goes back one rating at a time', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));
      await cards.create('japanese', card('鳥'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        now = now.add(const Duration(seconds: 1));
        bloc.add(const StudySessionEventRated(Rating.easy));
        await showing(bloc, '犬');
        now = now.add(const Duration(seconds: 1));
        bloc.add(const StudySessionEventRated(Rating.easy));
        await showing(bloc, '鳥');

        bloc.add(const StudySessionEventUndone());
        expect((await showing(bloc, '犬')).canUndo, isTrue);
        bloc.add(const StudySessionEventUndone());
        await showing(bloc, '猫');
      });

      expect(reviewGateway.rows, isEmpty);
    });

    test('takes back burials and deletions as well, last first, each card '
        'showing again where it was', () async {
      for (final front in ['猫', '犬', '鳥', '魚']) {
        await cards.create('japanese', card(front));
      }

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        bloc.add(const StudySessionEventRated(Rating.easy));
        await showing(bloc, '犬');
        bloc.add(const StudySessionEventBuried());
        await showing(bloc, '鳥');
        bloc.add(const StudySessionEventCardDeleted());
        expect((await showing(bloc, '魚')).pills, hasLength(2));

        bloc.add(const StudySessionEventUndone());
        expect((await showing(bloc, '鳥')).pills, hasLength(3));
        expect(deletions.pending, isEmpty);
        bloc.add(const StudySessionEventUndone());
        expect((await showing(bloc, '犬')).pills, hasLength(4));
        expect(
          [for (final each in await cards.cardsOf('japanese')) each.buriedAt],
          everyElement(isNull),
        );
        bloc.add(const StudySessionEventUndone());
        expect((await showing(bloc, '猫')).canUndo, isFalse);
        await bloc.close();
      });
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(reviewGateway.rows, isEmpty);
      expect(await cards.cardsOf('japanese'), hasLength(4));
    });

    test('reaches past the end of a round', () async {
      await cards.create('japanese', card('猫'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        bloc.add(const StudySessionEventRated(Rating.easy));
        final done = await until(
          bloc,
          (s) => s is StudySessionStateRoundDone,
        ) as StudySessionStateRoundDone;
        expect(done.canUndo, isTrue);

        bloc.add(const StudySessionEventUndone());
        expect((await showing(bloc, '猫')).pills.single.rating, isNull);
      });

      expect(reviewGateway.rows, isEmpty);
    });

    test('brings a card deleted in an earlier round into the round under '
        'way', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        bloc.add(const StudySessionEventCardDeleted());
        await showing(bloc, '犬');

        bloc.add(const StudySessionEventSettingsChanged());
        await until(bloc, (s) => s is StudySessionStateLoading);
        final dog = await showing(bloc, '犬');
        expect(dog.pills, hasLength(1));
        expect(dog.canUndo, isTrue);

        bloc.add(const StudySessionEventUndone());
        expect((await showing(bloc, '猫')).pills, hasLength(2));
      });

      expect(deletions.pending, isEmpty);
    });

    test("Undo on a step's message takes back that step alone, the card on "
        'screen staying', () async {
      final id = await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));
      await cards.create('japanese', card('鳥'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        bloc.add(const StudySessionEventCardDeleted());
        await showing(bloc, '犬');
        bloc.add(const StudySessionEventRated(Rating.easy));
        await showing(bloc, '鳥');

        bloc.add(StudySessionEventDeleteUndone(id));
        final bird = await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.pills.length == 3,
        ) as StudySessionStateShowing;
        expect(bird.card.content.front, text('鳥'));
        expect(deletions.pending, isEmpty);

        bloc.add(const StudySessionEventUndone());
        expect((await showing(bloc, '犬')).canUndo, isFalse);
      });
    });
  });

  group('When something fails', () {
    test("a session that can't be read says so, and starts again on "
        'Retry', () async {
      await cards.create('japanese', card('猫'));
      studysetGateway.failReads = Exception('disk');

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await until(bloc, (s) => s is StudySessionStateFailed);

        studysetGateway.failReads = null;
        bloc.add(const StudySessionEventRetried());
        await showing(bloc, '猫');
      });
    });

    test("a rating that can't be kept says so, and the card stays to be "
        'rated again', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        reviewGateway.failWrites = Exception('disk');

        bloc.add(const StudySessionEventRated(Rating.easy));
        final failed = await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.ratingFailed,
        ) as StudySessionStateShowing;
        expect(failed.card.content.front, text('猫'));

        reviewGateway.failWrites = null;
        bloc.add(const StudySessionEventRated(Rating.easy));
        expect((await showing(bloc, '犬')).ratingFailed, isFalse);
      });
    });

    test('a rating shows the next card at once, before it is kept', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        final hold = reviewGateway.holdWrites = Completer<void>();

        bloc.add(const StudySessionEventRated(Rating.easy));
        final dog = await showing(bloc, '犬');
        expect(reviewGateway.rows, isEmpty, reason: 'not kept yet');
        expect(dog.canUndo, isTrue);

        hold.complete();
        await eventually(() => reviewGateway.rows.length == 1);
        expect(reviewGateway.rows.single.rating, Rating.easy.value);
      });
    });

    test("a rating that can't be kept once the next card shows brings "
        'the card back, saying so, with nothing to undo', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        final hold = reviewGateway.holdWrites = Completer<void>();
        reviewGateway.failWrites = Exception('disk');

        bloc.add(const StudySessionEventRated(Rating.easy));
        await showing(bloc, '犬');
        hold.complete();

        final failed = await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.ratingFailed,
        ) as StudySessionStateShowing;
        expect(failed.card.content.front, text('猫'));
        expect(failed.canUndo, isFalse);
        expect(failed.pills.map((pill) => pill.state), [
          PillState.active,
          PillState.pending,
        ]);

        reviewGateway
          ..holdWrites = null
          ..failWrites = null;
        bloc.add(const StudySessionEventRated(Rating.easy));
        expect((await showing(bloc, '犬')).ratingFailed, isFalse);
        await eventually(() => reviewGateway.rows.length == 1);
      });
    });

    test('Undo while a rating is still being kept takes it back once it '
        'is', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await showing(bloc, '猫');
        final hold = reviewGateway.holdWrites = Completer<void>();

        bloc.add(const StudySessionEventRated(Rating.easy));
        await showing(bloc, '犬');
        bloc.add(const StudySessionEventUndone());
        hold.complete();

        final neko = await showing(bloc, '猫');
        expect(neko.ratingFailed, isFalse);
        await pumpEventQueue();
        expect(reviewGateway.rows, isEmpty);
        expect(bloc.state, isA<StudySessionStateShowing>());
        expect(
          (bloc.state as StudySessionStateShowing).card.content.front,
          text('猫'),
        );
      });
    });
  });

  test('a round holds at most the cards per round', () async {
    for (var i = 0; i < 8; i++) {
      await cards.create('japanese', card('card $i'));
    }
    await study(const StudyOptions(cardsPerRound: 5));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);

      expect((await showing(bloc, 'card 0')).pills, hasLength(5));
    });
  });

  test("the studyset's own study options limit the new cards it starts, "
      "over the settings' ones", () async {
    for (var i = 0; i < 8; i++) {
      await cards.create('japanese', card('card $i'));
    }
    await study(const StudyOptions(newPerDay: 5));
    await studysets.updateContent(
      'japanese',
      StudysetContent.titled(
        'Japanese',
      ).withStudyOptions(const StudysetStudyOptions(newPerDay: 3)),
    );

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);

      expect((await showing(bloc, 'card 0')).pills, hasLength(3));
    });
  });

  test('a card rated Bad comes again 4 cards on, its pill moving with it; '
      'one due again within the day goes to the end; one a day or more away '
      'is done, its pill among those done', () async {
    for (final front in ['a', 'b', 'c', 'd', 'e', 'f']) {
      await cards.create('japanese', card(front));
    }

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      final a = await showing(bloc, 'a');
      expect(a.comesBack[Rating.again], const ComesBackIn(4));
      expect(a.comesBack[Rating.good], const ComesBackAtEnd());
      // Perfect has a new card due in days: the round is done with it.
      expect(a.comesBack.containsKey(Rating.easy), isFalse);

      rate(bloc, Rating.again);
      final b = await showing(bloc, 'b');
      expect(b.pills.map((pill) => pill.state), [
        PillState.active,
        PillState.pending,
        PillState.pending,
        PillState.pending,
        PillState.again,
        PillState.pending,
      ]);

      rate(bloc, Rating.good);
      final c = await showing(bloc, 'c');
      expect(c.pills.map((pill) => pill.state), [
        PillState.active,
        PillState.pending,
        PillState.pending,
        PillState.again,
        PillState.pending,
        PillState.again,
      ]);

      rate(bloc, Rating.easy);
      final d = await showing(bloc, 'd');
      expect(d.pills.map((pill) => pill.state), [
        PillState.done,
        PillState.active,
        PillState.pending,
        PillState.again,
        PillState.pending,
        PillState.again,
      ]);
      expect(d.pills.first.rating, Rating.easy);
    });
  });

  test('a card a day or more away is done for the round; one rated Bad '
      'comes back in it, at once when it is the last', () async {
    await cards.create('japanese', card('猫'));
    await cards.create('japanese', card('犬'));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      await showing(bloc, '猫');
      rate(bloc, Rating.again);
      final dog = await showing(bloc, '犬');
      expect(dog.pills.last.state, PillState.again);
      rate(bloc, Rating.easy);

      final again = await showing(bloc, '猫');
      expect(again.pills.first.state, PillState.done);
      expect(again.comesBack[Rating.again], const ComesBackNow());
      rate(bloc, Rating.easy);

      final done = await until(
        bloc,
        (s) => s is StudySessionStateRoundDone,
      ) as StudySessionStateRoundDone;
      expect(done.tally[Rating.easy], 2);
      expect(done.tally[Rating.again], 0);
      expect(done.more, isFalse);
      // Two cards done, of the two due; Bad, Perfect, Perfect.
      expect(done.reviewed, 2);
      expect(done.total, 2);
      expect(done.accuracy, closeTo(2 / 3, 0.001));
    });
  });

  test('a round done with more due goes on with the next', () async {
    for (var i = 0; i < 6; i++) {
      await cards.create('japanese', card('card $i'));
    }
    await study(const StudyOptions(cardsPerRound: 5));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      for (var i = 0; i < 5; i++) {
        await showing(bloc, 'card $i');
        rate(bloc, Rating.easy);
      }
      final done = await until(
        bloc,
        (s) => s is StudySessionStateRoundDone,
      ) as StudySessionStateRoundDone;
      expect(done.more, isTrue);

      expect(done.reviewed, 5);
      expect(done.total, 6);

      bloc.add(const StudySessionEventContinued());
      expect((await showing(bloc, 'card 5')).pills, hasLength(1));
    });
  });

  test('the end of a round says how the whole session went: the cards done '
      'of those due, how well, and how long it took', () async {
    for (var i = 0; i < 6; i++) {
      await cards.create('japanese', card('card $i'));
    }
    await study(const StudyOptions(cardsPerRound: 5));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      for (var i = 0; i < 4; i++) {
        await showing(bloc, 'card $i');
        now = now.add(const Duration(seconds: 10));
        bloc.add(const StudySessionEventRated(Rating.easy));
      }
      await showing(bloc, 'card 4');
      now = now.add(const Duration(seconds: 35));
      bloc.add(const StudySessionEventRated(Rating.again));
      // Bad keeps it in its learning steps: it comes back early.
      await back(bloc, Rating.again);
      bloc.add(const StudySessionEventRated(Rating.easy));
      final first = await until(
        bloc,
        (s) => s is StudySessionStateRoundDone,
      ) as StudySessionStateRoundDone;
      expect(first.reviewed, 5);
      expect(first.total, 6);
      expect(first.accuracy, closeTo(5 / 6, 0.001));
      expect(first.duration, const Duration(seconds: 75));

      bloc.add(const StudySessionEventContinued());
      await showing(bloc, 'card 5');
      now = now.add(const Duration(seconds: 15));
      bloc.add(const StudySessionEventRated(Rating.again));
      await back(bloc, Rating.again);
      bloc.add(const StudySessionEventRated(Rating.easy));
      final second = await until(
        bloc,
        (s) => s is StudySessionStateRoundDone,
      ) as StudySessionStateRoundDone;
      expect(second.reviewed, 6);
      expect(second.total, 6);
      expect(second.accuracy, closeTo(6 / 8, 0.001));
      expect(second.duration, const Duration(seconds: 90));
    });
  });

  // The developer's list of 17 Dec 2026: going on past the day's limits,
  // for the session alone, as Anki's custom study.
  test(
    "past the day's new cards, the round's end offers more, which come "
    "marked as past the limit, the studyset's options as they were",
    () async {
      for (var i = 0; i < 8; i++) {
        await cards.create('japanese', card('card $i'));
      }
      await study(const StudyOptions(newPerDay: 3, cardsPerRound: 10));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        for (var i = 0; i < 3; i++) {
          await showing(bloc, 'card $i');
          rate(bloc, Rating.easy);
        }
        final done = await until(
          bloc,
          (s) => s is StudySessionStateRoundDone,
        ) as StudySessionStateRoundDone;
        expect(done.more, isFalse);
        expect(done.moreNew, 5);
        expect(done.ahead, 0);

        bloc.add(const StudySessionEventMoreNewChosen());
        final shown = await showing(bloc, 'card 3');
        expect(shown.pills, hasLength(5));
        expect(shown.pills.every((pill) => pill.extra), isTrue);
        expect((await settings.read()).study.newPerDay, 3);
      });
    },
  );

  // The developer's, 18 Dec 2026: a round's worth at a time, offered
  // again after each round.
  test("past the limits, new cards come a round's worth at a time, offered "
      'again once that round is done', () async {
    for (var i = 0; i < 12; i++) {
      await cards.create('japanese', card('card $i'));
    }
    // The smallest round there is.
    await study(const StudyOptions(newPerDay: 1, cardsPerRound: 5));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      await showing(bloc, 'card 0');
      rate(bloc, Rating.easy);
      final first = await until(
        bloc,
        (s) => s is StudySessionStateRoundDone,
      ) as StudySessionStateRoundDone;
      expect(first.moreNew, 5);

      bloc.add(const StudySessionEventMoreNewChosen());
      for (final front in ['card 1', 'card 2', 'card 3', 'card 4', 'card 5']) {
        await showing(bloc, front);
        rate(bloc, Rating.easy);
      }
      final second = await until(
        bloc,
        (s) => s is StudySessionStateRoundDone && s.reviewed == 6,
      ) as StudySessionStateRoundDone;
      expect(second.more, isFalse, reason: 'it asks again');
      expect(second.moreNew, 5, reason: '6 left, a round of them');
    });
  });

  test('with nothing due, it offers the cards due by the end of tomorrow, '
      'which come now', () async {
    await cards.create('japanese', card('猫'));
    final neko = (await cards.cardsOf('japanese')).single;
    await reviews.record(
      cardId: neko.id,
      rating: Rating.good,
      reviewedAt: now,
      duration: Duration.zero,
    );
    final due = (await reviews.schedulesOf([neko.id]))[neko.id]!.due!;
    now = due.subtract(const Duration(hours: 1));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);

      final nothing = await until(
        bloc,
        (s) => s is StudySessionStateNothing,
      ) as StudySessionStateNothing;
      expect(nothing.ahead, 1);
      expect(nothing.moreNew, 0);

      bloc.add(const StudySessionEventReviewAheadChosen());
      final shown = await showing(bloc, '猫');
      expect(shown.pills.single.extra, isTrue);
    });
  });

  test('nothing to study says when the next card is due', () async {
    await cards.create('japanese', card('猫'));
    final neko = (await cards.cardsOf('japanese')).single;
    await reviews.record(
      cardId: neko.id,
      rating: Rating.easy,
      reviewedAt: now,
      duration: Duration.zero,
    );

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);

      final nothing = await until(
        bloc,
        (s) => s is StudySessionStateNothing,
      ) as StudySessionStateNothing;
      expect(nothing.next!.isAfter(now.add(const Duration(days: 1))), isTrue);
      expect(nothing.backFirst, isFalse);
    });
  });

  test('with vocabulary quizzed, a word comes as multiple choice, its '
      'wrong answers drawn from the other words', () async {
    CardContent word(String expression, String meaning) => CardContent(
      type: CardType.vocabulary,
      front: text(expression),
      back: RichContent.empty(),
      meanings: [meaning],
    );
    await cards.create('japanese', word('食べる', 'to eat'));
    await cards.create('japanese', word('飲む', 'to drink'));
    await cards.create('japanese', word('見る', 'to see'));
    await study(const StudyOptions(quizVocabulary: true));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      final shown = await showing(bloc, '食べる');

      final quiz = shown.quiz!;
      expect(quiz.type, CardType.multipleChoice);
      expect(quiz.answers, hasLength(3));
      expect(
        quiz.answers.singleWhere((answer) => answer.correct).content,
        RichContent.plain('to eat'),
      );
    });
  });

  group('With the back first', () {
    test('front/back cards ask their back, on their own schedule; a '
        'multiple-choice card asks as ever', () async {
      await cards.create('japanese', card('猫'));
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.multipleChoice,
          front: text('Capital?'),
          back: RichContent.empty(),
          answers: [
            CardAnswer(content: text('Tokyo'), correct: true),
            CardAnswer(content: text('Kyoto')),
          ],
        ),
      );
      await study(const StudyOptions(backFirst: true));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final neko = await showing(bloc, '猫');
        expect(neko.asksBack, isTrue);
        rate(bloc, Rating.easy);
        final question = await showing(bloc, 'Capital?');
        expect(question.asksBack, isFalse);
      });

      expect(reviewGateway.rows.single.mode, 'reverse');
      final id = (await cards.cardsOf('japanese')).first.id;
      expect((await reviews.schedulesOf([id]))[id]!.isNew, isTrue);
    });

    test('turning it turns the card on screen at once, as Vaia does (the '
        "developer's, 17 Nov 2026): no reading in between, the same card, "
        'its back asked anew; the setting is kept', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final neko = await showing(bloc, '猫');
        expect(neko.asksBack, isFalse);
        bloc.add(const StudySessionEventAnswerShown());
        await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.answerShown,
        );
        final states = <StudySessionState>[];
        final listening = bloc.stream.listen(states.add);
        addTearDown(listening.cancel);

        bloc.add(const StudySessionEventBackFirstToggled());

        final turned = await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.asksBack,
        ) as StudySessionStateShowing;
        expect(states.first, same(turned), reason: 'turned at once');
        expect(turned.card.id, neko.card.id);
        expect(turned.backFirst, isTrue);
        expect(turned.answerShown, isFalse, reason: 'a new question');
        expect(turned.nextDue.keys, Rating.values);
        // The rest of the round, read in the background, changes nothing
        // on screen but the round's pills.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(states.whereType<StudySessionStateLoading>(), isEmpty);
        expect(
          [
            for (final state in states)
              if (state case StudySessionStateShowing(:final card)) card.id,
          ],
          everyElement(neko.card.id),
        );
        expect(
          (bloc.state as StudySessionStateShowing).asksBack,
          isTrue,
        );
      });
      expect((await settings.read()).study.backFirst, isTrue);
    });

    test('the card turned is rated on the back-first schedule, as every '
        "card asked back first; the round's rest follows the back-first "
        'schedules', () async {
      await cards.create('japanese', card('猫'));
      final inu = await cards.create('japanese', card('犬'));
      await cards.create('japanese', card('鳥'));
      // 犬 was learnt back first already: not due that way round.
      await reviews.record(
        cardId: inu,
        rating: Rating.easy,
        reviewedAt: now.subtract(const Duration(hours: 1)),
        duration: const Duration(seconds: 3),
        mode: StudyMode.reverse,
      );

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final neko = await showing(bloc, '猫');
        expect(neko.pills, hasLength(3), reason: 'all new front first');

        bloc.add(const StudySessionEventBackFirstToggled());
        await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.asksBack,
        );
        await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.pills.length == 2,
        );

        rate(bloc, Rating.easy);
        final next = await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.card.id != neko.card.id,
        ) as StudySessionStateShowing;
        expect(next.card.content.front, text('鳥'));
        expect(next.asksBack, isTrue);
      });

      final rated = reviewGateway.rows.where((row) => row.cardId != inu);
      expect(rated.single.mode, 'reverse');
    });

    test('turning keeps what the round did: the cards done stay done, a card '
        'rated Bad stays to come with its rating, and Undo still takes the '
        "last rating back (the developer's, 1 Dec 2026: it had started the "
        'round afresh)', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));
      await cards.create('japanese', card('鳥'));
      await cards.create('japanese', card('魚'));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final first = await showing(bloc, '猫');
        rate(bloc, Rating.easy);
        final second = await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.card.id != first.card.id,
        ) as StudySessionStateShowing;
        rate(bloc, Rating.again);
        final third = await until(
          bloc,
          (s) =>
              s is StudySessionStateShowing &&
              s.card.id != first.card.id &&
              s.card.id != second.card.id,
        ) as StudySessionStateShowing;
        expect(third.pills.map((pill) => pill.state).toList(), [
          PillState.done,
          PillState.active,
          PillState.pending,
          PillState.again,
        ]);

        bloc.add(const StudySessionEventBackFirstToggled());
        await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.asksBack,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final turned = bloc.state as StudySessionStateShowing;
        expect(turned.card.id, third.card.id);
        expect(
          turned.pills.where((pill) => pill.state == PillState.done),
          hasLength(1),
          reason: 'the card rated Perfect stays done',
        );
        expect(
          turned.pills.where((pill) => pill.state == PillState.again),
          hasLength(1),
          reason: 'the card rated Bad comes again, its rating kept',
        );
        expect(turned.pills.first.state, PillState.done);
        expect(turned.cramTally[Rating.again], 1);

        bloc.add(const StudySessionEventUndone());
        final back = await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.card.id == second.card.id,
        ) as StudySessionStateShowing;
        expect(
          back.pills.where((pill) => pill.state == PillState.done),
          hasLength(1),
        );
      });
    });

    test(
      'turned twice, the card is asked front first again, and so kept',
      () async {
        await cards.create('japanese', card('猫'));

        await withClock(Clock(() => now), () async {
          final bloc = session();
          addTearDown(bloc.close);
          final neko = await showing(bloc, '猫');

          bloc
            ..add(const StudySessionEventBackFirstToggled())
            ..add(const StudySessionEventBackFirstToggled());
          await until(
            bloc,
            (s) => s is StudySessionStateShowing && s.asksBack,
          );
          final again = await until(
            bloc,
            (s) => s is StudySessionStateShowing && !s.backFirst,
          ) as StudySessionStateShowing;
          expect(again.card.id, neko.card.id);
          expect(again.asksBack, isFalse);
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        expect((await settings.read()).study.backFirst, isFalse);
      },
    );
  });

  group('Writing by hand', () {
    test('characters and words are written, on their own schedule; a '
        'front/back card asks as ever', () async {
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.character,
          front: RichContent.plain('食'),
          back: RichContent.empty(),
          meanings: const ['eat'],
        ),
      );
      await cards.create(
        'japanese',
        // A word is written when there is something to write.
        CardContent(
          type: CardType.vocabulary,
          front: RichContent.plain('食べる'),
          back: RichContent.empty(),
          meanings: const ['to eat'],
        ),
      );
      await cards.create('japanese', card('猫'));
      await study(
        const StudyOptions(
          writeByHand: true,
          quizVocabulary: true,
          backFirst: true,
        ),
      );

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final kanji = await until(
          bloc,
          (s) =>
              s is StudySessionStateShowing &&
              s.card.content.front == RichContent.plain('食'),
        ) as StudySessionStateShowing;
        expect(kanji.writes, isTrue);
        rate(bloc, Rating.good);
        final word = await until(
          bloc,
          (s) =>
              s is StudySessionStateShowing &&
              s.card.content.front == RichContent.plain('食べる'),
        ) as StudySessionStateShowing;
        // Written, neither quizzed nor asked back first.
        expect((word.writes, word.quiz, word.asksBack), (true, null, false));
        rate(bloc, Rating.good);
        final neko = await showing(bloc, '猫');
        expect((neko.writes, neko.asksBack), (false, true));
      });

      expect(
        [for (final row in reviewGateway.rows) row.mode],
        [
          'write',
          'write',
        ],
      );
      final id = (await cards.cardsOf('japanese')).first.id;
      expect((await reviews.schedulesOf([id]))[id]!.isNew, isTrue);
      expect(
        (await reviews.schedulesOf([id], mode: StudyMode.write))[id]!.isNew,
        isFalse,
      );
    });
  });

  group('Cramming', () {
    test('walks every card once, moving no schedule, and says how it '
        'went', () async {
      final neko = await cards.create('japanese', card('猫'));
      await reviews.record(
        cardId: neko,
        rating: Rating.easy,
        reviewedAt: now,
        duration: Duration.zero,
      );
      await cards.create('japanese', card('犬'));
      await study(const StudyOptions(mode: LearnMode.cram));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        // Not due, but crammed all the same.
        final first = await showing(bloc, '猫');
        expect(first.cram, isTrue);
        expect(first.nextDue, isEmpty);
        bloc.add(const StudySessionEventRated(Rating.hard));
        await showing(bloc, '犬');
        rate(bloc, Rating.good);

        final done = await until(
          bloc,
          (s) => s is StudySessionStateRoundDone,
        ) as StudySessionStateRoundDone;
        expect(done.tally[Rating.hard], 1);
        expect(done.tally[Rating.good], 1);
        expect(done.more, isFalse);
        // OK counts half.
        expect(done.reviewed, 2);
        expect(done.total, 2);
        expect(done.accuracy, 0.75);
      });

      expect(reviewGateway.rows.skip(1).map((row) => row.mode), [
        'cram',
        'cram',
      ]);
      expect((await reviews.schedulesOf([neko]))[neko]!.reviewCount, 1);
    });

    test(
      'goes back and on, round the round, to skip or revisit cards',
      () async {
        await cards.create('japanese', card('猫'));
        await cards.create('japanese', card('犬'));
        await cards.create('japanese', card('鳥'));
        await study(const StudyOptions(mode: LearnMode.cram));

        await withClock(Clock(() => now), () async {
          final bloc = session();
          addTearDown(bloc.close);
          final first = await showing(bloc, '猫');
          expect(first.canGoBack, isTrue);
          expect(first.canGoForward, isTrue);

          bloc.add(const StudySessionEventMoved(-1));
          await showing(bloc, '鳥');
          bloc.add(const StudySessionEventMoved(1));
          await showing(bloc, '猫');
          bloc.add(const StudySessionEventMoved(1));
          await showing(bloc, '犬');
        });
      },
    );

    test('with a single card, there is nothing to go back to', () async {
      await cards.create('japanese', card('猫'));
      await study(const StudyOptions(mode: LearnMode.cram));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        expect((await showing(bloc, '猫')).canGoBack, isFalse);
      });
    });

    test('turning front and back crams every card again, the other way '
        'round (it said there was nothing to study)', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));
      await study(const StudyOptions(mode: LearnMode.cram));

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        expect((await showing(bloc, '猫')).asksBack, isFalse);

        bloc.add(const StudySessionEventBackFirstToggled());

        final turned = await until(
          bloc,
          (s) =>
              (s is StudySessionStateShowing && s.asksBack) ||
              s is StudySessionStateNothing,
        );
        expect(turned, isA<StudySessionStateShowing>());
        expect(
          (turned as StudySessionStateShowing).card.content.front,
          text('猫'),
        );
      });
    });

    test('newest first takes the studyset backwards', () async {
      await cards.create('japanese', card('猫'));
      await cards.create('japanese', card('犬'));
      await study(
        const StudyOptions(mode: LearnMode.cram, order: StudyOrder.newestFirst),
      );

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final first = await until(
          bloc,
          (s) => s is StudySessionStateShowing,
        ) as StudySessionStateShowing;
        expect(first.card.content.front, text('犬'));
      });
    });
  });

  group('With reviews due beyond the tags chosen', () {
    setUp(() async {
      final taberu = await cards.create('japanese', card('食べる'));
      final verb = await tags.create('verb');
      await tags.setTagsOf(taberu, {verb});
      final neko = await cards.create('japanese', card('猫'));
      await reviews.record(
        cardId: neko,
        rating: Rating.good,
        reviewedAt: now.subtract(const Duration(days: 60)),
        duration: Duration.zero,
      );
      await settings.update(
        (settings) =>
            settings.withStudyTags('japanese', [(id: verb, name: 'verb')]),
      );
    });

    test('asks first, before learning new cards of the tags', () async {
      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);

        final asked = await until(
          bloc,
          (s) => s is StudySessionStateReviewsDue,
        ) as StudySessionStateReviewsDue;
        expect(asked.reviews, 1);
        expect(asked.news, 1);
      });
    });

    test('reviewing first studies the reviews across every tag, then the '
        'tags apply again', () async {
      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await until(bloc, (s) => s is StudySessionStateReviewsDue);

        bloc.add(const StudySessionEventReviewFirstChosen());
        final neko = await showing(bloc, '猫');
        expect(neko.clearingBacklog, isTrue);
        expect(neko.tagFilterCount, 0);
        expect(neko.pills, hasLength(1));
        bloc.add(const StudySessionEventRated(Rating.easy));
        await until(bloc, (s) => s is StudySessionStateRoundDone);

        bloc.add(const StudySessionEventContinued());
        final taberu = await showing(bloc, '食べる');
        expect(taberu.clearingBacklog, isFalse);
        expect(taberu.tagFilterCount, 1);
      });
    });

    test('learning anyway learns the new cards of the tags', () async {
      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        await until(bloc, (s) => s is StudySessionStateReviewsDue);

        bloc.add(const StudySessionEventLearnAnywayChosen());
        expect((await showing(bloc, '食べる')).pills, hasLength(1));
      });
    });
  });

  group('With tags chosen to study by', () {
    late String verb;

    setUp(() async {
      final taberu = await cards.create('japanese', card('食べる'));
      await cards.create('japanese', card('猫'));
      final nomu = await cards.create('japanese', card('飲む'));
      verb = await tags.create('verb');
      await tags.setTagsOf(taberu, {verb});
      await tags.setTagsOf(nomu, {verb});
    });

    test('studies only the cards with any of them, and says how many '
        'narrow it', () async {
      await settings.update(
        (s) => s.withStudyTags('japanese', [(id: verb, name: 'verb')]),
      );

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        final first = await showing(bloc, '食べる');

        expect(first.pills, hasLength(2));
        expect(first.tagFilterCount, 1);
      });
    });

    test('studies every card once none of them exists any more', () async {
      await settings.update(
        (s) => s.withStudyTags('japanese', [(id: 'gone', name: 'gone')]),
      );

      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);

        expect((await showing(bloc, '食べる')).pills, hasLength(3));
      });
    });

    test('works out a round anew when the settings changed', () async {
      await withClock(Clock(() => now), () async {
        final bloc = session();
        addTearDown(bloc.close);
        expect((await showing(bloc, '食べる')).pills, hasLength(3));

        await settings.update(
          (s) => s.withStudyTags('japanese', [(id: verb, name: 'verb')]),
        );
        bloc.add(const StudySessionEventSettingsChanged());

        await until(
          bloc,
          (s) => s is StudySessionStateShowing && s.pills.length == 2,
        );
      });
    });
  });

  group('Focused by a study button', () {
    late String verb;

    setUp(() async {
      final taberu = await cards.create('japanese', card('食べる'));
      await cards.create('japanese', card('猫'));
      final grammar = await studysets.create(
        StudysetContent.titled('Grammar'),
        parentId: 'japanese',
      );
      final nomu = await cards.create(grammar, card('飲む'));
      verb = await tags.create('verb');
      await tags.setTagsOf(taberu, {verb});
      await tags.setTagsOf(nomu, {verb});
    });

    StudySessionBloc focused(StudyFocus focus) => StudySessionBloc(
      studysets,
      cards,
      deletions,
      reviews,
      tags,
      paths,
      settings,
      'japanese',
      random: math.Random(1),
      focus: focus,
    )..add(const StudySessionEventStarted());

    test('studies the cards with its tag, in place of the tags the settings '
        'choose', () async {
      await settings.update(
        (s) => s.withStudyTags('japanese', [(id: 'other', name: 'other')]),
      );

      await withClock(Clock(() => now), () async {
        final bloc = focused(StudyFocus(tag: (id: verb, name: 'verb')));
        addTearDown(bloc.close);
        final first = await showing(bloc, '食べる');

        expect(first.pills, hasLength(2));
        expect(first.tagFilterCount, 1);
      });
    });

    test('finds its tag by name once the id is gone', () async {
      await withClock(Clock(() => now), () async {
        final bloc = focused(const StudyFocus(tag: (id: 'gone', name: 'verb')));
        addTearDown(bloc.close);

        expect((await showing(bloc, '食べる')).pills, hasLength(2));
      });
    });

    test('studies the studyset alone, without its topics', () async {
      await withClock(Clock(() => now), () async {
        final bloc = focused(const StudyFocus(topics: false));
        addTearDown(bloc.close);
        final first = await showing(bloc, '食べる');

        expect(first.pills, hasLength(2));
      });
    });

    test('alone, asks the back as the settings say, and keeps a turn of it '
        'there', () async {
      await study(const StudyOptions(backFirst: true));
      await withClock(Clock(() => now), () async {
        final bloc = focused(const StudyFocus(topics: false));
        addTearDown(bloc.close);
        expect((await showing(bloc, '食べる')).asksBack, isTrue);

        bloc.add(const StudySessionEventBackFirstToggled());
        await until(
          bloc,
          (s) => s is StudySessionStateShowing && !s.asksBack,
        );
      });
      expect((await settings.read()).study.backFirst, isFalse);
    });

    test('asks the back first for this session alone', () async {
      await withClock(Clock(() => now), () async {
        final bloc = focused(const StudyFocus(backFirst: true));
        addTearDown(bloc.close);
        expect((await showing(bloc, '食べる')).asksBack, isTrue);

        bloc.add(const StudySessionEventBackFirstToggled());
        await until(
          bloc,
          (s) => s is StudySessionStateShowing && !s.asksBack,
        );
      });
      expect((await settings.read()).study.backFirst, isFalse);
    });

    test('for the exam, studies what its plan covers, its new cards at the '
        "exam's pace, and everything without an exam", () async {
      await studysets.updateContent(
        'japanese',
        StudysetContent.titled('Japanese')
            .withExamPlans(const [
              ExamPlan(id: 'verbs', name: 'Verb test', tags: ['verb']),
            ])
            .withExam(ExamChoice(plan: 'verbs', date: DateTime(2026, 10, 9))),
      );

      await withClock(Clock(() => now), () async {
        final bloc = focused(const StudyFocus(exam: true));
        addTearDown(bloc.close);
        final first = await showing(bloc, '食べる');

        // Two new verbs over the first two of the four days left, the
        // last two kept for reviews: one a day.
        expect(first.pills, hasLength(1));
      });
      await studysets.updateContent(
        'japanese',
        StudysetContent.titled('Japanese'),
      );
      await withClock(Clock(() => now), () async {
        final bloc = focused(const StudyFocus(exam: true));
        addTearDown(bloc.close);

        expect((await showing(bloc, '食べる')).pills, hasLength(3));
      });
    });

    test('for an exam whose day is over, studies as usual rather than all '
        'its new cards at once', () async {
      await studysets.updateContent(
        'japanese',
        StudysetContent.titled('Japanese')
            .withExamPlans(const [
              ExamPlan(id: 'verbs', name: 'Verb test', tags: ['verb']),
            ])
            .withExam(ExamChoice(plan: 'verbs', date: DateTime(2026, 9, 30))),
      );

      await withClock(Clock(() => now), () async {
        final bloc = focused(const StudyFocus(exam: true));
        addTearDown(bloc.close);

        expect((await showing(bloc, '食べる')).pills, hasLength(3));
      });
    });

    test('goes to the route and back as its query', () {
      const focus = StudyFocus(
        tag: (id: 'verb-id', name: 'verb'),
        topics: false,
        backFirst: true,
        exam: true,
      );

      expect(StudyFocus.fromQuery(focus.toQuery()), focus);
      expect(StudyFocus.fromQuery(const {}), isNull);
      const alone = StudyFocus(topics: false);
      expect(StudyFocus.fromQuery(alone.toQuery()), alone);
    });
  });

  test('a reset card is new again', () async {
    final neko = await cards.create('japanese', card('猫'));
    await reviews.record(
      cardId: neko,
      rating: Rating.easy,
      reviewedAt: now.subtract(const Duration(hours: 1)),
      duration: Duration.zero,
    );
    await reviews.reset([neko], now.subtract(const Duration(minutes: 1)));

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);

      await showing(bloc, '猫');
    });
    expect(
      reviewGateway.rows.map((row) => row.mode),
      [StudyMode.review.value, StudyMode.reset.value],
    );
  });

  test("a character brings the studyset's words written with it, those "
      'inside it too, whatever the tags chosen', () async {
    CardContent word(String front) => CardContent(
      type: CardType.vocabulary,
      front: RichContent.plain(front),
      back: RichContent.empty(),
    );
    final kanji = await cards.create(
      'japanese',
      CardContent(
        type: CardType.character,
        front: RichContent.plain('食'),
        back: RichContent.empty(),
      ),
    );
    await cards.create('japanese', word('食べる'));
    await cards.create('japanese', word('猫'));
    final grammar = await studysets.create(
      StudysetContent.titled('Grammar'),
      parentId: 'japanese',
    );
    await cards.create(grammar, word('食堂'));
    final tag = await tags.create('kanji');
    await tags.setTagsOf(kanji, {tag});
    await settings.update(
      (s) => s.withStudyTags('japanese', [(id: tag, name: 'kanji')]),
    );

    await withClock(Clock(() => now), () async {
      final bloc = session();
      addTearDown(bloc.close);
      final shown = await until(
        bloc,
        (s) => s is StudySessionStateShowing,
      ) as StudySessionStateShowing;

      expect(shown.card.id, kanji);
      expect(shown.pills, hasLength(1));
      expect(
        [for (final word in shown.examples) word.content.front.plainText],
        ['食べる', '食堂'],
      );
      expect(shown.examples.last.studysetId, grammar);
    });
  });
}
