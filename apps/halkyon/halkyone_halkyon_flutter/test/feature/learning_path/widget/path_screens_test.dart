import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/confetti_burst.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_runner_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_scroll_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_path_answer_gateway.dart';
import '../../../support/fake_settings_gateway.dart';
import '../../../support/memory_studyset_tab_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakeLearningPathGateway pathGateway;
  late FakePathAnswerGateway answers;
  late FakeFilePicker files;
  late FakeNoteGateway noteGateway;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    pathGateway = FakeLearningPathGateway();
    answers = FakePathAnswerGateway();
    files = FakeFilePicker();
    noteGateway = FakeNoteGateway();
  });

  Future<void> showApp(
    WidgetTester tester,
    String location, {
    DeviceSettings deviceSettings = const DeviceSettings(),
    Size size = const Size(1200, 1000),
    StudysetTabStore? tabs,
    PersonSettings? settings,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        pathGateway: pathGateway,
        answerGateway: answers,
        noteGateway: noteGateway,
        files: files,
        deviceSettings: deviceSettings,
        studysetTabStore: tabs,
        settingsGateway: settings == null
            ? null
            : (FakeSettingsGateway()..receiveRemoteRow(
                'settings',
                encodeSettingsPayload(settings),
              )),
      ),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// A menu item acts in the frame after its menu closes.
  Future<void> chooseInMenu(WidgetTester tester, String item) async {
    await tester.tap(find.text(item));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  LearningPathRepository repository() {
    final paths = LearningPathRepository(pathGateway);
    addTearDown(paths.dispose);
    return paths;
  }

  StepContent step(StepKind kind, String title, [Exercise? exercise]) {
    final content = StepContent.empty(kind)
        .withField(StepField.title, title)
        .withField(StepField.body, RichContent.plain('$title body'));
    return exercise == null
        ? content
        : content.withField(StepField.exercise, exercise);
  }

  testWidgets('the studyset opens on its paths while one is unfinished', (
    tester,
  ) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));

    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(find.text('Particles'), findsOneWidget);
  });

  testWidgets('a studyset opens again on the part it was left on, here, '
      'even with a path unfinished; a tab kept before there were parts '
      'counts as its part', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));

    await showApp(
      tester,
      RoutePaths.studyset('japanese'),
      tabs: MemoryStudysetTabStore({'japanese': 'notes'}),
    );

    expect(shownPart(tester), StudysetPart.material);
  });

  testWidgets('the part a studyset shows, chosen on opening or by the '
      'person, is kept for the next time', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    final tabs = MemoryStudysetTabStore();

    await showApp(tester, RoutePaths.studyset('japanese'), tabs: tabs);
    expect(shownPart(tester), StudysetPart.plan);
    expect(tabs.kept, {'japanese': 'plan'});

    await openPart(tester, 'Material');
    // The material's tab, which says the part too: the paths, the first
    // with something in it.
    expect(tabs.kept, {'japanese': 'paths'});
    await tester.tap(find.widgetWithText(Tab, 'Notes'));
    await tester.pumpAndSettle();
    expect(tabs.kept, {'japanese': 'notes'});
    await openPart(tester, 'Study plan');
    expect(tabs.kept, {'japanese': 'plan'});
  });

  testWidgets('the study plan names the next step of each path under way, '
      'and how far every path has come; a tap opens the path', (
    tester,
  ) async {
    final paths = repository();
    final particles = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    final read = await paths.createStep(
      particles,
      StepKind.info,
      step(StepKind.info, 'Read'),
    );
    await paths.createStep(
      particles,
      StepKind.info,
      step(StepKind.info, 'は and が'),
    );
    await paths.createStep(
      particles,
      StepKind.info,
      step(StepKind.info, 'More'),
    );
    final verbs = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Verbs'),
    );
    await paths.createStep(verbs, StepKind.info, step(StepKind.info, 'Groups'));
    final progress = PathProgressRepository(answers);
    addTearDown(progress.dispose);
    await progress.record(read.stepId, AnswerOutcome.continued);

    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(shownPart(tester), StudysetPart.plan);
    // The path under way, not the one not begun yet.
    expect(find.text('Continue “Particles”'), findsOneWidget);
    expect(find.text('Step 2 of 3: は and が'), findsOneWidget);
    expect(find.text('Start “Verbs”'), findsNothing);
    expect(find.text('1 of 3 steps'), findsOneWidget);
    expect(find.text('0 of 1 step'), findsOneWidget);
    // Managing the paths is the material's.
    expect(find.byTooltip('Path options'), findsNothing);

    await tester.tap(find.text('Verbs'));
    await tester.pumpAndSettle();
    expect(find.byType(PathRunnerScreen), findsOneWidget);
  });

  testWidgets('with no path under way, the study plan offers to start the '
      'first one not finished', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));

    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(find.text('Start “Particles”'), findsOneWidget);
    expect(find.text('Step 1 of 1: Read'), findsOneWidget);
  });

  testWidgets('a studyset with only notes opens on them', (tester) async {
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    await notes.create(
      'japanese',
      NoteContent(title: 'Particles', body: RichContent.empty()),
    );

    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(shownPart(tester), StudysetPart.material);
    expect(find.text('Particles'), findsOneWidget);
  });

  testWidgets("notes only in its topics don't open the studyset on its own "
      'empty notes', (tester) async {
    studysets.receiveRemoteChange(
      'grammar',
      encodeStudysetPayload(StudysetContent.titled('Grammar')),
      parentId: 'japanese',
    );
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    await notes.create(
      'grammar',
      NoteContent(title: 'Particles', body: RichContent.empty()),
    );

    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(shownPart(tester), StudysetPart.material);
  });

  testWidgets('without paths, the studyset opens on its flashcards', (
    tester,
  ) async {
    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(find.text('No flashcards yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, 'Paths'));
    await tester.pumpAndSettle();
    expect(find.text('No paths yet'), findsOneWidget);
    await openPart(tester, 'Study plan');
    expect(find.text('No learning paths yet'), findsOneWidget);
  });

  testWidgets('Create a path asks for a title, then opens the path to write; '
      'a step added opens too, and leaving it saves it', (tester) async {
    await showApp(tester, RoutePaths.studyset('japanese'));

    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Create a path');
    await tester.enterText(find.byType(TextField).first, 'Particles');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Edit path'), findsOneWidget);

    await tester.tap(find.text('Add step'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Single choice');
    expect(find.text('Edit step · Single choice'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Which one?');
    await tester.pump();
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Edit path'), findsOneWidget);
    expect(find.text('Which one?'), findsOneWidget);
  });

  testWidgets("the path editor groups the path's details in one card and its "
      'steps in another, filling the window below', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await showApp(tester, RoutePaths.editPath('japanese', id));

    final cards = find.byType(SectionCard);
    expect(cards, findsNWidgets(2));
    Finder inCard(int index, Finder part) =>
        find.descendant(of: cards.at(index), matching: part);
    for (final part in ['Particles', 'Description', 'Add a description']) {
      expect(inCard(0, find.text(part)), findsOneWidget, reason: part);
    }
    expect(inCard(0, find.widgetWithText(ActionChip, 'Add tags')), findsOne);
    for (final part in ['Steps', 'Add step', 'Read']) {
      expect(inCard(1, find.text(part)), findsOneWidget, reason: part);
    }
    // 12 above the screen's foot (inside the shell's panel).
    final screen = find
        .ancestor(of: cards.at(1), matching: find.byType(Scaffold))
        .first;
    expect(
      tester.getRect(cards.at(1)).bottom,
      moreOrLessEquals(tester.getRect(screen).bottom - 12, epsilon: 1),
    );
  });

  testWidgets('imports a path from a file, saying what came in and what was '
      'left out', (tester) async {
    files.next = (
      name: 'particles.json',
      bytes: utf8.encode(
        '{"path": {"title": "Particles", "steps": ['
        '{"title": "Read", "type": "info", "content": ['
        '{"type": "paragraph", "text": "は marks the topic"},'
        '{"type": "image", "src": "https://example.org/x.png"}]}]}}',
      ),
    );
    await showApp(tester, RoutePaths.studyset('japanese'));

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import content'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learning paths'));
    await tester.pumpAndSettle();

    expect(files.asked.single, ['json']);
    expect(
      find.textContaining('Imported "Particles" with 1 step.'),
      findsOneWidget,
    );
    expect(find.textContaining('1 block was left out'), findsOneWidget);
    // The paths show by themselves.
    expect(shownPart(tester), StudysetPart.material);
    expect(find.text('Particles'), findsOneWidget);
  });

  testWidgets("imports several paths at once, in the order of their files' "
      'names', (tester) async {
    Uint8List path(String title) => utf8.encode(
      '{"path": {"title": "$title", "steps": ['
      '{"title": "Read", "type": "info"}]}}',
    );
    files.nextMany = [
      (name: '02-particles.json', bytes: path('Particles')),
      (name: '01-state-of-being.json', bytes: path('State-of-being')),
    ];
    await showApp(tester, RoutePaths.studyset('japanese'));

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import content'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learning paths'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Imported 2 paths with 2 steps.'),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.text('State-of-being')).dy,
      lessThan(tester.getTopLeft(find.text('Particles')).dy),
    );
  });

  testWidgets('an import shows the paths at once, and how far it has come '
      'above those it adds', (tester) async {
    Uint8List path(String title) => utf8.encode(
      '{"path": {"title": "$title", "steps": ['
      '{"title": "Read", "type": "info"}]}}',
    );
    files.nextMany = [
      (name: '01.json', bytes: path('State-of-being')),
      (name: '02.json', bytes: path('Particles')),
    ];
    final hold = Completer<void>();
    pathGateway.holdSteps = hold;
    await showApp(tester, RoutePaths.studyset('japanese'));
    expect(shownPart(tester), StudysetPart.material);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import content'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learning paths'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(shownPart(tester), StudysetPart.material);
    expect(
      find.text('Importing path 1 of 2: “State-of-being”…'),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    pathGateway.holdSteps = null;
    hold.complete();
    await tester.pumpAndSettle();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      find.textContaining('Imported 2 paths with 2 steps.'),
      findsOneWidget,
    );
  });

  testWidgets('a note written from Add material shows in the material on '
      'coming back, as flashcards do', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await showApp(tester, RoutePaths.studyset('japanese'));
    expect(shownPart(tester), StudysetPart.plan);

    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Create a note');
    await tester.enterText(find.byType(TextField), 'Topic or subject');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(shownPart(tester), StudysetPart.material);
    expect(find.text('Topic or subject'), findsOneWidget);
  });

  testWidgets('works through a path: an info step, a choice answered wrong '
      'then right, and the finish', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await paths.createStep(
      id,
      StepKind.singleChoice,
      step(
        StepKind.singleChoice,
        'Which marks the topic?',
        const SingleChoice(options: ['は', 'が'], correct: 0),
      ),
    );
    await showApp(tester, RoutePaths.path('japanese', id));

    expect(find.text('Read'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Which marks the topic?'), findsOneWidget);
    await tester.tap(find.text('が'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Check answers'));
    await tester.pumpAndSettle();
    expect(find.text('Not quite'), findsOneWidget);

    await tester.tap(find.text('は'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Check answers'));
    await tester.pumpAndSettle();
    expect(find.text('Correct!'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Finish'));
    await tester.pumpAndSettle();
    expect(find.text('You finished this path'), findsOneWidget);
    expect(find.text('2 steps complete.'), findsOneWidget);
  });

  group('the Scroll view (decided 10 Nov 2026)', () {
    const scrolling = PersonSettings(
      study: StudyOptions(pathView: PathView.scroll),
    );
    final page = find.byKey(pathPageKey);
    final outline = find.byKey(pathOutlineKey);
    Finder onPage(String text) =>
        find.descendant(of: page, matching: find.text(text));
    Finder inOutline(String text) =>
        find.descendant(of: outline, matching: find.text(text));

    /// A path of a text step, a question and another text step.
    Future<(String, String)> particles() async {
      final paths = repository();
      final id = await paths.createPath(
        'japanese',
        LearningPathContent.titled('Particles'),
      );
      final (:stepId, revisionId: _) = await paths.createStep(
        id,
        StepKind.info,
        step(StepKind.info, 'Read'),
      );
      await paths.createStep(
        id,
        StepKind.singleChoice,
        step(
          StepKind.singleChoice,
          'Which marks the topic?',
          const SingleChoice(options: ['は', 'が'], correct: 0),
        ),
      );
      await paths.createStep(id, StepKind.info, step(StepKind.info, 'After'));
      return (id, stepId);
    }

    testWidgets('the steps run on one page up to the first question not '
        'answered right, which is answered in place; then the page runs on '
        'to the finish; beside it the outline, the steps beyond locked', (
      tester,
    ) async {
      final (id, readId) = await particles();
      await showApp(
        tester,
        RoutePaths.path('japanese', id),
        settings: scrolling,
      );

      expect(onPage('Read'), findsOneWidget);
      expect(onPage('Which marks the topic?'), findsOneWidget);
      expect(onPage('After'), findsNothing);
      expect(inOutline('After'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Continue'), findsNothing);
      // The text step above the question was read to its end.
      final progress = PathProgressRepository(answers);
      addTearDown(progress.dispose);
      expect(
        (await progress.of({readId: StepKind.info}))[readId]?.done,
        isTrue,
      );

      await tester.tap(find.text('が'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Check answers'));
      await tester.pumpAndSettle();
      expect(find.text('Not quite'), findsOneWidget);
      expect(onPage('After'), findsNothing);

      await tester.tap(find.text('は'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Check answers'));
      await tester.pumpAndSettle();
      expect(find.text('Correct!'), findsOneWidget);
      expect(onPage('After'), findsOneWidget);

      final finish = find.widgetWithText(FilledButton, 'Finish');
      await tester.ensureVisible(finish);
      await tester.pumpAndSettle();
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(find.text('You finished this path'), findsOneWidget);
    });

    testWidgets('on a phone the outline opens from the bar, and a step '
        'tapped in it is scrolled to', (tester) async {
      final (id, _) = await particles();
      await showApp(
        tester,
        RoutePaths.path('japanese', id),
        settings: scrolling,
        size: const Size(400, 800),
      );
      expect(outline, findsNothing);

      await tester.tap(find.byTooltip('Outline'));
      await tester.pumpAndSettle();
      expect(inOutline('After'), findsOneWidget);

      await tester.tap(inOutline('Which marks the topic?'));
      await tester.pumpAndSettle();
      expect(outline, findsNothing);
      expect(onPage('Which marks the topic?'), findsOneWidget);
    });
  });

  group('finishing a path', () {
    final confetti = find.descendant(
      of: find.byType(ConfettiBurst),
      matching: find.byType(CustomPaint),
    );
    Future<void> finish(WidgetTester tester) async {
      final paths = repository();
      final id = await paths.createPath(
        'japanese',
        LearningPathContent.titled('Particles'),
      );
      await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
      await showApp(tester, RoutePaths.path('japanese', id));
      await tester.tap(find.widgetWithText(FilledButton, 'Finish'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('You finished this path'), findsOneWidget);
    }

    testWidgets('bursts confetti once, which then clears', (tester) async {
      await finish(tester);
      expect(confetti, findsOneWidget);

      // It ends by itself.
      await tester.pumpAndSettle();
      expect(confetti, findsNothing);
    });

    testWidgets('bursts no confetti with animations switched off on the '
        'device', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await finish(tester);
      expect(confetti, findsNothing);
    });
  });

  testWidgets('on a phone, the way on is one wide button in the middle at '
      'the bottom, in the same place on every step; Back beside it once '
      'there is a step behind', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Listen'));
    await showApp(
      tester,
      RoutePaths.path('japanese', id),
      size: const Size(412, 892),
    );
    Rect onward(String label) =>
        tester.getRect(find.widgetWithText(FilledButton, label));

    final first = onward('Continue');
    expect(first.center.dx, moreOrLessEquals(206));
    expect(first.width, greaterThan(240));
    expect(first.top, greaterThan(892 * 0.75));
    expect(find.byTooltip('Back'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Listen'), findsOneWidget);
    expect(onward('Finish'), first);
    expect(
      tester.getRect(find.byTooltip('Back')).right,
      lessThan(first.left),
    );
  });

  testWidgets("the path's options at the top: Reset progress starts it "
      'afresh at its first step, with an Undo', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Listen'));
    await showApp(tester, RoutePaths.path('japanese', id));
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Listen'), findsOneWidget);

    await tester.tap(find.byTooltip('Path options'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Reset progress');
    expect(find.text('Reset progress?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();

    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Progress reset'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets("the path's options at the top: Delete asks, closes the path "
      'and takes it from the list; Undo brings it back', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await showApp(tester, RoutePaths.studyset('japanese'));
    await tester.tap(find.text('Particles'));
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);

    await tester.tap(find.byTooltip('Path options'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Delete');
    expect(find.text('Delete path?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Read'), findsNothing);
    expect(find.text('Path deleted'), findsOneWidget);
    expect(find.text('Particles'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Particles'), findsOneWidget);
    expect(pathGateway.deletions, isEmpty);
  });

  testWidgets("a path's More info, from its tile and from its runner, shows "
      'its ids', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await showApp(tester, RoutePaths.studyset('japanese'));
    // The paths are material; the plan only shows how far they came.
    await openPart(tester, 'Material');

    await tester.tap(find.byTooltip('Path options'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'More info');
    expect(find.text(id), findsOneWidget);
    expect(find.text('japanese'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Particles'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Path options'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'More info');
    expect(find.text(id), findsOneWidget);
  });

  testWidgets("a step's sources open from below its text, cited as the "
      'device cites, in the order of a reference list', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(
      id,
      StepKind.info,
      step(StepKind.info, 'Read').withField(StepField.sources, const [
        Source(authors: 'Tae Kim', year: '2014', title: 'A Guide'),
        Source(authors: 'Eri Banno', publisher: 'The Japan Times'),
      ]),
    );
    await showApp(
      tester,
      RoutePaths.path('japanese', id),
      deviceSettings: const DeviceSettings(
        citationStyle: CitationStyle.chicago,
      ),
    );

    await tester.tap(find.text('2 sources'));
    await tester.pumpAndSettle();

    final banno = find.text('Banno, Eri. The Japan Times, n.d.');
    final kim = find.text('Kim, Tae. A Guide. 2014.');
    expect(tester.getTopLeft(banno).dy, lessThan(tester.getTopLeft(kim).dy));
    expect(find.byTooltip('Edit sources'), findsNothing);
  });

  testWidgets('the step editor adds a source through its sheet, and saves '
      'it with the step', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    final (:stepId, revisionId: _) = await paths.createStep(
      id,
      StepKind.info,
      step(StepKind.info, 'Read'),
    );
    await showApp(tester, RoutePaths.pathStep('japanese', id, stepId));

    await tester.scrollUntilVisible(
      find.text('Add a source'),
      200,
      // The step's text has an editor, a scroll view of its own.
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Add a source'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Published in'),
      'Nature',
    );
    // The step's own title field is behind the sheet.
    await tester.enterText(
      find.widgetWithText(TextField, 'Title').last,
      'Sleep',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('Sleep. (n.d.). Nature.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    final [saved] = await paths.stepsOf(id);
    expect(saved.content.sources, const [
      Source(title: 'Sleep', container: 'Nature'),
    ]);
  });

  testWidgets('a step whose text opens with its own title as a heading '
      'shows the title once', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Kanji'),
    );
    await paths.createStep(
      id,
      StepKind.info,
      StepContent.empty(StepKind.info)
          .withField(StepField.title, 'What is Kanji?')
          .withField(
            StepField.body,
            RichContent({
              'document': {
                'type': 'page',
                'children': [
                  {
                    'type': 'heading',
                    'data': {
                      'level': 1,
                      'delta': [
                        {'insert': 'What is Kanji?'},
                      ],
                    },
                  },
                  {
                    'type': 'paragraph',
                    'data': {
                      'delta': [
                        {'insert': 'In Japanese…'},
                      ],
                    },
                  },
                ],
              },
            }),
          ),
    );
    await showApp(tester, RoutePaths.path('japanese', id));

    expect(
      find.textContaining('What is Kanji?', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('In Japanese…', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('fills the blanks by tapping words', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(
      id,
      StepKind.fillInTheBlank,
      step(
        StepKind.fillInTheBlank,
        'Fill in',
        const FillInTheBlank(passage: '私___学生です。', blanks: ['は']),
      ),
    );
    await showApp(tester, RoutePaths.path('japanese', id));

    await tester.tap(find.widgetWithText(ActionChip, 'は'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Check answers'));
    await tester.pumpAndSettle();

    expect(find.text('Correct!'), findsOneWidget);
  });

  testWidgets('a passage is one paragraph, its gaps standing in its lines; '
      'a filled gap tapped gives its word back', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(
      id,
      StepKind.fillInTheBlank,
      step(
        StepKind.fillInTheBlank,
        'Fill in',
        const FillInTheBlank(passage: '私___学生です。', blanks: ['は']),
      ),
    );
    await showApp(tester, RoutePaths.path('japanese', id));
    final passage = find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText().startsWith('私'),
    );

    expect(passage, findsOneWidget);
    expect(
      (tester.widget<RichText>(passage).text as TextSpan).toPlainText(),
      contains('学生です。'),
      reason: 'the text after the gap is in the same paragraph',
    );

    final inPassage = find.descendant(of: passage, matching: find.text('は'));
    await tester.tap(find.widgetWithText(ActionChip, 'は'));
    await tester.pumpAndSettle();
    expect(inPassage, findsOneWidget);
    expect(find.text('は'), findsOneWidget, reason: 'gone from the words');

    await tester.tap(inPassage);
    await tester.pumpAndSettle();
    expect(inPassage, findsNothing);
    expect(find.text('は'), findsOneWidget, reason: 'back among the words');
  });

  testWidgets('sorts items by tapping one and then its category', (
    tester,
  ) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(
      id,
      StepKind.dragAndDrop,
      step(
        StepKind.dragAndDrop,
        'Sort',
        const DragAndDrop(
          targets: ['Topic', 'Subject'],
          items: [
            DragItem(text: 'は', target: 0),
            DragItem(text: 'が', target: 1),
          ],
        ),
      ),
    );
    await showApp(tester, RoutePaths.path('japanese', id));

    await tester.tap(find.widgetWithText(ActionChip, 'は'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Topic'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'が'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subject'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Check answers'));
    await tester.pumpAndSettle();

    expect(find.text('Correct!'), findsOneWidget);
  });

  testWidgets('deleting a path asks, takes it from the list, and Undo '
      'brings it back', (tester) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await showApp(tester, RoutePaths.studyset('japanese'));
    // The paths are material; the plan only shows how far they came.
    await openPart(tester, 'Material');

    await tester.tap(find.byTooltip('Path options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete path?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Path deleted'), findsOneWidget);
    expect(find.text('Particles'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Particles'), findsOneWidget);
    expect(pathGateway.deletions, isEmpty);
  });

  testWidgets('a path shows its secondary title above its title; a long '
      'press opens its options, and resetting its progress asks first', (
    tester,
  ) async {
    final paths = repository();
    final id = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles').withSecondaryTitle('Lesson 1'),
    );
    await paths.createStep(id, StepKind.info, step(StepKind.info, 'Read'));
    await showApp(tester, RoutePaths.studyset('japanese'));
    // The paths are material; the plan only shows how far they came.
    await openPart(tester, 'Material');
    expect(
      tester.getRect(find.text('LESSON 1')).bottom,
      lessThanOrEqualTo(tester.getRect(find.text('Particles')).top),
    );

    await tester.longPress(find.text('Particles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset progress'));
    await tester.pumpAndSettle();
    expect(find.text('Reset progress?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();

    expect(find.text('Progress reset'), findsOneWidget);
  });
}
