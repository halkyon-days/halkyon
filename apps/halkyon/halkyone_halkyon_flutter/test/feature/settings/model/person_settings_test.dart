import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/assistant_models.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/home_layout.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_llm/halkyone_llm.dart' show LlmProtocol;

void main() {
  const verb = (id: 'tag-1', name: 'verb');
  const noun = (id: 'tag-2', name: 'noun');

  test('a studyset studied by no tags is left out', () {
    final settings = const PersonSettings()
        .withStudyTags('japanese', [verb])
        .withStudyTags('japanese', []);

    expect(settings.studyTags, isEmpty);
    expect(settings.studyTagsOf('japanese'), isEmpty);
  });

  test('folding keeps these settings and adds what only the other has', () {
    const mine = PersonSettings(
      studyTags: {
        'japanese': [verb],
      },
    );
    const theirs = PersonSettings(
      studyTags: {
        'japanese': [noun],
        'german': [noun],
      },
    );

    expect(
      mine.foldedWith(theirs),
      const PersonSettings(
        studyTags: {
          'japanese': [verb],
          'german': [noun],
        },
      ),
    );
  });

  test('survive a round trip through the payload', () {
    const settings = PersonSettings(
      studyTags: {
        'japanese': [verb, noun],
        '日本語': [noun],
      },
    );

    expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
  });

  test('study options survive a round trip, and a payload of the first '
      'schema reads with them as they come', () {
    const settings = PersonSettings(
      study: StudyOptions(
        mode: LearnMode.cram,
        order: StudyOrder.random,
        cardsPerRound: 10,
        newPerDay: 0,
        backFirst: true,
      ),
    );

    expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
    expect(
      decodeSettingsPayload(encodePayload(1, {'studyTags': {}})).study,
      const StudyOptions(),
    );
  });

  test('quizzing vocabulary as multiple choice survives a round trip, in the '
      'fifth schema; an aspect of a newer app reads as the meaning', () {
    const settings = PersonSettings(
      study: StudyOptions(
        quizVocabulary: true,
        quizAspect: VocabularyQuizAspect.mixed,
      ),
    );

    expect(settingsSchemaVersion, greaterThanOrEqualTo(5));
    expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
    expect(
      decodeSettingsPayload(
        encodePayload(5, {
          'studyTags': {},
          'study': {'quizVocabulary': true, 'quizAspect': 'kanji'},
        }),
      ).study,
      const StudyOptions(quizVocabulary: true),
    );
  });

  test('typing readings survives a round trip, in the sixth schema; a '
      'payload from before has it off', () {
    const settings = PersonSettings(study: StudyOptions(typeReadings: true));

    expect(settingsSchemaVersion, greaterThanOrEqualTo(6));
    expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
    expect(
      decodeSettingsPayload(
        encodePayload(5, {'studyTags': {}, 'study': {}}),
      ).study.typeReadings,
      isFalse,
    );
  });

  test('writing by hand survives a round trip, in the seventh schema; a '
      'payload from before has it off', () {
    const settings = PersonSettings(study: StudyOptions(writeByHand: true));

    expect(settingsSchemaVersion, greaterThanOrEqualTo(7));
    expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
    expect(
      decodeSettingsPayload(
        encodePayload(6, {'studyTags': {}, 'study': {}}),
      ).study.writeByHand,
      isFalse,
    );
  });

  test("a path's view survives a round trip, in the 15th schema; a payload "
      "from before, or a view this app doesn't know, has Steps", () {
    const settings = PersonSettings(
      study: StudyOptions(pathView: PathView.scroll),
    );

    expect(settingsSchemaVersion, greaterThanOrEqualTo(15));
    expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
    for (final study in [
      <String, Object?>{},
      {'pathView': 'carousel'},
    ]) {
      expect(
        decodeSettingsPayload(
          encodePayload(14, {'studyTags': {}, 'study': study}),
        ).study.pathView,
        PathView.steps,
      );
    }
  });

  test('study options keep their numbers in range', () {
    final options = const StudyOptions().copyWith(
      cardsPerRound: 50,
      newPerDay: -5,
    );

    expect(options.cardsPerRound, StudyOptions.maxCardsPerRound);
    expect(options.newPerDay, StudyOptions.unlimitedNewPerDay);
  });

  test('newest first is for cramming; spaced repetition goes oldest '
      'first', () {
    expect(
      const StudyOptions(order: StudyOrder.newestFirst).effectiveOrder,
      StudyOrder.oldestFirst,
    );
    expect(
      const StudyOptions(
        mode: LearnMode.cram,
        order: StudyOrder.newestFirst,
      ).effectiveOrder,
      StudyOrder.newestFirst,
    );
  });

  test('the goal, rest days and home layout survive a round trip', () {
    final settings = PersonSettings(
      goal: const StudyGoal(period: GoalPeriod.week, target: 150),
      restDays: {DateTime(2026, 10, 5), DateTime(2026, 12, 24)},
      home: const HomeLayout(
        order: [
          HomeWidget.activity,
          HomeWidget.goal,
          HomeWidget.pickUp,
          HomeWidget.practice,
          HomeWidget.favourites,
          HomeWidget.pomodoro,
          HomeWidget.deadlines,
          HomeWidget.week,
        ],
        hidden: {HomeWidget.week},
        // Schema 17: the columns on wide screens (27 Nov 2026).
        placed: {HomeWidget.week: HomeColumn.start},
      ),
    );

    expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
  });

  test("a column this version doesn't know, or a widget, is left out", () {
    final settings = decodeSettingsPayload(
      encodePayload(17, {
        'studyTags': <String, Object?>{},
        'home': {
          'order': ['week'],
          'placed': {'week': 'middle', 'radio': 'start', 'goal': 'end'},
        },
      }),
    );
    expect(settings.home.placed, {HomeWidget.goal: HomeColumn.end});
  });

  test('a home layout from another version keeps the widgets this one '
      'knows, and adds those it misses, each after the one a new dashboard '
      'has before it', () {
    final settings = decodeSettingsPayload(
      encodePayload(3, {
        'studyTags': {},
        'home': {
          'order': ['activity', 'clock'],
          'hidden': ['clock'],
        },
      }),
    );

    expect(settings.home.order, [
      HomeWidget.goal,
      HomeWidget.pickUp,
      HomeWidget.practice,
      HomeWidget.favourites,
      HomeWidget.pomodoro,
      HomeWidget.deadlines,
      HomeWidget.week,
      HomeWidget.activity,
    ]);
    expect(settings.home.hidden, isEmpty);
  });

  test('a dashboard arranged before Pick up learning gets it below the '
      'goal, wherever the goal is', () {
    final settings = decodeSettingsPayload(
      encodePayload(3, {
        'studyTags': {},
        'home': {
          'order': ['week', 'activity', 'goal', 'pomodoro', 'deadlines'],
          'hidden': ['pomodoro'],
        },
      }),
    );

    expect(settings.home.order, [
      HomeWidget.week,
      HomeWidget.activity,
      HomeWidget.goal,
      HomeWidget.pickUp,
      HomeWidget.practice,
      HomeWidget.favourites,
      HomeWidget.pomodoro,
      HomeWidget.deadlines,
    ]);
    expect(settings.home.hidden, {HomeWidget.pomodoro});
  });

  test('folding keeps both rest days, and the goal one of them has', () {
    final mine = PersonSettings(restDays: {DateTime(2026, 10, 5)});
    final theirs = PersonSettings(
      goal: const StudyGoal(period: GoalPeriod.day, target: 20),
      restDays: {DateTime(2026, 10, 6)},
    );

    final folded = mine.foldedWith(theirs);

    expect(folded.restDays, {DateTime(2026, 10, 5), DateTime(2026, 10, 6)});
    expect(folded.goal, theirs.goal);
  });

  group('Pomodoro profiles', () {
    const mine = PomodoroProfile(
      id: 'mine',
      name: 'Exam weeks',
      focusMinutes: 40,
      shortBreakMinutes: 8,
      longBreakMinutes: 20,
      longBreakAfter: 3,
      autoStartFocus: true,
      autoStartBreaks: true,
      doNotDisturb: true,
    );

    test('survive a round trip, in the newest schema', () {
      const settings = PersonSettings(
        pomodoro: PomodoroSettings(
          profiles: [PomodoroProfile.classic, mine],
          selectedId: 'mine',
        ),
      );

      final payload = encodeSettingsPayload(settings);

      expect(
        decodePayload(
          payload,
          newestSchema: settingsSchemaVersion,
        )['schemaVersion'],
        settingsSchemaVersion,
      );
      expect(decodeSettingsPayload(payload), settings);
    });

    test('as they come, are left out, in the newest schema all the same', () {
      final payload = decodePayload(
        encodeSettingsPayload(const PersonSettings()),
        newestSchema: settingsSchemaVersion,
      );

      expect(payload['schemaVersion'], settingsSchemaVersion);
      expect(payload.keys, isNot(contains('pomodoro')));
    });

    test('that are malformed read as they come, keeping the other '
        'settings', () {
      final settings = decodeSettingsPayload(
        encodePayload(4, {
          'studyTags': {},
          'study': {'newPerDay': 10},
          'pomodoro': {
            'profiles': [
              {'id': 'x', 'focus': 'long'},
            ],
          },
        }),
      );

      expect(settings.pomodoro, const PomodoroSettings());
      expect(settings.study.newPerDay, 10);
    });

    test('folding keeps the profiles of the settings that have any', () {
      const theirs = PersonSettings(
        pomodoro: PomodoroSettings(profiles: [mine], selectedId: 'mine'),
      );

      expect(
        const PersonSettings().foldedWith(theirs).pomodoro,
        theirs.pomodoro,
      );
    });
  });

  test('counting learning in Explore survives a round trip, in the eighth '
      'schema; a payload from before has it off', () {
    const counted = PersonSettings(countLearning: true);

    expect(settingsSchemaVersion, greaterThanOrEqualTo(8));
    expect(decodeSettingsPayload(encodeSettingsPayload(counted)), counted);
    expect(
      decodeSettingsPayload(
        encodePayload(7, {'studyTags': <String, Object?>{}}),
      ).countLearning,
      isFalse,
    );
  });

  test("Count me is off as two devices' settings fold where either says "
      'off: an instance handing back an older on never switches it on (ADR '
      '0019, the final reading of 22 Oct)', () {
    const on = PersonSettings(countLearning: true);
    const off = PersonSettings();

    expect(on.foldedWith(off).countLearning, isFalse);
    expect(off.foldedWith(on).countLearning, isFalse);
    expect(on.foldedWith(on).countLearning, isTrue);
  });

  test('hiding the tags from Jellyfin while studying survives a round '
      'trip, in the ninth schema, left out while off; on, on either '
      'device, it stays on as they fold', () {
    const hiding = PersonSettings(hideJellyfinTags: true);

    expect(decodeSettingsPayload(encodeSettingsPayload(hiding)), hiding);
    expect(
      decodePayload(
        encodeSettingsPayload(const PersonSettings()),
        newestSchema: settingsSchemaVersion,
      ),
      isNot(contains('hideJellyfinTags')),
    );
    expect(
      const PersonSettings().foldedWith(hiding).hideJellyfinTags,
      isTrue,
    );
  });

  group('where words added from a studyset go', () {
    test('is the studyset itself until another is chosen; choosing the '
        'studyset itself forgets the choice', () {
      final settings = const PersonSettings().withAddDestination(
        'vocabulary',
        'n3',
      );

      expect(const PersonSettings().addDestinationOf('vocabulary'), isNull);
      expect(settings.addDestinationOf('vocabulary'), 'n3');
      expect(settings.addDestinationOf('japanese'), isNull);
      expect(
        settings.withAddDestination('vocabulary', 'vocabulary').addDestinations,
        isEmpty,
      );
    });

    test('survives a round trip, in the tenth schema, left out while none '
        'is chosen; a payload from before has none', () {
      final settings = const PersonSettings().withAddDestination(
        'vocabulary',
        'n3',
      );

      expect(settingsSchemaVersion, greaterThanOrEqualTo(10));
      expect(
        decodePayload(
          encodeSettingsPayload(settings),
          newestSchema: settingsSchemaVersion,
        )['addDestinations'],
        {'vocabulary': 'n3'},
      );
      expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
      expect(
        decodePayload(
          encodeSettingsPayload(const PersonSettings()),
          newestSchema: settingsSchemaVersion,
        ).keys,
        isNot(contains('addDestinations')),
      );
      expect(
        decodeSettingsPayload(
          encodePayload(9, {
            'studyTags': <String, Object?>{},
            'addDestinations': 'n3',
          }),
        ).addDestinations,
        isEmpty,
      );
    });

    test('fold as ties do: for a studyset these settings win, the choices '
        'only the other has are added', () {
      final here = const PersonSettings().withAddDestination(
        'vocabulary',
        'n3',
      );
      final there = const PersonSettings()
          .withAddDestination('vocabulary', 'n5')
          .withAddDestination('kanji', 'grade-1');

      expect(here.foldedWith(there).addDestinations, {
        'vocabulary': 'n3',
        'kanji': 'grade-1',
      });
    });
  });

  group('the Jellyfin shows tied to a studyset', () {
    const show = JellyfinTie(serverId: 'server-1', itemId: 'show-1');
    const film = JellyfinTie(serverId: 'server-1', itemId: 'film-1');
    const elsewhere = JellyfinTie(serverId: 'server-2', itemId: 'show-9');

    test('are tied once each, in the order tied, and untied', () {
      final settings = const PersonSettings()
          .withJellyfinTie('japanese', show)
          .withJellyfinTie('japanese', film)
          .withJellyfinTie('japanese', show);

      expect(settings.jellyfinTiesOf('japanese'), [show, film]);
      expect(
        settings
            .withoutJellyfinTie('japanese', show)
            .jellyfinTiesOf('japanese'),
        [film],
      );
      expect(
        settings
            .withoutJellyfinTie('japanese', show)
            .withoutJellyfinTie('japanese', film)
            .jellyfinTies,
        isEmpty,
      );
    });

    test('survive a round trip as ids only, in the ninth schema', () {
      final settings = const PersonSettings()
          .withJellyfinTie('japanese', show)
          .withJellyfinTie('japanese', elsewhere);

      final payload = decodePayload(
        encodeSettingsPayload(settings),
        newestSchema: settingsSchemaVersion,
      );

      expect(settingsSchemaVersion, greaterThanOrEqualTo(9));
      expect(payload['jellyfinTies'], {
        'japanese': [
          {'server': 'server-1', 'item': 'show-1'},
          {'server': 'server-2', 'item': 'show-9'},
        ],
      });
      expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
    });

    test('are left out while there are none; a payload from before has '
        'none', () {
      expect(
        decodePayload(
          encodeSettingsPayload(const PersonSettings()),
          newestSchema: settingsSchemaVersion,
        ).keys,
        isNot(contains('jellyfinTies')),
      );
      expect(
        decodeSettingsPayload(
          encodePayload(8, {'studyTags': <String, Object?>{}}),
        ).jellyfinTies,
        isEmpty,
      );
    });

    test('that are malformed are skipped, keeping the rest', () {
      final settings = decodeSettingsPayload(
        encodePayload(9, {
          'studyTags': <String, Object?>{},
          'study': {'newPerDay': 10},
          'jellyfinTies': {
            'japanese': [
              {'server': 'server-1', 'item': 'show-1'},
              {'server': 'server-1'},
              'show-2',
            ],
            'korean': 'show-3',
          },
        }),
      );

      expect(settings.jellyfinTies, {
        'japanese': [show],
      });
      expect(settings.study.newPerDay, 10);
    });

    test('fold as tags do: for a studyset these settings win, ties of '
        'studysets only the other has are added', () {
      final mine = const PersonSettings().withJellyfinTie('japanese', show);
      final theirs = const PersonSettings()
          .withJellyfinTie('japanese', film)
          .withJellyfinTie('korean', elsewhere);

      expect(mine.foldedWith(theirs).jellyfinTies, {
        'japanese': [show],
        'korean': [elsewhere],
      });
    });
  });

  group("the person's own assistants (ADR 0021, point 10)", () {
    const claude = OwnAssistant(
      id: 'own-1',
      name: 'My Claude',
      protocol: LlmProtocol.anthropic,
      model: 'claude-sonnet-5-5',
      apiKey: 'sk-ant-own',
      images: true,
    );
    const local = OwnAssistant(
      id: 'own-2',
      name: 'Local',
      protocol: LlmProtocol.openai,
      baseUrl: 'http://127.0.0.1:11434/v1',
      model: 'qwen3',
      apiKey: '',
    );

    test('are added in order, changed in place by their ID, and '
        'removed', () {
      final settings = const PersonSettings()
          .withOwnAssistant(claude)
          .withOwnAssistant(local);
      const renamed = OwnAssistant(
        id: 'own-1',
        name: 'Claude',
        protocol: LlmProtocol.anthropic,
        model: 'claude-opus-5-5',
        apiKey: 'sk-ant-own',
      );

      expect(settings.ownAssistants, [claude, local]);
      expect(settings.withOwnAssistant(renamed).ownAssistants, [
        renamed,
        local,
      ]);
      expect(settings.withoutOwnAssistant('own-1').ownAssistants, [local]);
    });

    test('survive a round trip with their keys, in the twelfth schema, '
        'left out while there are none; a payload from before has '
        'none', () {
      final settings = const PersonSettings()
          .withOwnAssistant(claude)
          .withOwnAssistant(local);

      expect(settingsSchemaVersion, greaterThanOrEqualTo(12));
      expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
      expect(
        decodePayload(
          encodeSettingsPayload(const PersonSettings()),
          newestSchema: settingsSchemaVersion,
        ).keys,
        isNot(contains('ownAssistants')),
      );
      expect(
        decodeSettingsPayload(
          encodePayload(11, {
            'studyTags': <String, Object?>{},
            'ownAssistants': 'not yet',
          }),
        ).ownAssistants,
        isEmpty,
      );
    });

    test("one in a protocol this app doesn't know, or malformed, is left "
        'out, the others kept', () {
      final read = decodeSettingsPayload(
        encodePayload(settingsSchemaVersion, {
          'studyTags': <String, Object?>{},
          'ownAssistants': [
            {
              'id': 'own-9',
              'name': 'Gemini',
              'protocol': 'gemini',
              'model': 'gemini-3',
              'apiKey': 'key',
            },
            {'id': 'own-8', 'name': 'No model'},
            {
              'id': 'own-1',
              'name': 'My Claude',
              'protocol': 'anthropic',
              'model': 'claude-sonnet-5-5',
              'apiKey': 'sk-ant-own',
              'images': true,
            },
          ],
        }),
      );

      expect(read.ownAssistants, [claude]);
    });

    test('fold by their IDs: these settings win, those only the other has '
        'are added', () {
      const changed = OwnAssistant(
        id: 'own-1',
        name: 'Changed there',
        protocol: LlmProtocol.anthropic,
        model: 'claude-sonnet-5-5',
        apiKey: 'sk-ant-other',
      );
      final here = const PersonSettings().withOwnAssistant(claude);
      final there = const PersonSettings()
          .withOwnAssistant(changed)
          .withOwnAssistant(local);

      expect(here.foldedWith(there).ownAssistants, [claude, local]);
    });
  });

  group("the agreements to send a private studyset's content to an "
      'assistant (ADR 0021, D9, D17)', () {
    test('are given for studysets at once, held per studyset and '
        'assistant, and taken back one by one', () {
      final settings = const PersonSettings()
          .withPrivateAgreements(['ja', 'ko'], 'assistant:claude')
          .withPrivateAgreements(['ja'], 'own:own-1');

      expect(settings.agreedToSend('ja', 'assistant:claude'), isTrue);
      expect(settings.agreedToSend('ko', 'assistant:claude'), isTrue);
      expect(settings.agreedToSend('ko', 'own:own-1'), isFalse);
      expect(settings.privateAgreementsOf('ja'), {
        'assistant:claude',
        'own:own-1',
      });

      final taken = settings.withoutPrivateAgreement('ja', 'assistant:claude');
      expect(taken.agreedToSend('ja', 'assistant:claude'), isFalse);
      expect(taken.agreedToSend('ja', 'own:own-1'), isTrue);
      expect(
        taken
            .withoutPrivateAgreement('ko', 'assistant:claude')
            .privateAgreements
            .keys,
        ['ja'],
        reason: 'a studyset agreed for none is left out',
      );
    });

    test('survive a round trip, in the thirteenth schema, left out while '
        'there are none; a payload from before has none', () {
      final settings = const PersonSettings()
          .withPrivateAgreements(['ja'], 'assistant:claude')
          .withPrivateAgreements(['ja', 'ko'], 'own:own-1');

      expect(settingsSchemaVersion, greaterThanOrEqualTo(13));
      expect(decodeSettingsPayload(encodeSettingsPayload(settings)), settings);
      expect(
        decodePayload(
          encodeSettingsPayload(const PersonSettings()),
          newestSchema: settingsSchemaVersion,
        ).keys,
        isNot(contains('privateAgreements')),
      );
      expect(
        decodeSettingsPayload(
          encodePayload(12, {'studyTags': <String, Object?>{}}),
        ).privateAgreements,
        isEmpty,
      );
    });

    test('that are malformed are skipped, keeping the rest', () {
      final read = decodeSettingsPayload(
        encodePayload(settingsSchemaVersion, {
          'studyTags': <String, Object?>{},
          'privateAgreements': {
            'ja': ['assistant:claude', 3],
            'ko': 'assistant:claude',
            'zh': <Object?>[],
          },
        }),
      );

      expect(read.privateAgreements, {
        'ja': {'assistant:claude'},
      });
    });

    test("hold, as two devices' settings fold, only where both hold them, "
        'as Count me: an older row, or one written before a Take back, '
        'never sends a private studyset again', () {
      final both = const PersonSettings()
          .withPrivateAgreements(['ja', 'ko'], 'assistant:claude')
          .withPrivateAgreements(['ja'], 'own:own-1');
      final takenBack = const PersonSettings().withPrivateAgreements([
        'ja',
      ], 'assistant:claude');

      expect(both.foldedWith(takenBack).privateAgreements, {
        'ja': {'assistant:claude'},
      });
      expect(takenBack.foldedWith(both).privateAgreements, {
        'ja': {'assistant:claude'},
      });
      expect(both.foldedWith(both), both);
    });
  });

  group('checking what is written in a private studyset (ADR 0024)', () {
    test('is asked until answered; agreed, it is an agreement as an '
        "assistant's, declined it is declined, and taken back it is asked "
        'again', () {
      const settings = PersonSettings();
      expect(settings.grammarAnswerOf('ja'), isNull);

      final agreed = settings.withGrammarAnswer('ja', check: true);
      expect(agreed.grammarAnswerOf('ja'), isTrue);
      expect(agreed.agreedToSend('ja', grammarAgreementKey), isTrue);
      expect(agreed.grammarAnswerOf('ko'), isNull);

      final declined = agreed.withGrammarAnswer('ja', check: false);
      expect(declined.grammarAnswerOf('ja'), isFalse);
      expect(
        declined.agreedToSend('ja', grammarAgreementKey),
        isFalse,
        reason: 'one answer at a time',
      );

      expect(declined.withoutGrammarAnswer('ja').grammarAnswerOf('ja'), isNull);
      expect(agreed.withoutGrammarAnswer('ja').grammarAnswerOf('ja'), isNull);
    });

    test('survives a round trip, in the fourteenth schema, the declined '
        'left out while there are none; a payload from before declined '
        'none', () {
      final settings = const PersonSettings()
          .withGrammarAnswer('ja', check: true)
          .withGrammarAnswer('ko', check: false)
          .withGrammarAnswer('de', check: false);

      expect(settingsSchemaVersion, greaterThanOrEqualTo(14));
      final read = decodeSettingsPayload(encodeSettingsPayload(settings));
      expect(read, settings);
      expect(read.grammarAnswerOf('ja'), isTrue);
      expect(read.grammarAnswerOf('ko'), isFalse);
      expect(
        decodePayload(
          encodeSettingsPayload(const PersonSettings()),
          newestSchema: settingsSchemaVersion,
        ).keys,
        isNot(contains('grammarDeclined')),
      );
      expect(
        decodeSettingsPayload(
          encodePayload(13, {'studyTags': <String, Object?>{}}),
        ).grammarDeclined,
        isEmpty,
      );
    });

    test("is checked, as two devices' settings fold, only where both "
        'agreed, and declined where either declined: an older row never '
        'sends what was declined since', () {
      final agreed = const PersonSettings().withGrammarAnswer(
        'ja',
        check: true,
      );
      final declined = const PersonSettings().withGrammarAnswer(
        'ja',
        check: false,
      );

      for (final folded in [
        agreed.foldedWith(declined),
        declined.foldedWith(agreed),
      ]) {
        expect(folded.grammarAnswerOf('ja'), isFalse);
      }
      expect(
        agreed.foldedWith(const PersonSettings()).grammarAnswerOf('ja'),
        isNull,
        reason: 'a row not agreeing asks again',
      );
    });
  });

  group("the offer to add readings to hints (the developer's, 27 Nov "
      '2026)', () {
    test('is made once per studyset, kept in the sixteenth schema, left '
        'out while none was; folding keeps it where either device made '
        'it', () {
      final offered = const PersonSettings().withHintReadingsOffered('ja');
      expect(offered.hintReadingsOffered, {'ja'});
      expect(const PersonSettings().hintReadingsOffered, isEmpty);

      expect(settingsSchemaVersion, greaterThanOrEqualTo(16));
      expect(decodeSettingsPayload(encodeSettingsPayload(offered)), offered);
      expect(
        decodePayload(
          encodeSettingsPayload(const PersonSettings()),
          newestSchema: settingsSchemaVersion,
        ).keys,
        isNot(contains('hintReadingsOffered')),
      );
      expect(
        decodeSettingsPayload(
          encodePayload(15, {'studyTags': <String, Object?>{}}),
        ).hintReadingsOffered,
        isEmpty,
      );
      for (final folded in [
        offered.foldedWith(const PersonSettings()),
        const PersonSettings().foldedWith(offered),
      ]) {
        expect(folded.hintReadingsOffered, {'ja'});
      }
    });
  });
}
