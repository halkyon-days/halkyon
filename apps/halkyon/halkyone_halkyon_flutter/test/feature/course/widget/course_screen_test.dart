import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/board_canvas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_review_gateway.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// The person's courses (ADR 0079, D7): on top of the library, made from
/// its create button beside a studyset (A1); a course's steps by stages, added as studysets, a book's
/// chapters or the person's own, moved, removed; the course edited and
/// deleted. None where the instance keeps no courses.
void main() {
  late FakeCourseGateway courseGateway;
  late FakeStudysetGateway studysetGateway;
  late FakeCardGateway cardGateway;
  late FakeTagGateway tagGateway;
  late FakeReviewGateway reviewGateway;

  setUp(() {
    courseGateway = FakeCourseGateway();
    studysetGateway = FakeStudysetGateway();
    cardGateway = FakeCardGateway();
    tagGateway = FakeTagGateway();
    reviewGateway = FakeReviewGateway();
  });

  /// Writes what the app finds as it starts, through repositories of the
  /// test's own on the same gateways.
  Future<T> seed<T>(
    WidgetTester tester,
    Future<T> Function(
      CourseRepository courses,
      StudysetRepository studysets,
      CardRepository cards,
      TagRepository tags,
    )
    write,
  ) async {
    final result = await tester.runAsync(() async {
      final courses = CourseRepository(courseGateway);
      final studysets = StudysetRepository(studysetGateway);
      final cards = CardRepository(cardGateway);
      final tags = TagRepository(tagGateway);
      try {
        return await write(courses, studysets, cards, tags);
      } finally {
        await courses.dispose();
        await studysets.dispose();
        await cards.dispose();
        await tags.dispose();
      }
    });
    return result as T;
  }

  Future<String> studyset(StudysetRepository studysets, String title) =>
      studysets.create(
        StudysetContent(title: title, description: RichContent.empty()),
      );

  CourseContent course(String title) =>
      CourseContent(title: title, description: RichContent.empty());

  Future<void> show(
    WidgetTester tester, {
    String location = RoutePaths.library,
    String? language,
    double width = 1200,
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        courseGateway: courseGateway,
        studysetGateway: studysetGateway,
        cardGateway: cardGateway,
        tagGateway: tagGateway,
        reviewGateway: reviewGateway,
        deviceSettings: DeviceSettings(language: language),
      ),
      location: location,
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String tooltip, String item) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the library shows the courses on top, and opens one', (
    tester,
  ) async {
    await seed(tester, (courses, studysets, _, _) async {
      final go = await studyset(studysets, 'Go');
      final cloud = await courses.create(course('Cloud'));
      await courses.addStep(cloud, StudysetSubject(studysetId: go));
    });
    await show(tester);

    expect(find.byTooltip('Show studysets, courses or both'), findsOneWidget);
    expect(find.text('0 of 1 steps done'), findsOneWidget);

    await tester.tap(find.text('Cloud'));
    await tester.pumpAndSettle();
    expect(find.text('Stage 1'), findsOneWidget);
    expect(find.text('Go'), findsOneWidget);
  });

  // The developer's list of 17 Dec 2026: a search for courses.
  testWidgets("the Library's search finds courses by their title too", (
    tester,
  ) async {
    await seed(tester, (courses, studysets, _, _) async {
      await studyset(studysets, 'Go');
      await courses.create(course('Cloud'));
      await courses.create(course('Kubernetes'));
    });
    await show(tester);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kube');
    await tester.pumpAndSettle();
    expect(find.text('Kubernetes'), findsOneWidget);
    expect(find.text('Cloud'), findsNothing);
    expect(find.text('Go'), findsNothing);
    expect(find.text('No studysets match your search'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nothing');
    await tester.pumpAndSettle();
    expect(find.text('Kubernetes'), findsNothing);
    expect(find.text('No studysets match your search'), findsOneWidget);
  });

  testWidgets("a course's search fades the steps whose name doesn't hold "
      'it, the board staying whole', (tester) async {
    final id = await seed(tester, (courses, studysets, _, _) async {
      final go = await studyset(studysets, 'Go');
      final cloud = await courses.create(course('Cloud'));
      final read = await courses.addStep(
        cloud,
        OwnSubject(title: 'Read the book', description: RichContent.empty()),
      );
      await courses.addStep(
        cloud,
        StudysetSubject(studysetId: go),
        needs: {read},
      );
      return cloud;
    });
    await show(tester, location: RoutePaths.course(id));

    await tester.tap(find.byTooltip('Search steps'));
    await tester.pumpAndSettle();
    double opacityOf(String name) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(name), matching: find.byType(Opacity))
              .first,
        )
        .opacity;
    await tester.enterText(find.byType(TextField), 'go');
    await tester.pumpAndSettle();
    expect(find.text('Stage 1'), findsOneWidget);
    expect(opacityOf('Read the book'), lessThan(1));
    expect(opacityOf('Go'), 1);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No steps match your search'), findsOneWidget);

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(opacityOf('Read the book'), 1);
  });

  // The developer's list of 17 Dec 2026: a course is created beside a
  // studyset, from one button, no longer from the Library's menu.
  testWidgets('Create offers a studyset or a course; Course makes one and '
      'opens it', (tester) async {
    await seed(tester, (_, studysets, _, _) => studyset(studysets, 'Go'));
    await show(tester);

    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    expect(find.text('New course'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SheetTile, 'Studyset'), findsOneWidget);
    await tester.tap(find.widgetWithText(SheetTile, 'Course'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Kubernetes',
    );
    await tester.pump();
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Kubernetes'), findsOneWidget);
    expect(find.textContaining('No steps yet'), findsOneWidget);
  });

  testWidgets('on a phone, the + offers both too; Studyset makes one', (
    tester,
  ) async {
    await show(tester);
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SheetTile, 'Course'), findsOneWidget);
    await tester.tap(find.widgetWithText(SheetTile, 'Studyset'));
    await tester.pumpAndSettle();
    expect(find.text('Create studyset'), findsOneWidget);
  });

  testWidgets(
    'steps by stages, each waiting on those before; a gone one says so',
    (tester) async {
      final id = await seed(tester, (courses, studysets, _, _) async {
        final go = await studyset(studysets, 'Go');
        final cloud = await courses.create(course('Cloud'));
        final [(:stage, steps: _)] = (await courses.read()).single.stages;
        await courses.renameStage(cloud, stage.id, 'Reading');
        await courses.addStep(
          cloud,
          OwnSubject(title: 'Read the book', description: RichContent.empty()),
        );
        await courses.addStep(
          cloud,
          const StudysetSubject(studysetId: 'gone', topics: false),
        );
        await courses.addStage(cloud);
        await courses.addStep(cloud, StudysetSubject(studysetId: go));
        return cloud;
      });
      await show(tester, location: RoutePaths.course(id));

      expect(find.text('0 of 3 steps done'), findsOneWidget);
      expect(find.text('Reading'), findsOneWidget);
      expect(find.text('Stage 2'), findsOneWidget);
      expect(
        find.text('After Reading'),
        findsNothing,
        reason: 'the arrow says so',
      );
      expect(find.text('Its studyset is no longer there'), findsOneWidget);
      expect(find.text('Without its topics'), findsOneWidget);
    },
  );

  testWidgets("a book's chapters become steps, each after the one before", (
    tester,
  ) async {
    final id = await seed(tester, (courses, studysets, cards, tags) async {
      final book = await studyset(studysets, 'Kubernetes in Action');
      for (final chapter in ['Ch. 2', 'Ch. 1']) {
        final card = await cards.create(
          book,
          CardContent(
            front: RichContent.plain(chapter),
            back: RichContent.plain('back'),
          ),
        );
        await tags.setTagsOf(card, {await tags.create(chapter)});
      }
      return await courses.create(course('CKA'));
    });
    await show(tester, location: RoutePaths.course(id));

    await choose(tester, 'Add step', "A book's chapters");
    await tester.tap(find.text('Kubernetes in Action'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(CheckboxListTile, 'Ch. 1'), findsOneWidget);
    await tester.tap(find.text('Add 2 chapters'));
    await tester.pumpAndSettle();

    // both in the course's one stage, the second needing the first
    expect(find.text('Stage 1'), findsOneWidget);
    expect(find.text('Stage 2'), findsNothing);
    expect(find.textContaining('After Ch. 1'), findsOneWidget);
    final step = await seed(tester, (courses, _, _, _) async {
      final [course] = await courses.read();
      return course.steps.last;
    });
    expect(step.content.subject, isA<StudysetSubject>());
  });

  testWidgets('a step of your own, added and removed', (tester) async {
    final id = await seed(
      tester,
      (courses, _, _, _) => courses.create(course('CKA')),
    );
    await show(tester, location: RoutePaths.course(id));
    // At the lower right, asking on a sheet of tiles, as the Library's
    // Create (the developer's feedback of 18 Dec 2026).
    expect(
      find.ancestor(
        of: find.byTooltip('Add step'),
        matching: find.byType(FloatingActionButton),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Add step'));
    await tester.pumpAndSettle();
    expect(find.byType(SheetTile), findsNWidgets(3));
    await tester.tap(find.widgetWithText(SheetTile, 'A step of your own'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Exam');
    await tester.pump();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Exam'), findsOneWidget);

    await choose(tester, 'Step options', 'Remove from course');
    expect(find.text('Exam'), findsNothing);
    expect(find.textContaining('No steps yet'), findsOneWidget);
  });

  testWidgets('a course deleted leaves for the library', (tester) async {
    final id = await seed(
      tester,
      (courses, _, _, _) => courses.create(course('CKA')),
    );
    await show(tester, location: RoutePaths.course(id));

    await choose(tester, 'Course options', 'Delete');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('CKA'), findsNothing);
    expect(
      await seed(tester, (courses, _, _, _) => courses.read()),
      isEmpty,
    );
  });

  testWidgets('a course in German', (tester) async {
    final id = await seed(tester, (courses, _, _, _) async {
      final cka = await courses.create(course('CKA'));
      final read = await courses.addStep(
        cka,
        OwnSubject(title: 'Lesen', description: RichContent.empty()),
      );
      await courses.addStep(
        cka,
        OwnSubject(title: 'Üben', description: RichContent.empty()),
        needs: {read},
      );
      await courses.addStage(cka);
      await courses.addStep(
        cka,
        OwnSubject(title: 'Prüfung', description: RichContent.empty()),
      );
      return cka;
    });
    await show(tester, location: RoutePaths.course(id), language: 'de');

    expect(find.text('0 von 3 Schritten erledigt'), findsOneWidget);
    expect(find.text('Etappe 2'), findsOneWidget);
    expect(find.text('Nach Lesen'), findsOneWidget);
  });

  /// A book with a card for each of [chapters], tagged with it, and a
  /// course with a step for each chapter; the cards of [rated] rated once.
  Future<String> book(
    WidgetTester tester, {
    List<String> chapters = const ['Ch. 1', 'Ch. 2'],
    Set<String> rated = const {},
  }) => seed(tester, (courses, studysets, cards, tags) async {
    final book = await studyset(studysets, 'Kubernetes in Action');
    final reviews = ReviewRepository(reviewGateway);
    final cka = await courses.create(course('CKA'));
    for (final chapter in chapters) {
      final card = await cards.create(
        book,
        CardContent(
          front: RichContent.plain('$chapter card'),
          back: RichContent.plain('back'),
        ),
      );
      final tag = await tags.create(chapter);
      await tags.setTagsOf(card, {tag});
      if (rated.contains(chapter)) {
        await reviews.record(
          cardId: card,
          rating: Rating.good,
          reviewedAt: DateTime.utc(2026, 12, 8),
          duration: const Duration(seconds: 3),
        );
      }
    }
    await courses.addChapters(cka, book, [
      for (final tag in (await tags.read()).all) tag.ref,
    ]);
    await reviews.dispose();
    return cka;
  });

  testWidgets('a chapter learnt suggests marking it done; done, it says '
      'when', (
    tester,
  ) async {
    final id = await book(tester, rated: {'Ch. 1'});
    await show(tester, location: RoutePaths.course(id));

    expect(find.textContaining('1 of 1 cards learnt'), findsOneWidget);
    expect(find.textContaining('0 of 1 cards learnt'), findsOneWidget);
    expect(find.text('Mark as done'), findsOneWidget);

    await tester.tap(find.text('Mark as done'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 steps done'), findsOneWidget);
    expect(find.text('Ch. 1'), findsOneWidget);
    expect(find.textContaining('Done on'), findsOneWidget);

    // Ch. 1's, in the first stage
    await tester.tap(find.byTooltip('Step options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not done yet'));
    await tester.pumpAndSettle();
    expect(find.text('0 of 2 steps done'), findsOneWidget);
  });

  testWidgets("Study opens the book's session on the chapter alone", (
    tester,
  ) async {
    final id = await book(tester);
    await show(tester, location: RoutePaths.course(id));

    await tester.tap(find.text('Study').last);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Ch. 2 card', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Ch. 1 card', findRichText: true), findsNothing);
  });

  testWidgets('a step of your own is marked done by hand', (tester) async {
    final id = await seed(tester, (courses, _, _, _) async {
      final cka = await courses.create(course('CKA'));
      await courses.addStep(
        cka,
        OwnSubject(title: 'Exam', description: RichContent.empty()),
      );
      return cka;
    });
    await show(tester, location: RoutePaths.course(id));

    expect(find.text('Mark as done'), findsNothing);
    await choose(tester, 'Step options', 'Mark as done');
    expect(find.text('1 of 1 steps done'), findsOneWidget);
  });

  // ADR 0079, A5: a course shared with the person.
  testWidgets("a Viewer's course adds, edits, deletes and moves nothing, but "
      "they mark a step done, theirs alone; a step whose studyset isn't "
      'shared with them says so', (tester) async {
    final id = await seed(tester, (courses, _, _, _) async {
      final cka = await courses.create(course('CKA'));
      await courses.addStep(cka, const StudysetSubject(studysetId: 'theirs'));
      await courses.addStep(
        cka,
        OwnSubject(title: 'Exam', description: RichContent.empty()),
      );
      return cka;
    });
    courseGateway.receiveSharing(id, viewOnly: true, owned: false);
    await show(tester, location: RoutePaths.course(id));

    expect(find.text("Its studyset isn't shared with you"), findsOneWidget);
    expect(find.text('Its studyset is no longer there'), findsNothing);
    expect(find.byTooltip('Add step'), findsNothing);
    expect(find.text('New stage'), findsNothing);

    await tester.tap(find.byTooltip('Course options'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Archive'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Step options').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit step'), findsNothing);
    expect(find.text('Remove from course'), findsNothing);
    await tester.tap(find.text('Mark as done').last);
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 steps done'), findsOneWidget);
  });

  // The developer's, 18 Dec 2026: a course as a board, after n8n's canvas.
  group('a board', () {
    /// Basics: Kana, then Vocabulary and Grammar side by side; then the
    /// stage JLPT: the exam.
    Future<String> japanese(WidgetTester tester) => seed(tester, (
      courses,
      _,
      _,
      _,
    ) async {
      final id = await courses.create(course('Japanese'));
      final [(:stage, steps: _)] = (await courses.read()).single.stages;
      await courses.renameStage(id, stage.id, 'Basics');
      Future<String> own(String title, [Set<String> needs = const {}]) =>
          courses.addStep(
            id,
            OwnSubject(title: title, description: RichContent.empty()),
            needs: needs,
          );
      final kana = await own('Kana');
      await own('Vocabulary', {kana});
      await own('Grammar', {kana});
      await courses.addStage(id, name: 'JLPT');
      await own('Exam');
      return id;
    });

    Rect rectOf(WidgetTester tester, String name) => tester.getRect(
      find
          .ancestor(of: find.text(name), matching: find.byType(LiftableItem))
          .first,
    );

    testWidgets('wider than a phone, its stages are columns read left to '
        'right on a canvas, steps side by side one below the other', (
      tester,
    ) async {
      final id = await japanese(tester);
      await show(tester, location: RoutePaths.course(id));

      final kana = rectOf(tester, 'Kana');
      final vocabulary = rectOf(tester, 'Vocabulary');
      final grammar = rectOf(tester, 'Grammar');
      final exam = rectOf(tester, 'Exam');
      expect(vocabulary.left, greaterThan(kana.right));
      expect(grammar.left, vocabulary.left);
      expect(grammar.top, greaterThan(vocabulary.bottom));
      expect(exam.left, greaterThan(vocabulary.right));
      for (final stage in ['Basics', 'JLPT', 'New stage']) {
        expect(find.text(stage), findsOneWidget);
      }
      expect(find.byType(BoardCanvas), findsOneWidget);
      expect(find.byTooltip('Fit the course into view'), findsOneWidget);
    });

    testWidgets('on a phone, it flows down, steps side by side in a row', (
      tester,
    ) async {
      final id = await japanese(tester);
      await show(tester, location: RoutePaths.course(id), width: 400);

      final kana = rectOf(tester, 'Kana');
      final vocabulary = rectOf(tester, 'Vocabulary');
      final grammar = rectOf(tester, 'Grammar');
      expect(vocabulary.top, greaterThan(kana.bottom));
      expect(grammar.top, vocabulary.top);
      expect(grammar.left, greaterThan(vocabulary.right));
      expect(find.byType(BoardCanvas), findsNothing);
      await tester.scrollUntilVisible(find.text('Exam'), 200);
      expect(rectOf(tester, 'Exam').top, greaterThan(grammar.bottom));
    });

    testWidgets('the wheel moves the canvas, with Ctrl it zooms, a drag '
        'moves it, and the button fits it into view again', (tester) async {
      final id = await japanese(tester);
      await show(tester, location: RoutePaths.course(id));
      final canvas = tester.state<BoardCanvasState>(find.byType(BoardCanvas));
      final fitted = (canvas.offset, canvas.scale);
      final over = tester.getCenter(find.byType(BoardCanvas));

      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(over));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 50)));
      await tester.pump();
      expect(canvas.offset.dy, fitted.$1.dy - 50);
      expect(canvas.scale, fitted.$2);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -100)));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(canvas.scale, greaterThan(fitted.$2));

      await tester.tap(find.byTooltip('Fit the course into view'));
      await tester.pump();
      expect((canvas.offset, canvas.scale), fitted);

      // from the canvas's empty top end
      final empty =
          tester.getTopRight(find.byType(BoardCanvas)) + const Offset(-40, 40);
      await tester.dragFrom(empty, const Offset(-100, 30));
      await tester.pump();
      expect(canvas.offset.dx, lessThan(fitted.$1.dx));
    });

    group('is changed in place', () {
      /// The course [id] as stored: each step's needs by name, in order.
      Future<Map<String, Set<String>>> stored(
        WidgetTester tester,
        String id,
      ) => seed(tester, (courses, _, _, _) async {
        final course = (await courses.read()).firstWhere((c) => c.id == id);
        String nameOf(String stepId) =>
            switch (course.step(stepId)!.content.subject) {
              OwnSubject(:final title) => title,
              final other => '$other',
            };
        return {
          for (final step in course.steps)
            nameOf(step.id): {
              for (final need in step.content.needs) nameOf(need),
            },
        };
      });

      /// Where [name]'s port is, at its end.
      Offset portOf(WidgetTester tester, String name) {
        final step = rectOf(tester, name);
        return Offset(step.right, step.center.dy);
      }

      testWidgets("a step's + adds a step after it", (tester) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));

        await tester.tapAt(portOf(tester, 'Kana'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(SheetTile, 'A step of your own'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Title'),
          'Reading',
        );
        await tester.pump();
        await tester.tap(find.text('Add'));
        await tester.pumpAndSettle();

        expect((await stored(tester, id))['Reading'], {'Kana'});
        expect(
          rectOf(tester, 'Reading').left,
          rectOf(tester, 'Vocabulary').left,
        );
      });

      testWidgets("a step's port dragged onto another links them, and a "
          'link that would make a loop is refused', (tester) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));

        final from = portOf(tester, 'Vocabulary');
        await tester.dragFrom(
          from,
          rectOf(tester, 'Grammar').center - from,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect((await stored(tester, id))['Grammar'], {'Kana', 'Vocabulary'});
        expect(
          rectOf(tester, 'Grammar').left,
          greaterThan(rectOf(tester, 'Vocabulary').right),
        );

        // Grammar a column further, the exam a frame further
        await tester.tap(find.byTooltip('Fit the course into view'));
        await tester.pumpAndSettle();
        final grammar = portOf(tester, 'Grammar');
        await tester.dragFrom(
          grammar,
          rectOf(tester, 'Kana').center - grammar,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('That would make a loop'), findsOneWidget);
        expect((await stored(tester, id))['Kana'], isEmpty);

        // a step of a later stage comes after an earlier one anyway
        ScaffoldMessenger.of(
          tester.element(find.byType(BoardCanvas)),
        ).removeCurrentSnackBar();
        await tester.pumpAndSettle();
        final kana = portOf(tester, 'Kana');
        await tester.dragFrom(
          kana,
          rectOf(tester, 'Exam').center - kana,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Only steps of one stage'), findsOneWidget);
        expect((await stored(tester, id))['Exam'], isEmpty);
      });

      testWidgets('a link tapped offers to be removed', (tester) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));

        // n8n's curve passes through the middle of its ends
        final vocabulary = rectOf(tester, 'Vocabulary');
        final middle =
            (portOf(tester, 'Kana') +
                Offset(vocabulary.left, vocabulary.center.dy)) /
            2;
        expect(find.byTooltip('Remove link'), findsNothing);
        await tester.tapAt(middle);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Remove link'));
        await tester.pumpAndSettle();

        expect((await stored(tester, id))['Vocabulary'], isEmpty);
        expect(find.byTooltip('Remove link'), findsNothing);
      });

      testWidgets('a step dragged with a mouse moves within its stage, or '
          'onto another runs beside it', (tester) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));

        // Grammar above Vocabulary
        final grammar = rectOf(tester, 'Grammar');
        final above = rectOf(tester, 'Vocabulary').topCenter;
        final grip = grammar.center + const Offset(0, 20);
        await tester.dragFrom(
          grip,
          above - const Offset(0, 4) - grip,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect((await stored(tester, id)).keys, [
          'Kana',
          'Grammar',
          'Vocabulary',
          'Exam',
        ]);
        expect(
          rectOf(tester, 'Grammar').bottom,
          lessThan(rectOf(tester, 'Vocabulary').top),
        );

        // the exam beside Vocabulary: into Basics, after Kana alone
        final exam = rectOf(tester, 'Exam').center + const Offset(0, 20);
        await tester.dragFrom(
          exam,
          rectOf(tester, 'Vocabulary').center - exam,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        final course = await stored(tester, id);
        expect(course['Exam'], {'Kana'});
        expect(course.keys, ['Kana', 'Grammar', 'Vocabulary', 'Exam']);
        expect(
          rectOf(tester, 'Exam').left,
          rectOf(tester, 'Vocabulary').left,
        );
      });

      testWidgets('a step dragged by touch moves the canvas, not the step', (
        tester,
      ) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));
        final before = await stored(tester, id);
        final canvas = tester.state<BoardCanvasState>(
          find.byType(BoardCanvas),
        );
        final offset = canvas.offset;

        await tester.dragFrom(
          rectOf(tester, 'Grammar').center + const Offset(0, 20),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
        expect(await stored(tester, id), before);
        expect(canvas.offset, isNot(offset));
      });

      /// The stage each step stands in, by its name, as stored.
      Future<Map<String, String>> stagesOf(WidgetTester tester, String id) =>
          seed(tester, (courses, _, _, _) async {
            final course = (await courses.read()).firstWhere(
              (c) => c.id == id,
            );
            return {
              for (final (index, (:stage, :steps)) in course.stages.indexed)
                for (final step in steps)
                  switch (step.content.subject) {
                    OwnSubject(:final title) => title,
                    final other => '$other',
                  }: stage.name ?? 'Stage ${index + 1}',
            };
          });

      testWidgets('a stage is added under the name given, and a step moved '
          'into it from its menu', (tester) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));

        await tester.tap(find.text('New stage'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Practice');
        await tester.tap(find.widgetWithText(FilledButton, 'Add'));
        await tester.pumpAndSettle();
        expect(find.text('Practice'), findsOneWidget);

        await tester.tap(find.byTooltip('Step options').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move to stage…').last);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(SheetTile, 'Practice'));
        await tester.pumpAndSettle();
        expect((await stagesOf(tester, id))['Exam'], 'Practice');
      });

      testWidgets('a stage deleted hands its steps to the stage before, '
          'and Undo puts them back', (tester) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));

        await tester.tap(find.byTooltip('Stage options').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete stage').last);
        await tester.pumpAndSettle();
        expect(find.text('JLPT'), findsNothing);
        expect((await stagesOf(tester, id))['Exam'], 'Basics');

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(find.text('JLPT'), findsOneWidget);
        expect((await stagesOf(tester, id))['Exam'], 'JLPT');
      });

      testWidgets('a step dragged into another frame goes into its stage, '
          'and onto New stage into a new one', (tester) async {
        final id = await japanese(tester);
        await show(tester, location: RoutePaths.course(id));

        // Grammar into JLPT's frame, below the exam
        final grip = rectOf(tester, 'Grammar').center + const Offset(0, 20);
        final below = rectOf(tester, 'Exam').bottomCenter + const Offset(0, 12);
        await tester.dragFrom(
          grip,
          below - grip,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        var stages = await stagesOf(tester, id);
        expect(stages['Grammar'], 'JLPT');
        expect((await stored(tester, id))['Grammar'], isEmpty);

        final exam = rectOf(tester, 'Exam').center + const Offset(0, 20);
        await tester.dragFrom(
          exam,
          tester.getCenter(find.text('New stage')) - exam,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Mock exams');
        await tester.tap(find.widgetWithText(FilledButton, 'Add'));
        await tester.pumpAndSettle();
        stages = await stagesOf(tester, id);
        expect(stages['Exam'], 'Mock exams');
      });
    });
  });

  // The developer's feedback of 18 Dec 2026 (F9 to F11).
  group('as every item of a studyset', () {
    Future<String> own(WidgetTester tester) => seed(tester, (
      courses,
      _,
      _,
      _,
    ) async {
      final cka = await courses.create(course('CKA'));
      await courses.addStep(
        cka,
        OwnSubject(title: 'Exam', description: RichContent.empty()),
      );
      return cka;
    });

    Color? colourOf(WidgetTester tester, String text) =>
        tester.widget<Text>(find.text(text).last).style?.color;

    testWidgets("a step's Remove from course and the course's Delete are "
        'red, each menu with More info last', (tester) async {
      final id = await own(tester);
      await show(tester, location: RoutePaths.course(id));
      final error = Theme.of(
        tester.element(find.text('CKA').first),
      ).colorScheme.error;

      await tester.tap(find.byTooltip('Step options'));
      await tester.pumpAndSettle();
      expect(colourOf(tester, 'Remove from course'), error);
      expect(
        tester.getTopLeft(find.text('More info').last).dy,
        greaterThan(tester.getTopLeft(find.text('Remove from course')).dy),
      );
      await tester.tap(find.text('More info').last);
      await tester.pumpAndSettle();
      expect(find.text('Item ID'), findsOneWidget);
      expect(find.text('Course ID'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Course options'));
      await tester.pumpAndSettle();
      expect(colourOf(tester, 'Delete'), error);
      await tester.tap(find.text('More info').last);
      await tester.pumpAndSettle();
      expect(find.text('Steps'), findsOneWidget);
      expect(find.text('0 of 1 steps done'), findsWidgets);
      expect(find.text('Course ID'), findsOneWidget);
    });

    testWidgets('marking a step done offers to undo it', (tester) async {
      final id = await own(tester);
      await show(tester, location: RoutePaths.course(id));

      await choose(tester, 'Step options', 'Mark as done');
      expect(find.text('1 of 1 steps done'), findsOneWidget);
      expect(find.text('"Exam" is done'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('0 of 1 steps done'), findsOneWidget);
    });

    testWidgets('a long press lifts a step with its options', (tester) async {
      final id = await own(tester);
      await show(tester, location: RoutePaths.course(id));

      await tester.longPress(find.text('Exam'));
      await tester.pumpAndSettle();
      expect(find.byKey(LiftedMenu.menuKey), findsOneWidget);
      await tester.tap(find.text('Mark as done'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1 steps done'), findsOneWidget);
    });
  });
}
