import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_core/halkyone_core.dart'
    show MemoryDocumentShelf, StoredDocument;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/feature/study/data/review_gateway.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_progress_repository.dart';

import '../../../support/fake_review_gateway.dart';
import '../../../support/fake_settings_gateway.dart';

void main() {
  late StudysetRepository studysets;
  late CardRepository cards;
  late ReviewRepository reviews;
  late PracticeRepository practice;
  late StudysetProgressRepository progress;
  late _GatedReviews reviewGateway;
  late StoredDocument kept;
  late FakeCardGateway cardGateway;

  /// Each card's study facts as kept on the device (ADR 0081, D3).
  late StoredDocument facts;

  /// Another progress on the same data and the same kept documents: the app
  /// started anew, with [cards] of its own (nothing read yet) where given.
  late StudysetProgressRepository Function({
    StoredDocument? kept,
    StoredDocument? facts,
    CardRepository? cards,
  })
  started;

  CardRepository outer() => cards;

  setUp(() {
    studysets = StudysetRepository(FakeStudysetGateway());
    cardGateway = FakeCardGateway();
    cards = CardRepository(cardGateway);
    reviewGateway = _GatedReviews();
    reviews = ReviewRepository(reviewGateway);
    practice = PracticeRepository(FakePracticeGateway());
    final shelf = MemoryDocumentShelf();
    kept = shelf.document('studyset_progress.json');
    facts = shelf.document('card_study_facts.json');
    final notes = NoteRepository(FakeNoteGateway());
    final paths = LearningPathRepository(FakeLearningPathGateway());
    final settings = SettingsRepository(FakeSettingsGateway());
    final pdfs = fakePdfSources(
      FakePdfSourceGateway(),
      AssetRepository(
        FakeAssetGateway(),
        FakeFileServerGateway(),
        MemoryFileCache(),
        FakeAssetSealing(),
      ),
    );
    started = ({kept, facts, cards}) {
      final started = StudysetProgressRepository(
        studysets: studysets,
        cards: cards ?? outer(),
        notes: notes,
        paths: paths,
        pdfs: pdfs,
        practice: practice,
        reviews: reviews,
        settings: settings,
        kept: kept,
        facts: facts,
      );
      addTearDown(started.dispose);
      return started;
    };
    progress = started(kept: kept, facts: facts);
    addTearDown(() async {
      await progress.dispose();
      await studysets.dispose();
      await cards.dispose();
      await reviews.dispose();
      await practice.dispose();
      await notes.dispose();
      await paths.dispose();
      await settings.dispose();
      await pdfs.dispose();
    });
  });

  Future<String> card(String studysetId) => cards.create(
    studysetId,
    CardContent(front: RichContent.plain('猫'), back: RichContent.plain('cat')),
  );

  /// Everything [progress] (or [from]) hands one following it, as it
  /// comes.
  List<Map<String, StudyProgress>> follow([StudysetProgressRepository? from]) {
    final seen = <Map<String, StudyProgress>>[];
    final subscription = (from ?? progress).watch().listen(seen.add);
    addTearDown(subscription.cancel);
    return seen;
  }

  test('works out every studyset with what is inside it, once for all '
      'following it; one following later gets it at once, worked out '
      'no more', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final kana = await studysets.create(
      StudysetContent.titled('Kana'),
      parentId: japanese,
    );
    await card(japanese);
    await card(kana);

    final first = follow();
    await pumpEventQueue();
    expect(first, hasLength(1));
    expect(first.single[japanese]?.cards, 2);
    expect(first.single[kana]?.cards, 1);

    final second = follow();
    await pumpEventQueue();
    expect(second, [first.single]);
    expect(first, hasLength(1), reason: 'nothing changed');
  });

  test('works it out again after a change of cards or reviews, but not when '
      'the same studysets are handed again', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final neko = await card(japanese);
    final seen = follow();
    await pumpEventQueue();
    expect(seen.last[japanese]?.due, 1);

    await studysets.reread();
    await pumpEventQueue();
    expect(seen, hasLength(1));

    await reviews.record(
      cardId: neko,
      rating: Rating.easy,
      reviewedAt: clock.now(),
      duration: const Duration(seconds: 2),
    );
    await pumpEventQueue();
    expect(seen.last[japanese]?.due, 0);

    await card(japanese);
    await pumpEventQueue();
    expect(seen.last[japanese]?.cards, 2);
  });

  test('one following it again after nobody did gets it as things are '
      'now', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    final library = progress.watch().listen((_) {});
    await pumpEventQueue();
    await library.cancel();

    await card(japanese);
    await pumpEventQueue();

    final seen = follow();
    await pumpEventQueue();
    expect(seen, hasLength(1));
    expect(seen.single[japanese]?.cards, 1);
  });

  // F1 of the developer's feedback, 18 Dec 2026: the count followed new
  // study options only once everything was worked out anew, 5 to 7
  // seconds later on their phone.
  test("a studyset's new study options count at once, from the cards and "
      'schedules last read, then as worked out anew', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    for (var i = 0; i < 3; i++) {
      await card(japanese);
    }
    final seen = follow();
    await pumpEventQueue();
    expect(seen.last[japanese]?.due, 3);

    reviewGateway.close();
    final studyset = (await studysets.all()).single;
    await studysets.updateContent(
      japanese,
      studyset.content.withStudyOptions(
        const StudysetStudyOptions(newPerDay: 1),
      ),
    );
    await pumpEventQueue();
    expect(seen.last[japanese]?.due, 1, reason: 'before it is worked out');
    expect(seen.last[japanese]?.cards, 3);
    final shown = seen.length;

    reviewGateway.open();
    await pumpEventQueue();
    expect(seen, hasLength(shown), reason: 'worked out, the same');
    expect(seen.last[japanese]?.due, 1);
  });

  test('a working out begun before a change shown at once is never shown '
      'after it', () async {
    final japanese = await studysets.create(StudysetContent.titled('Japanese'));
    for (var i = 0; i < 3; i++) {
      await card(japanese);
    }
    final seen = follow();
    await pumpEventQueue();

    reviewGateway.close();
    // a working out under way, on the options as they were
    progress.refresh();
    await pumpEventQueue();
    final studyset = (await studysets.all()).single;
    await studysets.updateContent(
      japanese,
      studyset.content.withStudyOptions(
        const StudysetStudyOptions(newPerDay: 2),
      ),
    );
    await pumpEventQueue();
    expect(seen.last[japanese]?.due, 2);

    reviewGateway.open();
    await pumpEventQueue();
    expect([for (final each in seen) each[japanese]?.due], [3, 2]);
  });

  // ADR 0081, D3: reading every card whole for the progress took a quarter
  // of the app's CPU as it started, on 26,000 cards (9 Dec 2026).
  group('practice (ADR 0082, D6)', () {
    /// A scenario in [studysetId], in an environment of its own.
    Future<String> scenario(String studysetId) async {
      final env = await practice.createEnvironment(
        studysetId,
        const EnvironmentContent(title: 'Git on Ubuntu'),
      );
      final made = await practice.createScenario(
        studysetId,
        env.id,
        ScenarioContent(
          title: 'Merge',
          task: RichContent.plain('Do it.'),
          check: 'true',
        ),
      );
      return made.id;
    }

    test('left today is counted beside the cards, never among them, with '
        'what is inside the studyset, new ones within its limit', () async {
      final git = await studysets.create(StudysetContent.titled('Git'));
      final branches = await studysets.create(
        StudysetContent.titled('Branches'),
        parentId: git,
      );
      await card(git);
      await scenario(git);
      await scenario(branches);
      await scenario(branches);

      final seen = follow();
      await pumpEventQueue();
      expect(seen.last[git]?.practice, 2, reason: 'two new ones a day');
      expect(seen.last[git]?.due, 1);
      expect(seen.last[git]?.cards, 1);
      expect(seen.last[git]?.invited, 1);
      expect(seen.last[git]?.invitesPractice, isFalse);
      expect(seen.last[branches]?.practice, 2);
      expect(seen.last[branches]?.invited, 2);
      expect(seen.last[branches]?.invitesPractice, isTrue);
    });

    test('practised, it counts no more, and as when the studyset was last '
        'studied; kept on the device with the rest', () async {
      final git = await studysets.create(StudysetContent.titled('Git'));
      final seen = follow();
      await pumpEventQueue();
      expect(seen.last[git]?.practice, 0);

      final merge = await scenario(git);
      await pumpEventQueue();
      expect(seen.last[git]?.practice, 1);
      expect(seen.last[git]?.lastStudied, isNull);

      final at = clock.now().toUtc();
      await scenario(git);
      await reviews.record(
        cardId: merge,
        rating: Rating.good,
        reviewedAt: at,
        duration: const Duration(minutes: 5),
        mode: StudyMode.practice,
      );
      await pumpEventQueue();
      expect(seen.last[git]?.practice, 1);
      expect(seen.last[git]?.lastStudied, at);

      reviewGateway.close();
      final again = follow(started(kept: kept));
      await pumpEventQueue();
      expect(again.single, seen.last);
      reviewGateway.open();
    });

    test('kept by a version before it was counted, it reads as none', () async {
      await kept.write(
        '{"format":1,"progress":{"git":{"cards":1,"due":1,"reviewsDue":0,'
        '"mature":0,"notes":0,"paths":0,"files":0}}}',
      );
      reviewGateway.close();
      await card(await studysets.create(StudysetContent.titled('Git')));
      final seen = follow();
      await pumpEventQueue();
      expect(
        seen.single['git'],
        const StudyProgress(cards: 1, due: 1, reviewsDue: 0, mature: 0),
      );
      reviewGateway.open();
    });
  });

  group("each card's study facts kept on the device", () {
    /// Works the progress out once, as an app run does, and stops.
    Future<void> workedOut(StudysetProgressRepository from) async {
      final library = from.watch().listen((_) {});
      await pumpEventQueue();
      await library.cancel();
    }

    test('a new start counts studysets whose cards it knows from their facts, '
        'reading none of them whole', () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      final german = await studysets.create(StudysetContent.titled('German'));
      await card(japanese);
      await card(german);
      await workedOut(progress);
      final asked = cardGateway.revisionsAsked.length;

      final anew = CardRepository(cardGateway);
      addTearDown(anew.dispose);
      final seen = follow(started(kept: kept, facts: facts, cards: anew));
      await pumpEventQueue();
      expect(seen.last[japanese]?.cards, 1);
      expect(seen.last[german]?.cards, 1);
      expect(cardGateway.revisionsAsked.skip(asked), isEmpty);
    });

    test("facts that can't be read are as if none were kept", () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      await card(japanese);
      for (final unreadable in [
        'not json',
        '{"format": 2}',
        '{"format": 1, "cards": {"x": {"heads": ["r"], "type": "nope"}}}',
      ]) {
        await facts.write(unreadable);
        final asked = cardGateway.revisionsAsked.length;
        final anew = CardRepository(cardGateway);
        addTearDown(anew.dispose);
        final seen = follow(started(kept: kept, facts: facts, cards: anew));
        await pumpEventQueue();
        expect(seen.last[japanese]?.cards, 1, reason: unreadable);
        expect(
          cardGateway.revisionsAsked.skip(asked),
          hasLength(1),
          reason: 'read whole: $unreadable',
        );
      }
    });

    test(
      'a card changed since is read whole again, with its studyset alone',
      () async {
        final japanese = await studysets.create(
          StudysetContent.titled('Japanese'),
        );
        final german = await studysets.create(StudysetContent.titled('German'));
        final neko = await card(japanese);
        await card(japanese);
        await card(german);
        await workedOut(progress);
        final head = (await cardGateway.revisionsOf({neko})).single.id;
        cardGateway.receiveRemoteRevision(
          id: 'rev-from-elsewhere',
          cardId: neko,
          parents: {head},
          payload: encodeCardPayload(
            CardContent(
              type: CardType.vocabulary,
              front: RichContent.plain('猫'),
              back: RichContent.empty(),
              meanings: const ['cat'],
            ),
          ),
        );
        final asked = cardGateway.revisionsAsked.length;

        final anew = CardRepository(cardGateway);
        addTearDown(anew.dispose);
        final seen = follow(started(kept: kept, facts: facts, cards: anew));
        await pumpEventQueue();
        expect(seen.last[japanese]?.cards, 2);
        expect(seen.last[german]?.cards, 1);
        final read = cardGateway.revisionsAsked.skip(asked).toList();
        expect(read, hasLength(1));
        expect(read.single, hasLength(2), reason: "Japanese's two cards");
        expect(read.single, contains(neko));
      },
    );
  });

  group("kept on the device (the developer's, 6 Dec 2026: after a start, "
      'every tile stayed blank for 1:39 while the core loaded the spaces)', () {
    test('a new start shows what was last worked out at once, then what is '
        'worked out now', () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      await card(japanese);
      final before = progress.watch().listen((_) {});
      await pumpEventQueue();
      await before.cancel();

      await card(japanese);
      reviewGateway.close();
      final seen = follow(started(kept: kept));
      await pumpEventQueue();
      expect(seen, hasLength(1));
      expect(seen.single[japanese]?.cards, 1, reason: 'as last worked out');

      reviewGateway.open();
      await pumpEventQueue();
      expect(seen, hasLength(2));
      expect(seen.last[japanese]?.cards, 2);
    });

    test('kept as it was worked out: the due cards, the content and when it '
        'was last studied too', () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      final neko = await card(japanese);
      await card(japanese);
      await reviews.record(
        cardId: neko,
        rating: Rating.good,
        reviewedAt: clock.now(),
        duration: const Duration(seconds: 2),
      );
      final worked = follow();
      await pumpEventQueue();

      reviewGateway.close();
      final seen = follow(started(kept: kept));
      await pumpEventQueue();
      expect(seen, [worked.last]);
      expect(seen.single[japanese]?.lastStudied, isNotNull);
    });

    test(
      'what is worked out first is never followed by what was kept',
      () async {
        final japanese = await studysets.create(
          StudysetContent.titled('Japanese'),
        );
        await card(japanese);
        final before = progress.watch().listen((_) {});
        await pumpEventQueue();
        await before.cancel();

        await card(japanese);
        final slow = _Slow(kept);
        final seen = follow(started(kept: slow));
        await pumpEventQueue();
        expect(seen.single[japanese]?.cards, 2);

        slow.reading.complete();
        await pumpEventQueue();
        expect(seen, hasLength(1));
      },
    );

    test("none kept, or one that can't be read, shows nothing until it is "
        'worked out', () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      await card(japanese);
      for (final text in [null, 'not JSON', '{"format": 2}', '[]']) {
        final document = MemoryDocumentShelf().document('progress.json');
        if (text != null) {
          await document.write(text);
        }
        reviewGateway.close();
        final seen = follow(started(kept: document));
        await pumpEventQueue();
        expect(seen, isEmpty, reason: '$text');
        reviewGateway.open();
        await pumpEventQueue();
        expect(seen.single[japanese]?.cards, 1, reason: '$text');
      }
    });

    test('without a document, nothing is kept', () async {
      final japanese = await studysets.create(
        StudysetContent.titled('Japanese'),
      );
      await card(japanese);
      reviewGateway.close();
      final seen = follow(started());
      await pumpEventQueue();
      expect(seen, isEmpty);
      reviewGateway.open();
      await pumpEventQueue();
      expect(seen, hasLength(1));
    });
  });
}

/// Reviews whose reading waits while [close]d: a working out of the
/// progress that takes as long as a start's sync.
class _GatedReviews() extends FakeReviewGateway {
  Completer<void>? _gate;

  void close() => _gate ??= Completer<void>();

  void open() {
    _gate?.complete();
    _gate = null;
  }

  @override
  Future<List<ReviewRow>> reviewsOf(Set<String> cardIds) async {
    await _gate?.future;
    return await super.reviewsOf(cardIds);
  }

  @override
  Future<List<ReviewRow>> allReviews() async {
    await _gate?.future;
    return await super.allReviews();
  }
}

/// [StoredDocument] read only once [reading] completes.
class _Slow(final StoredDocument _document) implements StoredDocument {
  final reading = Completer<void>();

  @override
  Future<String?> read() async {
    await reading.future;
    return await _document.read();
  }

  @override
  Future<void> write(String text) => _document.write(text);

  @override
  Future<void> delete() => _document.delete();
}
