import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show SharedSpaceGateway, SpaceRole;
import 'package:halkyone_app/testing.dart'
    show FakeSharedKeysServer, FakeSharedSpaceServer;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_space_setup.dart';
import '../../../support/memory_device_settings_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// A course's card in the Library, as a studyset's (ADR 0079, A5): its
/// colour on top, its secondary title above its title, whose it is, how far
/// it is as the bar above its foot, Share and options; and where it stands,
/// among the studysets (A6).
void main() {
  late FakeCourseGateway gateway;
  late FakeStudysetGateway studysets;

  setUp(() {
    gateway = FakeCourseGateway();
    // the Library shows its shelves once it holds a studyset
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        's1',
        encodeStudysetPayload(
          StudysetContent(title: 'Go', description: RichContent.empty()),
        ),
      );
  });

  Future<String> seed(
    WidgetTester tester,
    Future<String> Function(CourseRepository courses) write,
  ) async => (await tester.runAsync(() async {
    final courses = CourseRepository(gateway);
    try {
      return await write(courses);
    } finally {
      await courses.dispose();
    }
  }))!;

  CourseContent titled(String title) =>
      CourseContent(title: title, description: RichContent.empty());

  Future<void> show(
    WidgetTester tester, {
    SharedSpaceGateway? spaces,
    SpaceSetup? setup,
    MemoryDeviceSettingsStore? settings,
    DeviceSettings device = const DeviceSettings(),
    Size size = const Size(1200, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        courseGateway: gateway,
        studysetGateway: studysets,
        sharedSpaces: spaces,
        spaceSetup: setup,
        deviceSettingsStore: settings,
        deviceSettings: device,
      ),
      location: RoutePaths.library,
    );
    await tester.pumpAndSettle();
  }

  Finder inCard(Finder finder) =>
      find.descendant(of: find.byType(CourseCard), matching: finder);

  testWidgets('shows its colour, its secondary title above its title, By you '
      'and how far it is in the bar at its foot; no route icon', (
    tester,
  ) async {
    await seed(tester, (courses) async {
      final id = await courses.create(
        CourseContent(
          title: 'Cloud',
          description: RichContent.empty(),
          colorName: 'reef',
          secondaryTitle: 'CKA AND CKS',
        ),
      );
      final step = await courses.addStep(
        id,
        OwnSubject(title: 'Linux', description: RichContent.empty()),
      );
      await courses.addStep(
        id,
        OwnSubject(title: 'Bash', description: RichContent.empty()),
      );
      await courses.markDone(step, DateTime(2026, 12, 8));
      return id;
    });
    await show(tester);

    expect(
      inCard(find.text('CKA AND CKS', findRichText: true)),
      findsOneWidget,
    );
    expect(inCard(find.text('Cloud', findRichText: true)), findsOneWidget);
    expect(inCard(find.text('By you', findRichText: true)), findsOneWidget);
    expect(inCard(find.text('1 of 2 steps done')), findsOneWidget);
    expect(inCard(find.byIcon(LucideIcons.route)), findsNothing);
    final bar = tester.widget<LinearProgressIndicator>(
      inCard(find.byType(LinearProgressIndicator)),
    );
    expect(bar.value, 0.5);
    expect(bar.color, PaletteColor.reef.background);
    expect(inCard(find.byType(Divider)), findsNothing);
  });

  // The Library had said it held nothing yet, its courses unseen (the
  // developer's, 18 Dec 2026).
  testWidgets('with courses and no studysets, the Library shows the courses '
      'on its shelves', (tester) async {
    studysets = FakeStudysetGateway();
    await seed(tester, (courses) => courses.create(titled('Cloud')));
    await show(tester);

    expect(inCard(find.text('Cloud', findRichText: true)), findsOneWidget);
    expect(find.text('No studysets yet'), findsNothing);
    expect(find.text('Studysets you create show here.'), findsNothing);
  });

  testWidgets('its options are Edit, Archive, Delete and More info, in this '
      "order, no Share and no favourite (the developer's, 19 Dec 2026)", (
    tester,
  ) async {
    await seed(tester, (courses) => courses.create(titled('Cloud')));
    await show(tester);
    expect(inCard(find.byIcon(Icons.favorite_border)), findsNothing);
    await tester.tap(inCard(find.byTooltip('Course options')));
    await tester.pumpAndSettle();

    final tops = [
      for (final option in ['Edit', 'Archive', 'Delete', 'More info'])
        tester.getTopLeft(find.text(option)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('Share'), findsNothing);
    expect(find.text('Add to favorites'), findsNothing);

    await tester.tap(find.text('More info'));
    await tester.pumpAndSettle();
    expect(find.text('Course ID'), findsOneWidget);
  });

  testWidgets('a course archived leaves the shelves for the archive, with '
      'Undo; from there it is unarchived', (tester) async {
    await seed(tester, (courses) => courses.create(titled('Cloud')));
    await show(tester);

    Future<void> choose(String option) async {
      await tester.tap(inCard(find.byTooltip('Course options')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
    }

    await choose('Archive');
    expect(find.text('Course archived'), findsOneWidget);
    expect(find.byType(CourseCard), findsNothing, reason: 'folded');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byType(CourseCard), findsOneWidget);

    await choose('Archive');
    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.byType(CourseCard), findsOneWidget);
    await choose('Unarchive');
    expect(find.text('Archived'), findsNothing);
    expect(find.byType(CourseCard), findsOneWidget);
    final [course] = (await tester.runAsync(
      () => CourseRepository(gateway).read(),
    ))!;
    expect(course.isArchived, isFalse);
  });

  group("All, Studysets or Courses (the developer's, 19 Dec 2026)", () {
    final menu = find.byTooltip('Show studysets, courses or both');
    Future<void> choose(WidgetTester tester, String label) async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, label));
      await tester.pumpAndSettle();
    }

    testWidgets('the dropdown shows either alone or both among each '
        'other; the device keeps it', (tester) async {
      await seed(tester, (courses) => courses.create(titled('Cloud')));
      final settings = MemoryDeviceSettingsStore();
      await show(tester, settings: settings);
      expect(find.byType(CourseCard), findsOneWidget);
      expect(find.byType(StudysetCard), findsOneWidget);
      expect(find.text('Courses'), findsNothing, reason: 'no shelf of them');

      await choose(tester, 'Courses');
      expect(find.byType(CourseCard), findsOneWidget);
      expect(find.byType(StudysetCard), findsNothing);
      expect(settings.writes.last.libraryKind, 'courses');

      await choose(tester, 'Studysets');
      expect(find.byType(CourseCard), findsNothing);
      expect(find.byType(StudysetCard), findsOneWidget);
      expect(settings.writes.last.libraryKind, 'studysets');

      await choose(tester, 'All types');
      expect(find.byType(CourseCard), findsOneWidget);
      expect(find.byType(StudysetCard), findsOneWidget);
    });

    testWidgets('opens on the one kept, saying where courses will be while '
        'there are none', (tester) async {
      await show(tester, device: const DeviceSettings(libraryKind: 'courses'));
      expect(find.byType(StudysetCard), findsNothing);
      expect(find.text('Courses you create show here.'), findsOneWidget);
    });

    testWidgets('it stands first in the row of the menus, on a phone too, '
        'where the row swipes', (tester) async {
      for (final size in const [Size(360, 800), Size(1200, 800)]) {
        await show(tester, size: size);
        final kinds = tester.getRect(find.text('All types'));
        final subjects = tester.getRect(find.text('All subjects'));
        final sets = tester.getRect(find.text('All sets'));
        expect(kinds.center.dy, moreOrLessEquals(subjects.center.dy));
        expect(kinds.right, lessThan(subjects.left));
        expect(subjects.right, lessThan(sets.left));
        expect(tester.takeException(), isNull);
      }
    });
  });

  testWidgets('a search finds courses among the studysets, by their '
      'secondary titles too', (tester) async {
    await seed(
      tester,
      (courses) => courses.create(
        CourseContent(
          title: 'Cloud',
          description: RichContent.empty(),
          secondaryTitle: 'GOPHERS',
        ),
      ),
    );
    await show(tester);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'go');
    await tester.pumpAndSettle();
    expect(find.byType(CourseCard), findsOneWidget);
    expect(find.byType(StudysetCard), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(StudysetCard)).dx,
      lessThan(tester.getTopLeft(find.byType(CourseCard)).dx),
      reason: 'a title starting with it first',
    );

    await tester.enterText(find.byType(TextField), 'cloud');
    await tester.pumpAndSettle();
    expect(find.byType(CourseCard), findsOneWidget);
    expect(find.byType(StudysetCard), findsNothing);
  });

  testWidgets("one shared with the person as a Viewer is someone else's, and "
      'its options neither edit nor delete it', (tester) async {
    final id = await seed(
      tester,
      (courses) => courses.create(
        CourseContent(title: 'Cloud', description: RichContent.empty()),
      ),
    );
    gateway.receiveSharing(id, viewOnly: true, owned: false);
    await show(tester);

    expect(
      inCard(find.text('Shared with you', findRichText: true)),
      findsOneWidget,
    );
    await tester.tap(inCard(find.byTooltip('Course options')));
    await tester.pumpAndSettle();
    expect(find.text('Archive'), findsOneWidget, reason: 'theirs alone');
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);
  });

  testWidgets('Edit gives it a secondary title, in capitals, and a colour, '
      'which its card shows', (tester) async {
    await seed(
      tester,
      (courses) => courses.create(
        CourseContent(title: 'Cloud', description: RichContent.empty()),
      ),
    );
    await show(tester);

    await tester.tap(inCard(find.byTooltip('Course options')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Secondary title'),
      'cka',
    );
    expect(find.text('Color'), findsOneWidget);
    await tester.ensureVisible(find.byType(PaletteColorPicker));
    await tester.tap(find.byType(PaletteColorPicker));
    await tester.pumpAndSettle();
    // its swatches named by their colours
    await tester.tap(find.bySemanticsLabel('Reef').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    expect(inCard(find.text('CKA', findRichText: true)), findsOneWidget);
    final [course] = (await tester.runAsync(
      () => CourseRepository(gateway).read(),
    ))!;
    expect(course.content.secondaryTitle, 'CKA');
    expect(course.content.colorName, 'reef');
  });

  group('Share (ADR 0079, A5; ADR 0084, D15)', () {
    late FakeSharedSpaceServer server;
    late FakeSpaceSetup setup;

    setUp(() {
      setup = FakeSpaceSetup();
      server = FakeSharedSpaceServer(FakeSharedKeysServer());
      for (final person in ['person', 'bob', 'eve']) {
        server.addPerson(person, handle: person);
      }
    });

    Future<String> course(WidgetTester tester) => seed(tester, (courses) async {
      final id = await courses.create(
        CourseContent(title: 'Cloud', description: RichContent.empty()),
      );
      await courses.addStep(id, const StudysetSubject(studysetId: 's1'));
      return id;
    });

    Future<void> share(WidgetTester tester) async {
      await show(tester, spaces: server.as('person'), setup: setup);
      await tester.tap(inCard(find.byTooltip('Share')));
      await tester.pumpAndSettle();
    }

    testWidgets("one of the person's own asks first, then moves into a space "
        'of its own and opens there', (tester) async {
      final id = await course(tester);
      await share(tester);

      expect(find.text('Share Cloud with people'), findsOneWidget);
      expect(server.spaces, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();

      final space = server.spaces.single;
      expect(setup.readied, [space]);
      expect((await server.as('person').mine()).single.kind, 'course');
      final [moved] = await gateway.courses();
      expect(moved.id, isNot(id));
      expect(moved.space, space);
      expect(find.byType(CourseScreen), findsOneWidget);
    });

    testWidgets("without the account's keys nothing is made", (tester) async {
      setup.canSeal = false;
      final id = await course(tester);
      await share(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining("doesn't hold your account's keys"),
        findsOneWidget,
      );
      expect(server.spaces, isEmpty);
      expect((await gateway.courses()).single.id, id);
    });

    testWidgets('a move that fails takes its space back, the course as it '
        'was', (tester) async {
      gateway.failMove = Exception('The disk is full');
      final id = await course(tester);
      await share(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();

      expect(
        find.text('Sharing failed. The course is as it was.'),
        findsOneWidget,
      );
      expect(server.spaces, isEmpty);
      expect((await gateway.courses()).single.id, id);
    });

    /// The course in a shared space, with [others] as members of it, and the
    /// person's studyset s1 in a space of theirs; that studyset's space.
    Future<String> sharedWith(
      WidgetTester tester,
      Map<String, SpaceRole> others,
    ) async {
      final id = await course(tester);
      final ada = server.as('person');
      final space = await ada.create('course');
      gateway
        ..spaces[id] = space
        ..receiveSharing(id);
      final go = await ada.create('studyset');
      studysets.shared['s1'] = (space: go, viewOnly: false);
      for (final MapEntry(key: who, value: role) in others.entries) {
        await ada.invite(space, who, role);
        await server.joinAll(who);
      }
      return go;
    }

    testWidgets('a shared one shows its members; once closed, it offers to '
        'invite them into the studysets of its steps that the person owns, '
        'each with their role', (tester) async {
      final go = await sharedWith(tester, {
        'bob': SpaceRole.editor,
        'eve': SpaceRole.viewer,
      });
      await share(tester);
      expect(find.textContaining('bob'), findsWidgets);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Let them into its studysets too?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Invite'));
      await tester.pumpAndSettle();

      expect(
        {
          for (final member in await server.as('person').members(go))
            if (member.invited) member.handle: member.role,
        },
        {'bob': SpaceRole.editor, 'eve': SpaceRole.viewer},
      );
      expect(find.text('Invitations sent'), findsOneWidget);
    });

    testWidgets('nothing is offered where no one else is in the course', (
      tester,
    ) async {
      await sharedWith(tester, const {});
      await share(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Let them into its studysets too?'), findsNothing);
    });
  });
}
