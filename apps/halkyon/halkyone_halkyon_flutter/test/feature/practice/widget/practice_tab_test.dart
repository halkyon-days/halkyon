import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_card.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_review_gateway.dart';
import '../../../support/memory_studyset_tab_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// A studyset's Practice tab (ADR 0082, D3): its environments, each heading
/// its scenarios, added from Add material.
void main() {
  late FakeStudysetGateway studysets;
  late FakePracticeGateway practiceGateway;
  late FakeReviewGateway reviewGateway;
  late FakeCardGateway cardGateway;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'git',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Git',
            description: RichContent.empty(),
            subject: Subject.softwareEngineering.id,
          ),
        ),
      )
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Japanese',
            description: RichContent.empty(),
            subject: Subject.languages.id,
          ),
        ),
      )
      ..receiveRemoteChange(
        'branches',
        encodeStudysetPayload(StudysetContent.titled('Branches')),
        parentId: 'git',
      );
    practiceGateway = FakePracticeGateway();
    reviewGateway = FakeReviewGateway();
    cardGateway = FakeCardGateway();
  });

  Future<void> showApp(
    WidgetTester tester,
    String studysetId, {
    MemoryStudysetTabStore? tabs,
    String? location,
  }) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        practiceGateway: practiceGateway,
        cardGateway: cardGateway,
        reviewGateway: reviewGateway,
        studysetTabStore: tabs,
      ),
      location: location ?? RoutePaths.studyset(studysetId),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> openPractice(WidgetTester tester) async {
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
  }

  /// An environment in Git, with a scenario in [scenarioIn].
  Future<void> stored(WidgetTester tester, {String scenarioIn = 'git'}) =>
      tester.runAsync(() async {
        final practice = PracticeRepository(practiceGateway);
        final env = await practice.createEnvironment(
          'git',
          const EnvironmentContent(title: 'Git on Ubuntu', memoryMb: 1536),
        );
        await practice.createScenario(
          scenarioIn,
          env.id,
          ScenarioContent(
            title: 'A botched merge',
            task: RichContent.plain('Finish the merge.'),
            setup: 'git init',
            check: 'true',
            hints: [RichContent.plain('Look at git status.')],
            solution: RichContent.plain('Edit the file, then git add it.'),
          ),
        );
        await practice.dispose();
      });

  testWidgets('without practice, there is no Practice tab, so the four '
      "others keep their room (the developer's, 19 Dec 2026)", (tester) async {
    await showApp(tester, 'git');

    expect(find.text('Files'), findsOneWidget);
    expect(find.text('Practice'), findsNothing);
  });

  testWidgets('a topic below an environment has the tab, saying it has no '
      'practice of its own yet', (tester) async {
    await tester.runAsync(() async {
      final practice = PracticeRepository(practiceGateway);
      await practice.createEnvironment(
        'git',
        const EnvironmentContent(title: 'Git on Ubuntu'),
      );
      await practice.dispose();
    });
    await showApp(tester, 'branches');
    await openPractice(tester);

    expect(find.text('No practice yet'), findsOneWidget);
  });

  testWidgets('an environment heads its scenarios, its release and size '
      'below its name', (tester) async {
    await stored(tester);
    await showApp(tester, 'git');
    await openPractice(tester);

    expect(find.text('Git on Ubuntu'), findsOneWidget);
    expect(
      find.text(
        'Ubuntu 24.04 · 2 processors · 1.5 GB memory · 10 GB disk',
      ),
      findsOneWidget,
    );
    expect(find.text('A botched merge'), findsOneWidget);
  });

  testWidgets('each scenario says when it is due: new until practised, then '
      'on its own schedule (ADR 0082, D5)', (tester) async {
    await stored(tester);
    await showApp(tester, 'git');
    await openPractice(tester);

    expect(find.text('New'), findsOneWidget);
  });

  testWidgets('a scenario practised and rated Easy yesterday is due again '
      'some days on', (tester) async {
    await stored(tester);
    final scenario = await tester.runAsync(() async {
      final practice = PracticeRepository(practiceGateway);
      final all = await practice.scenariosOf('git');
      await practice.dispose();
      return all.single;
    });
    await reviewGateway.insert([
      (
        id: '',
        cardId: scenario!.id,
        rating: Rating.easy.value,
        reviewedAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
        durationMs: 60000,
        mode: StudyMode.practice.value,
      ),
    ]);
    await showApp(tester, 'git');
    await openPractice(tester);

    expect(find.text('New'), findsNothing);
    expect(find.textContaining(RegExp('^Due (tomorrow|in)')), findsOneWidget);
  });

  testWidgets('left on Practice, a studyset opens on it once its practice '
      'is read, and keeps it', (tester) async {
    await stored(tester);
    final tabs = MemoryStudysetTabStore({'git': 'practice'});
    await showApp(tester, 'git', tabs: tabs);

    expect(find.text('A botched merge'), findsOneWidget);
    expect(tabs.kept, {'git': 'practice'});
  });

  testWidgets("a topic's scenarios show under the environment above them "
      'they run in, which says where it is from', (tester) async {
    await stored(tester, scenarioIn: 'branches');
    await showApp(tester, 'branches');
    await openPractice(tester);

    expect(find.text('Git on Ubuntu'), findsOneWidget);
    expect(find.textContaining('From Git'), findsOneWidget);
    expect(find.text('A botched merge'), findsOneWidget);
  });

  testWidgets('Add material makes a practice environment, which then shows '
      'in the tab; a scenario is offered only once one is there', (
    tester,
  ) async {
    await showApp(tester, 'git');
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    expect(find.text('Practice scenario'), findsNothing);
    await tester.tap(find.text('Practice environment'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Name'),
      'Go on Ubuntu',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'cloud-init'),
      'snap: [go]',
    );
    await tester.pump();
    final fresh = find.text('Fresh VM for every scenario');
    await tester.ensureVisible(fresh);
    await tester.tap(fresh);
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    // the tab came with it, and shows it
    expect(find.text('Practice'), findsOneWidget);
    expect(find.text('Go on Ubuntu'), findsOneWidget);
    final made = await tester.runAsync(() async {
      final practice = PracticeRepository(practiceGateway);
      final all = await practice.environmentsOf('git');
      await practice.dispose();
      return all;
    });
    expect(made!.single.content.cloudInit, 'snap: [go]');
    expect(made.single.content.freshVm, isTrue);

    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    expect(find.text('Practice scenario'), findsOneWidget);
  });

  testWidgets('Add material offers practice only for coding subjects, so '
      "a language's keeps its choices few (the developer's, 19 Dec 2026)", (
    tester,
  ) async {
    await showApp(tester, 'japanese');
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();

    expect(find.text('Create a note'), findsOneWidget);
    expect(find.text('Practice environment'), findsNothing);
    expect(find.text('Practice scenario'), findsNothing);
  });

  testWidgets('a topic of a coding subject offers practice too: the subject '
      "is its top studyset's", (tester) async {
    await showApp(tester, 'branches');
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();

    expect(find.text('Practice environment'), findsOneWidget);
  });

  group('Practising (until the VM, on the own machine)', () {
    Future<void> openScenario(WidgetTester tester) async {
      await stored(tester);
      await showApp(tester, 'git');
      await openPractice(tester);
      await tester.tap(find.text('A botched merge'));
      await tester.pumpAndSettle();
    }

    testWidgets('a scenario opens on its task, its setup to run, and its '
        'hints one at a time', (tester) async {
      await openScenario(tester);

      expect(
        find.text('Finish the merge.', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('git init'), findsOneWidget);
      expect(
        find.text('Look at git status.', findRichText: true),
        findsNothing,
      );
      await tester.tap(find.text('Show hint 1'));
      await tester.pumpAndSettle();
      expect(
        find.text('Look at git status.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('solved, it is rated, which puts it on its schedule', (
      tester,
    ) async {
      await openScenario(tester);

      await tester.tap(find.text('I solved it'));
      await tester.pumpAndSettle();
      // Bad is for giving up or seeing the way (ADR 0082, D5)
      expect(find.text('Bad'), findsNothing);
      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();

      expect(reviewGateway.rows, hasLength(1));
      expect(reviewGateway.rows.single.mode, 'practice');
      expect(reviewGateway.rows.single.rating, Rating.good.value);
      expect(find.text('New'), findsNothing);
      expect(find.textContaining(RegExp('^Due')), findsOneWidget);
    });

    testWidgets('Show me the way shows the solution and rates it Bad', (
      tester,
    ) async {
      await openScenario(tester);

      await tester.tap(find.text('Show me the way'));
      await tester.pumpAndSettle();

      expect(
        find.text('Edit the file, then git add it.', findRichText: true),
        findsOneWidget,
      );
      expect(reviewGateway.rows.single.rating, Rating.again.value);
      expect(find.text('I solved it'), findsNothing);
    });
  });

  group("Today's practice (ADR 0082, D6)", () {
    /// Three new scenarios in Git.
    Future<void> threeNew(WidgetTester tester) => tester.runAsync(() async {
      final practice = PracticeRepository(practiceGateway);
      final env = await practice.createEnvironment(
        'git',
        const EnvironmentContent(title: 'Git on Ubuntu'),
      );
      for (final title in ['Merge', 'Rebase', 'Bisect']) {
        await practice.createScenario(
          'git',
          env.id,
          ScenarioContent(
            title: title,
            task: RichContent.plain('Do it.'),
            check: 'true',
          ),
        );
      }
      await practice.dispose();
    });

    /// The Practice button as it shows: with its words, or folded into its
    /// icon where the tabs leave no room for them.
    Finder practiceButton(int count) => find
        .byWidgetPredicate(
          (widget) => switch (widget) {
            Text(:final data) => data == 'Practice ($count)',
            Tooltip(:final message) => message == 'Practice ($count)',
            _ => false,
          },
        )
        .hitTestable();

    Future<void> solve(WidgetTester tester) async {
      await tester.tap(find.text('I solved it'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();
    }

    testWidgets('Practice goes through the 2 new scenarios of the day, one '
        'after another, and says when it is done', (tester) async {
      await threeNew(tester);
      await showApp(tester, 'git');
      await openPractice(tester);

      await tester.tap(practiceButton(2));
      await tester.pumpAndSettle();
      expect(find.text("Today's practice · 2 left"), findsOneWidget);
      expect(find.text('Merge'), findsWidgets);

      await solve(tester);
      expect(find.text("Today's practice · the last"), findsOneWidget);
      await solve(tester);

      expect(find.text("That's today's practice done."), findsOneWidget);
      expect(reviewGateway.rows, hasLength(2));
      expect(practiceButton(2), findsNothing);
      expect(practiceButton(1), findsNothing);
    });

    testWidgets('closing a scenario unrated ends the practice there', (
      tester,
    ) async {
      await threeNew(tester);
      await showApp(tester, 'git');
      await openPractice(tester);

      await tester.tap(practiceButton(2));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text("Today's practice · 2 left"), findsNothing);
      expect(reviewGateway.rows, isEmpty);
      expect(practiceButton(2), findsOneWidget);
    });
  });

  testWidgets("the study plan's Next up offers today's practice, its "
      'topics counted in it, after the cards due, and starts it (ADR 0082, '
      'D6)', (tester) async {
    await stored(tester, scenarioIn: 'branches');
    await tester.runAsync(() async {
      final cards = CardRepository(cardGateway);
      await cards.create(
        'git',
        CardContent(
          front: RichContent.plain('HEAD'),
          back: RichContent.plain('where you are'),
        ),
      );
      await cards.dispose();
    });
    await showApp(tester, 'git');
    await tester.tap(find.text('Study plan'));
    await tester.pumpAndSettle();

    final practise = find.text('Practice 1 scenario');
    expect(
      tester.getTopLeft(practise).dy,
      greaterThan(tester.getTopLeft(find.text('Study 1 flashcard')).dy),
    );
    await tester.tap(practise);
    await tester.pumpAndSettle();
    await tester.tap(find.text('I solved it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Good'));
    await tester.pumpAndSettle();

    expect(reviewGateway.rows, hasLength(1));
    expect(practise, findsNothing);
    expect(find.text('Study 1 flashcard'), findsOneWidget);
  });

  testWidgets('in the Library, a studyset with practice alone left counts as '
      'one to study, and its button starts it', (tester) async {
    await stored(tester, scenarioIn: 'branches');
    await showApp(tester, 'git', location: RoutePaths.library);

    final button = find.descendant(
      of: find.widgetWithText(StudysetCard, 'Git'),
      matching: find.byTooltip('Practice'),
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text("Today's practice · the last"), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.widgetWithText(StudysetCard, 'Git')),
    );
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(StudysetCard, 'Git'), findsOneWidget);
    expect(find.widgetWithText(StudysetCard, 'Japanese'), findsNothing);
  });

  testWidgets("a topic's button beside the studyset starts its practice", (
    tester,
  ) async {
    await stored(tester, scenarioIn: 'branches');
    await showApp(tester, 'git');

    // All topics, then Branches
    expect(find.byTooltip('Practice'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Practice').last);
    await tester.pumpAndSettle();
    expect(find.text("Today's practice · the last"), findsOneWidget);
  });

  group("the Study button (the developer's, 20 Dec 2026)", () {
    Finder inAppBar(String label) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(label));

    testWidgets('without cards, practises what is left today', (tester) async {
      await stored(tester, scenarioIn: 'branches');
      await showApp(tester, 'git');

      await tester.tap(inAppBar('Practice 1 scenario'));
      await tester.pumpAndSettle();
      expect(find.text("Today's practice · the last"), findsOneWidget);
    });

    testWidgets("with cards, stays the cards', past the day's limits too", (
      tester,
    ) async {
      await stored(tester, scenarioIn: 'branches');
      await tester.runAsync(() async {
        final cards = CardRepository(cardGateway);
        final id = await cards.create(
          'git',
          CardContent(
            front: RichContent.plain('HEAD'),
            back: RichContent.plain('where you are'),
          ),
        );
        await cards.dispose();
        final reviews = ReviewRepository(reviewGateway);
        await reviews.record(
          cardId: id,
          rating: Rating.easy,
          reviewedAt: clock.now(),
          duration: const Duration(seconds: 2),
        );
        await reviews.dispose();
      });
      await showApp(tester, 'git');

      expect(inAppBar('Keep going'), findsOneWidget);
      expect(inAppBar('Practice 1 scenario'), findsNothing);
    });
  });
}
