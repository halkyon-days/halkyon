import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kLongPressTimeout, kSecondaryButton;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart' show MemoryDocumentShelf;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_app.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note_fields.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_sealing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/widget/attachments.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/widget/task_comments.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filter_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/widget/filters_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/location_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/folded_projects.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/display_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/month_grid.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_board.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_calendar_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_table.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/widget/goal_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/widget/reporting_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/assignees.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/notifications.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/share_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/view_only_note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/completion_feedback.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/date_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_selection.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/title_tokens.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/browse_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/hour_grid.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/myrmex_shell.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/plan_panel.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/side_pane.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_icon.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/upcoming_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_calendar_feeds.dart';
import '../support/fake_space_setup.dart';
import '../support/fake_weather.dart';
import '../support/memory_attachment_gateway.dart';
import '../support/memory_content_key_gateway.dart';
import '../support/memory_location_gateway.dart';
import '../support/memory_reminder_gateway.dart';
import '../support/memory_row_spaces.dart';
import '../support/memory_sealed_row_gateway.dart';

void main() {
  final builtIn = Instance.parse('todo.example.org')!;
  late MemoryInstanceStore store;

  /// The device's appearance and language, kept from start to start.
  late MemoryLookStore looks;
  late FakeAuthGateway gateway;
  late List<SignedIn> opened;
  late MemorySignInAddresses addresses;
  late MyrmexKeys keys;
  late SyncService sync;

  /// The instance's shared spaces and their keys (ADR 0052): the person
  /// signed in and Bob are known there.
  late FakeSharedKeysServer keyServer;
  late FakeSharedSpaceServer spaceServer;

  /// The spaces the device holds the person to be a member of, as its sync
  /// would bring them, those spaces' keys and the space of each row.
  late Set<String> memberOf;
  late SharedKeys sharedKeys;
  late SharedSpaceKeys spaceKeys;

  /// What signs the person's comments and checks others' (ADR 0052, D8).
  late SpaceSignatures signatures;
  late MemoryRowSpaces rowSpaces;
  late SpaceFaces spaceFaces;
  late FakeSpaceSetup spaceSetup;
  late MemorySealedRowGateway projectRows;
  late MemorySealedRowGateway sectionRows;
  late MemorySealedRowGateway taskRows;
  late MemorySealedRowGateway labelRows;
  late MemorySealedRowGateway filterRows;
  late MemorySealedRowGateway commentRows;
  late MemoryAttachmentGateway attachmentRows;
  late FakeFileServerGateway fileServer;
  late FakeFilePicker picker;

  /// Where the files the app saves are kept.
  late MemoryFileSaver saver;
  late FakeFileOpener opener;
  late MemorySealedRowGateway settingsRows;
  late MemoryReminderGateway reminders;
  late FakeCalendarFeeds calendarFeeds;
  late FakeWeather weather;
  late MemoryLocationGateway locationGateway;
  late FakeSpeechInput speech;

  /// The projects folded in Browse and the sidebar.
  late FoldedProjects folded;

  /// What the device did as tasks were done: `tick` or `chime`, in order.
  late List<String> felt;

  /// What a task done feels like: a phone's unless a test says.
  late CompletionFeedback completion;

  /// How many syncs ran.
  late int syncs;

  /// What the next sync throws; null goes through.
  Exception? syncFailure;

  tearDown(() async {
    await sync.dispose();
    await spaceKeys.dispose();
    keys.dispose();
  });

  setUp(() {
    // The account's keys on this device, sealing with halkyone_app's fake
    // cipher; each table's rows in memory.
    final account = FakeAccountCrypto().keysNumbered(1);
    final bob = FakeAccountCrypto().keysNumbered(2);
    final cipher = FakeContentCipher();
    const me = 'person-1';
    keyServer = FakeSharedKeysServer();
    spaceServer = FakeSharedSpaceServer(keyServer)
      ..addPerson(
        me,
        handle: 'me',
        keys: (
          encryption: account.encryptionPublicKey,
          signing: account.signingPublicKey,
        ),
      )
      ..addPerson(
        'bob',
        handle: 'bob',
        keys: (
          encryption: bob.encryptionPublicKey,
          signing: bob.signingPublicKey,
        ),
      );
    memberOf = {};
    final pins = KeyPins(MemoryKeyPinStore());
    sharedKeys = SharedKeys(keyServer.as(me), pins, cipher, me: me);
    signatures = SpaceSignatures(cipher, pins, me: me);
    spaceKeys = SharedSpaceKeys(sharedKeys, cipher, () async => memberOf);
    rowSpaces = MemoryRowSpaces();
    spaceFaces = SpaceFaces(MemorySpaceFaceStore());
    spaceSetup = FakeSpaceSetup(memberOf, spaceKeys);
    keys = MyrmexKeys(
      MemoryContentKeyGateway(),
      cipher,
      () async => account,
      spaces: spaceKeys,
    );
    syncs = 0;
    syncFailure = null;
    sync = SyncService(
      ({required onMerge}) async {
        syncs++;
        if (syncFailure case final failure?) {
          throw failure;
        }
      },
      debounce: const Duration(days: 1),
    );
    projectRows = MemorySealedRowGateway();
    sectionRows = MemorySealedRowGateway();
    taskRows = MemorySealedRowGateway();
    labelRows = MemorySealedRowGateway();
    filterRows = MemorySealedRowGateway();
    commentRows = MemorySealedRowGateway();
    attachmentRows = MemoryAttachmentGateway();
    fileServer = FakeFileServerGateway();
    picker = FakeFilePicker();
    saver = MemoryFileSaver();
    opener = FakeFileOpener();
    settingsRows = MemorySealedRowGateway();
    reminders = MemoryReminderGateway();
    calendarFeeds = FakeCalendarFeeds();
    weather = FakeWeather();
    locationGateway = MemoryLocationGateway();
    speech = FakeSpeechInput();
    folded = FoldedProjects();
    felt = [];
    completion = CompletionFeedback(
      tick: () async => felt.add('tick'),
      chime: () async => felt.add('chime'),
    );
    store = MemoryInstanceStore();
    looks = MemoryLookStore();
    gateway = FakeAuthGateway();
    addresses = MemorySignInAddresses();
    opened = [];
  });

  /// Starts Todo on a new install ([usedBefore] false), where nobody is
  /// signed in, or on one that chose its instance before, signed in unless
  /// [signedOut].
  Future<void> start(
    WidgetTester tester, {
    bool usedBefore = false,
    bool signedOut = false,
    bool passwords = true,
    bool inBrowser = false,
  }) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final choice = InstanceChoice(
      store,
      builtIn: builtIn,
      forget: (instance) async {},
      sharesStorage: (a, b) => false,
    );
    await choice.load(usedBefore: usedBefore);
    if (!usedBefore || signedOut) {
      gateway.revokeSession();
    }
    final look = await LookCubit.open(looks);
    addTearDown(look.close);
    await tester.pumpWidget(
      MyrmexApp(
        choice: choice,
        checker: FakeInstanceChecker({builtIn}),
        appBuild: 1,
        shelf: MemoryDocumentShelf(),
        look: look,
        countryNames: MemoryCountryNames(const {}),
        open: (instance) async => MyrmexDependencies(
          serverName: instance.name,
          auth: AuthRepository(gateway, addresses),
          passwords: PasswordRepository(
            FakePasswordGateway(gateway)..offered = passwords,
            FakeAccountCrypto(),
            MemoryAccountKeyStore(),
            gateway,
            addresses,
          ),
          agents: AgentRepository(FakeAgentGateway()),
          instanceOperators: InstanceOperatorRepository(
            FakeInstanceOperatorGateway(),
          ),
          assistants: AssistantRepository(
            FakeAssistantGateway(),
            llm: FakeLlmClient(),
          ),
          assistantOperators: AssistantOperatorRepository(
            FakeAssistantOperatorGateway(),
            FakeInstanceOperatorGateway(),
          ),
          fileSaver: saver,
          files: picker,
          opener: opener,
          profiles: PublicProfileRepository(
            FakePublicProfileGateway(),
            drawAvatar: (picture) async => picture,
          ),
          speech: speech,
          weather: weather,
          appVersion: (version: '0.1.0', build: 1),
          sourceCodeUrl: () async =>
              'https://code.halkyon.app/halkyon-days/halkyon',
          openPerson: (person) async {
            opened.add(person);
            final own = OwnSettingRepository.sealed(
              MemorySealedRowGateway(),
              keys,
            );
            final projects = ProjectRepository.sealed(
              projectRows,
              keys,
              own: own,
              spaces: rowSpaces,
            );
            final settings = SettingsRepository.sealed(settingsRows, keys);
            // As the app does when it opens the person's data.
            await projects.ensureInbox();
            // As the app ties them: a task's comments and files go with it,
            // a comment's files with it.
            final attachments = AttachmentRepository(
              attachmentRows,
              KeyedAttachmentSealing(keys),
              fileServer,
              MemoryFileCache(),
              spaces: rowSpaces,
            );
            final comments = CommentRepository.sealed(
              commentRows,
              keys,
              onDeleted: attachments.deleteOnComments,
              spaces: rowSpaces,
              signatures: signatures,
            );
            return MyrmexPerson(
              person,
              sync: sync,
              projects: projects,
              sections: SectionRepository.sealed(
                sectionRows,
                keys,
                spaces: rowSpaces,
              ),
              tasks: TaskRepository.sealed(
                taskRows,
                keys,
                onDeleted: (ids) async {
                  await comments.deleteOn(ids);
                  await attachments.deleteOnTasks(ids);
                },
                moveAlong: (taskIds) async {
                  final commentIds = await comments.copyOnto(taskIds);
                  await attachments.copyOnto(taskIds, commentIds);
                },
                automaticReminder: () async =>
                    (await settings.read()).reminders.automatic,
                own: own,
                spaces: rowSpaces,
                memberIn: (space) => spaceFaces
                    .of(space)
                    .where((face) => face.you)
                    .firstOrNull
                    ?.member,
              ),
              labels: LabelRepository.sealed(labelRows, keys),
              filters: FilterRepository.sealed(filterRows, keys),
              comments: comments,
              own: own,
              attachments: attachments,
              settings: settings,
              sharedSpaces: spaceServer.as(person.authUserId),
              sharedKeys: sharedKeys,
              spaceFaces: spaceFaces,
              spaceOwners: SpaceOwners(MemorySpaceOwnerStore()),
              spaceSetup: spaceSetup,
              reminders: reminders,
              locationReminders: locationGateway,
              calendarFeeds: calendarFeeds,
              foldedProjects: folded,
              completionFeedback: completion,
              inBrowser: inBrowser,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The navigation bar's tabs, in order.
  List<String> tabs(WidgetTester tester) => [
    for (final destination
        in tester
            .widget<NavigationBar>(find.byType(NavigationBar))
            .destinations)
      (destination as NavigationDestination).label,
  ];

  /// Goes to the tab [label] through the navigation bar.
  Future<void> goTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Closes the task's sheet as a tap beside it does: it has no close
  /// button, its menu in the place of one.
  Future<void> closeTaskSheet(WidgetTester tester) async {
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
  }

  /// Opens Settings from Browse's cog (ADR 0033, D2).
  Future<void> openSettings(WidgetTester tester) async {
    await goTab(tester, 'Browse');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  /// Taps [text] in Settings, scrolled into view: the account is near the
  /// foot, below Todo's own groups.
  Future<void> tapInSettings(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  testWidgets("Settings choose the app's appearance and language, first of "
      "Todo's own: a choice applies at once and stays after a restart", (
    tester,
  ) async {
    /// Opens the menu showing [current] and picks [choice].
    Future<void> choose(String current, String choice) async {
      await tester.tap(find.text(current));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice).last);
      await tester.pumpAndSettle();
    }

    Brightness brightness() =>
        Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

    await start(tester, usedBefore: true);
    await openSettings(tester);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(brightness(), Brightness.light);

    await choose('Device theme', 'Dark');
    expect(brightness(), Brightness.dark);

    await choose('Device language', 'Deutsch');
    expect(find.widgetWithText(AppBar, 'Einstellungen'), findsOneWidget);
    expect(find.text('Darstellung'), findsOneWidget);
    expect(looks.look, const Look(appearance: Appearance.dark, language: 'de'));

    // The app closed and opened again, on the look the device kept.
    await tester.pumpWidget(const SizedBox());
    await start(tester, usedBefore: true);
    expect(brightness(), Brightness.dark);
    expect(
      Localizations.localeOf(tester.element(find.byType(Scaffold).last)),
      const Locale('de'),
    );
  });

  testWidgets("a new install chooses its instance first, in Myrmex's words and "
      'look', (tester) async {
    await start(tester);

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is BrandWordmark &&
            widget.product == 'Myrmex' &&
            widget.alone,
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Choose the instance to keep your tasks on. Someone runs each one; '
        'you can add others later.',
      ),
      findsOneWidget,
    );
    expect(find.text('todo.example.org'), findsOneWidget);
    expect(find.text('Another instance'), findsOneWidget);
    expect(opened, isEmpty, reason: 'nothing made anywhere yet');
  });

  testWidgets("the build's instance in one tap, then how to start on it, "
      'making no account by itself (ADR 0020, D25)', (tester) async {
    await start(tester);

    await tester.tap(find.text('todo.example.org'));
    await tester.pumpAndSettle();

    expect(find.text('Start on todo.example.org:'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(opened, isEmpty);
  });

  group("Todo's frame (ADR 0033, D1 to D4)", () {
    testWidgets('a phone has Inbox, Today, Upcoming and Browse, and opens on '
        'Today', (tester) async {
      await start(tester, usedBefore: true);

      expect(opened.single, FakeAuthGateway.person);
      expect(tabs(tester), ['Inbox', 'Today', 'Upcoming', 'Browse']);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      expect(find.widgetWithText(AppBar, 'Today'), findsOneWidget);
    });

    testWidgets("Today's tab shows today's day in its calendar, Browse the "
        "menu's lines (the developer's review, 3 Nov 2026)", (tester) async {
      await start(tester, usedBefore: true);
      final bar = find.byType(NavigationBar);

      expect(
        find.descendant(
          of: find.byType(TodayIcon),
          matching: find.text('${DateTime.now().day}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bar, matching: find.byType(TodayIcon)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bar, matching: find.byIcon(LucideIcons.menu)),
        findsOneWidget,
      );
      await goTab(tester, 'Upcoming');
      expect(
        find.byIcon(LucideIcons.squareMenu),
        findsOneWidget,
        reason: "Display's button",
      );
    });

    testWidgets('every list of tasks pulled down syncs now, an empty one too '
        "(the developer's review, 3 Nov 2026)", (tester) async {
      await start(tester, usedBefore: true);

      for (final tab in ['Today', 'Inbox', 'Upcoming']) {
        await goTab(tester, tab);
        final before = syncs;
        await tester.fling(
          find.byType(Scrollable).last,
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();
        expect(syncs, greaterThan(before), reason: tab);
      }
    });

    testWidgets('each tab says what it holds while it has nothing', (
      tester,
    ) async {
      await start(tester, usedBefore: true);

      expect(find.text('Nothing due today'), findsOneWidget);
      await goTab(tester, 'Inbox');
      expect(find.text('Nothing to do here'), findsOneWidget);
      await goTab(tester, 'Browse');
      expect(find.text('No projects of your own yet.'), findsOneWidget);
      await tester.tap(find.byKey(filtersEntryKey));
      await tester.pumpAndSettle();
      expect(find.text('No filters yet.'), findsOneWidget);
      expect(find.text('No labels yet.'), findsOneWidget);
    });

    testWidgets('the tab shown chosen again scrolls its first screen back to '
        "the top, a deeper screen back to the first (the developer's, 17 "
        'Nov 2026)', (tester) async {
      await start(tester, usedBefore: true);
      await tester.runAsync(() async {
        final projects = ProjectRepository.sealed(projectRows, keys);
        for (var i = 0; i < 30; i++) {
          await projects.save(
            ProjectContent(name: 'Project $i', position: i.toDouble()),
          );
        }
      });
      projectRows.bringRemoteChanges();
      await goTab(tester, 'Browse');
      double scrolled() => [
        for (final scrollable in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        ))
          if (scrollable.position.axis == Axis.vertical)
            scrollable.position.pixels,
      ].reduce(math.max);

      await tester.dragFrom(const Offset(200, 600), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(scrolled(), greaterThan(100));
      await goTab(tester, 'Browse');
      expect(scrolled(), 0);

      await tester.tap(find.text('Project 0'));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectScreen), findsOneWidget);
      await goTab(tester, 'Browse');
      expect(find.byType(ProjectScreen), findsNothing);
    });

    group('Reporting (D36)', () {
      Future<void> doneToday(WidgetTester tester, int count) async {
        await tester.runAsync(() async {
          final inbox = await ProjectRepository.sealed(
            projectRows,
            keys,
          ).ensureInbox();
          final repository = TaskRepository.sealed(taskRows, keys);
          for (var index = 0; index < count; index += 1) {
            await repository.add(
              TaskContent(
                title: 'Done $index',
                projectId: inbox,
                completedAt: DateTime.now(),
              ),
            );
          }
        });
        projectRows.bringRemoteChanges();
        taskRows.bringRemoteChanges();
        await tester.pumpAndSettle();
      }

      Future<void> openReporting(WidgetTester tester) async {
        await goTab(tester, 'Browse');
        await tester.ensureVisible(find.byKey(reportingEntryKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(reportingEntryKey));
        await tester.pumpAndSettle();
      }

      testWidgets('shows the goal, what was done today, and the history by '
          'project', (tester) async {
        await start(tester, usedBefore: true);
        await doneToday(tester, 2);
        await openReporting(tester);

        expect(find.text('2 of 5 tasks'), findsOneWidget);
        expect(find.text('Done in the last 7 days'), findsOneWidget);

        await tester.tap(find.text('History'));
        await tester.pumpAndSettle();
        expect(find.text('Done 0'), findsOneWidget);
        expect(find.text('Done 1'), findsOneWidget);
      });

      testWidgets("a goal of nothing can't be kept; one changed is, with the "
          'days off and vacation', (tester) async {
        await start(tester, usedBefore: true);
        await openReporting(tester);

        await tester.tap(find.text('Edit goals'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(dailyGoalKey), '0');
        await tester.pumpAndSettle();
        FilledButton save() => tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save'),
        );
        expect(save().onPressed, isNull);

        await tester.enterText(find.byKey(dailyGoalKey), '3');
        await tester.tap(find.byKey(vacationKey));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final kept = await tester.runAsync(
          () => SettingsRepository.sealed(settingsRows, keys).read(),
        );
        expect(kept!.goals.daily, 3);
        expect(kept.goals.onVacation, isTrue);
      });

      testWidgets('the goal reached shows one quiet card on Today, and once '
          'dismissed none again that day', (tester) async {
        await start(tester, usedBefore: true);
        await doneToday(tester, 4);
        expect(find.byType(GoalReachedCard), findsOneWidget);
        expect(find.byKey(GoalReachedCard.dismissKey), findsNothing);

        await doneToday(tester, 1);
        expect(find.byKey(GoalReachedCard.dismissKey), findsOneWidget);
        expect(find.textContaining('Daily goal reached'), findsOneWidget);

        await tester.tap(find.byKey(GoalReachedCard.dismissKey));
        await tester.pumpAndSettle();
        settingsRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        expect(find.byKey(GoalReachedCard.dismissKey), findsNothing);
      });
    });

    group('comments (D36)', () {
      Future<void> openTask(WidgetTester tester) async {
        await tester.runAsync(() async {
          final inbox = await ProjectRepository.sealed(
            projectRows,
            keys,
          ).ensureInbox();
          await TaskRepository.sealed(
            taskRows,
            keys,
          ).add(TaskContent(title: 'Vaccination', projectId: inbox));
        });
        projectRows.bringRemoteChanges();
        taskRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        await goTab(tester, 'Inbox');
        await tester.tap(find.text('Vaccination'));
        await tester.pumpAndSettle();
      }

      /// The editor's change, as typing it makes: what a test can't do is
      /// type into the editor, which reads the platform's text input.
      void typeNote(WidgetTester tester, Finder within, String text) => tester
          .widget<RichContentEditor>(
            find.descendant(
              of: within,
              matching: find.byType(RichContentEditor),
            ),
          )
          .onChanged(noteOf(text));

      testWidgets('a description is written in the whole window, kept as it '
          'is left, and a task row shows its first line', (tester) async {
        await start(tester, usedBefore: true);
        await openTask(tester);

        await tester.tap(find.text('Description'));
        await tester.pumpAndSettle();
        typeNote(
          tester,
          find.byType(Scaffold).last,
          'Bring the mat\nAnd water',
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        taskRows.bringRemoteChanges();
        await tester.pumpAndSettle();

        expect(find.text('Bring the mat', findRichText: true), findsWidgets);
        expect(find.text('And water', findRichText: true), findsOneWidget);
      });

      Future<void> openComments(WidgetTester tester) async {
        await tester.tap(find.byKey(AddCommentBar.barKey));
        await tester.pumpAndSettle();
      }

      Future<void> write(WidgetTester tester, String text) async {
        typeNote(tester, find.byKey(commentFieldKey), text);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(commentSendKey));
        await tester.pumpAndSettle();
        commentRows.bringRemoteChanges();
        await tester.pumpAndSettle();
      }

      testWidgets('the bar stays at the foot of the sheet and opens the '
          'comments, nothing blank being sent', (tester) async {
        await start(tester, usedBefore: true);
        await openTask(tester);

        expect(find.byKey(AddCommentBar.barKey), findsOneWidget);
        expect(find.byKey(commentFieldKey), findsNothing);
        await openComments(tester);
        typeNote(tester, find.byKey(commentFieldKey), '   ');
        await tester.pumpAndSettle();
        expect(
          tester.widget<IconButton>(find.byKey(commentSendKey)).onPressed,
          isNull,
        );

        await write(tester, 'Ask the vet');

        expect(find.text('Ask the vet', findRichText: true), findsWidgets);
        expect(
          tester.widget<IconButton>(find.byKey(commentSendKey)).onPressed,
          isNull,
        );
      });

      testWidgets("the task's sheet shows the latest comment and Show all, "
          'not every comment', (tester) async {
        await start(tester, usedBefore: true);
        await openTask(tester);
        await openComments(tester);
        await write(tester, 'First note');
        await write(tester, 'Second note');
        await tester.tap(find.byKey(commentsBackKey));
        await tester.pumpAndSettle();

        expect(find.text('Comments  2'), findsOneWidget);
        expect(find.text('Second note'), findsOneWidget);
        expect(find.text('First note'), findsNothing);
        expect(find.text('Show all'), findsOneWidget);
      });

      testWidgets('a comment edited says so; one deleted is gone, after '
          'asking', (tester) async {
        await start(tester, usedBefore: true);
        await openTask(tester);
        await openComments(tester);
        await write(tester, 'Ask the vet');

        await tester.tap(find.byTooltip('Comment menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit comment'));
        await tester.pumpAndSettle();
        typeNote(tester, find.byType(Scaffold).last, 'Ask the nurse');
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        commentRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        expect(find.text('Ask the nurse', findRichText: true), findsWidgets);
        expect(find.textContaining(', edited'), findsOneWidget);

        await tester.tap(find.byTooltip('Comment menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete comment'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete comment').last);
        await tester.pumpAndSettle();
        commentRows.bringRemoteChanges();
        await tester.pumpAndSettle();

        expect(find.text('Ask the nurse', findRichText: true), findsNothing);
      });

      testWidgets("a comment's menu offers the emoji, one picked showing on "
          'it; leaving picks none', (tester) async {
        await start(tester, usedBefore: true);
        await openTask(tester);
        await openComments(tester);
        await write(tester, 'Ask the vet');

        await tester.tap(find.byTooltip('Comment menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add a reaction'));
        await tester.pumpAndSettle();
        expect(find.text('Search emoji'), findsOneWidget);
        expect(find.text('RECENTLY USED'), findsOneWidget);

        await tester.tap(find.text('👍'));
        await tester.pumpAndSettle();
        commentRows.bringRemoteChanges();
        await tester.pumpAndSettle();

        expect(find.text('👍 1'), findsOneWidget);
      });

      testWidgets('the search finds emoji by their names', (tester) async {
        await start(tester, usedBefore: true);
        await openTask(tester);
        await openComments(tester);
        await write(tester, 'Ask the vet');
        await tester.tap(find.byTooltip('Comment menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add a reaction'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).last, 'rocket');
        await tester.pumpAndSettle();

        expect(find.text('🚀'), findsOneWidget);
        expect(find.text('RECENTLY USED'), findsNothing);
      });

      testWidgets('the sheet opened by Show all keeps the keyboard closed, '
          'the bar writing at once', (tester) async {
        await start(tester, usedBefore: true);
        await openTask(tester);
        await openComments(tester);
        await write(tester, 'First note');
        await tester.tap(find.byKey(commentsBackKey));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Show all'));
        await tester.pumpAndSettle();

        expect(find.byKey(commentSendKey), findsNothing);
      });

      testWidgets('the heading folds what shows of the comments', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await openTask(tester);
        await openComments(tester);
        await write(tester, 'First note');
        await tester.tap(find.byKey(commentsBackKey));
        await tester.pumpAndSettle();

        expect(find.text('Show all'), findsOneWidget);
        await tester.ensureVisible(find.byKey(previewHeadingKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(previewHeadingKey));
        await tester.pumpAndSettle();

        expect(find.text('Show all'), findsNothing);
        expect(find.text('Comments  1'), findsOneWidget);
      });

      testWidgets('a reaction kept shows on its comment, and a tap takes it '
          'off', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => CommentRepository.sealed(commentRows, keys).add(
            CommentContent(
              taskId: 'none',
              text: noteOf('x'),
              writtenAt: DateTime.utc(2026),
            ),
          ),
        );
        await openTask(tester);
        final id = await tester.runAsync(
          () => TaskRepository.sealed(taskRows, keys).all(),
        );
        final comments = CommentRepository.sealed(commentRows, keys);
        await tester.runAsync(
          () => comments.add(
            CommentContent(
              taskId: id!.single.id,
              text: noteOf('Liked'),
              writtenAt: DateTime.utc(2026),
              reactions: const ['❤️'],
            ),
          ),
        );
        commentRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        await openComments(tester);

        expect(find.text('❤️ 1'), findsOneWidget);
        await tester.tap(find.text('❤️ 1'));
        await tester.pumpAndSettle();
        commentRows.bringRemoteChanges();
        await tester.pumpAndSettle();

        expect(find.text('❤️ 1'), findsNothing);
      });
      group('attachments (Halkyon ADR 0043, D8)', () {
        final receipt = (
          name: 'receipt.pdf',
          bytes: Uint8List.fromList(List.filled(3000, 7)),
        );

        testWidgets('the paperclip under the description attaches a file, '
            'shown as its chip, which opens in the system app; removed after '
            'asking', (tester) async {
          await start(tester, usedBefore: true);
          await openTask(tester);
          picker.nextMany = [receipt];

          await tester.tap(find.byKey(attachButtonKey));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          expect(find.text('receipt.pdf'), findsOneWidget);
          expect(find.text('3 KB'), findsOneWidget);
          expect(attachmentRows.byId, hasLength(1));

          await tester.tap(find.text('receipt.pdf'));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();
          expect(opener.opened.single.name, 'receipt.pdf');
          expect(opener.opened.single.mimeType, 'application/pdf');
          expect(opener.opened.single.bytes, receipt.bytes);

          final id = attachmentRows.byId.keys.single;
          await tester.tap(find.byKey(attachmentMenuKey(id)));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Remove'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Remove').last);
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          expect(attachmentRows.byId, isEmpty);
          expect(find.text('receipt.pdf'), findsNothing);
        });

        testWidgets('a task with files says so in its row, as its comments '
            "are counted: a paperclip and how many (the developer's, 1 Dec "
            '2026)', (tester) async {
          await start(tester, usedBefore: true);
          await openTask(tester);
          picker.nextMany = [receipt];
          await tester.tap(find.byKey(attachButtonKey));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();
          await closeTaskSheet(tester);

          final row = find.ancestor(
            of: find.text('Vaccination'),
            matching: find.byType(TaskTile),
          );
          final paperclip = find.descendant(
            of: row,
            matching: find.byIcon(LucideIcons.paperclip),
          );
          expect(paperclip, findsOneWidget);
          expect(
            find.descendant(
              of: find
                  .ancestor(of: paperclip, matching: find.byType(Row))
                  .first,
              matching: find.text('1'),
            ),
            findsOneWidget,
          );
        });

        testWidgets("the paperclip stands level with the description's icon, "
            "as large, on the desktop's denser layout too (the developer's "
            'decision of 17 Nov 2026)', (tester) async {
          await start(tester, usedBefore: true);
          await openTask(tester);
          final description = find.byIcon(LucideIcons.text);
          final paperclip = find.descendant(
            of: find.byKey(attachButtonKey),
            matching: find.byIcon(LucideIcons.paperclip),
          );
          expect(
            tester.getCenter(paperclip).dy,
            moreOrLessEquals(tester.getCenter(description).dy, epsilon: 0.5),
          );
          expect(tester.getSize(paperclip), tester.getSize(description));
        }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

        group("quick add's + attaches files to the task it adds, as "
            "Todoist's (the developer's decision of 17 Nov 2026)", () {
          /// Opens quick add in the Inbox with [title] typed.
          Future<void> quickAddWith(WidgetTester tester, String title) async {
            await start(tester, usedBefore: true);
            await goTab(tester, 'Inbox');
            await tester.tap(find.byTooltip('Add task'));
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField).first, title);
            await tester.pump();
          }

          /// Chooses Attachment in quick add's + menu.
          Future<void> attach(WidgetTester tester) async {
            await tester.tap(find.byTooltip('More').last);
            await tester.pumpAndSettle();
            await tester.tap(find.text('Attachment'));
            await tester.runAsync(() => Future<void>.delayed(Duration.zero));
            await tester.pumpAndSettle();
          }

          testWidgets('the files picked show in the bar, and are attached '
              'once the task is added', (tester) async {
            await quickAddWith(tester, 'Vaccination');
            picker.nextMany = [receipt];
            await attach(tester);
            expect(find.text('receipt.pdf'), findsOneWidget);
            expect(attachmentRows.byId, isEmpty, reason: 'no task yet');

            await tester.tap(find.byTooltip('Add'));
            await tester.runAsync(() => Future<void>.delayed(Duration.zero));
            await tester.pumpAndSettle();
            expect(attachmentRows.byId, hasLength(1));
            expect(
              find.text('receipt.pdf'),
              findsNothing,
              reason: 'the bar is ready for the next one',
            );
            await tester.tapAt(const Offset(20, 20));
            await tester.pumpAndSettle();

            await tester.tap(find.text('Vaccination'));
            await tester.pumpAndSettle();
            expect(find.text('receipt.pdf'), findsOneWidget);
            expect(find.text('3 KB'), findsOneWidget);
          });

          testWidgets("a file picked is taken off by a tap on it before it's "
              'added', (tester) async {
            await quickAddWith(tester, 'Vaccination');
            picker.nextMany = [receipt];
            await attach(tester);
            await tester.tap(find.text('receipt.pdf'));
            await tester.pumpAndSettle();
            expect(find.text('receipt.pdf'), findsNothing);

            await tester.tap(find.byTooltip('Add'));
            await tester.runAsync(() => Future<void>.delayed(Duration.zero));
            await tester.pumpAndSettle();
            expect(attachmentRows.byId, isEmpty);
          });

          testWidgets("a file dialog that won't open says so there too", (
            tester,
          ) async {
            await quickAddWith(tester, 'Vaccination');
            picker.failWith = ArgumentError('no filter Linux takes');
            await attach(tester);
            expect(
              find.text("Files can't be picked right now."),
              findsOneWidget,
            );
            expect(find.text('receipt.pdf'), findsNothing);
          });
        });

        testWidgets("a file dialog that won't open says so, and attaches "
            'nothing', (tester) async {
          await start(tester, usedBefore: true);
          await openTask(tester);
          picker.failWith = ArgumentError('no filter Linux takes');

          await tester.tap(find.byKey(attachButtonKey));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          expect(picker.asked.single, isEmpty, reason: 'any file');
          expect(find.text("Files can't be picked right now."), findsOneWidget);
          expect(attachmentRows.byId, isEmpty);
        });

        testWidgets('a file no app opens is saved where the person '
            'chooses', (tester) async {
          await start(tester, usedBefore: true);
          await openTask(tester);
          picker.nextMany = [receipt];
          opener.takes = false;
          await tester.tap(find.byKey(attachButtonKey));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          await tester.tap(find.text('receipt.pdf'));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          final saver =
              MyrmexDependencies.of(
                    tester.element(find.text('receipt.pdf')),
                  ).fileSaver
                  as MemoryFileSaver;
          expect(saver.saved.single.name, 'receipt.pdf');
        });

        testWidgets('a comment goes with files alone, which show on it, and '
            'its files go with it', (tester) async {
          await start(tester, usedBefore: true);
          await openTask(tester);
          await openComments(tester);
          picker.nextMany = [receipt];

          await tester.tap(find.byKey(commentAttachKey));
          await tester.pumpAndSettle();
          expect(find.widgetWithText(InputChip, 'receipt.pdf'), findsOneWidget);
          await tester.tap(find.byKey(commentSendKey));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          expect(find.widgetWithText(InputChip, 'receipt.pdf'), findsNothing);
          expect(find.text('receipt.pdf'), findsOneWidget);
          expect(attachmentRows.byId, hasLength(1));

          await tester.tap(find.byTooltip('Comment menu'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Delete comment'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Delete comment').last);
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();

          expect(attachmentRows.byId, isEmpty);
        });
      });
    });

    group('filters and labels (D35)', () {
      Future<void> openFilters(WidgetTester tester) async {
        await goTab(tester, 'Browse');
        await tester.tap(find.byKey(filtersEntryKey));
        await tester.pumpAndSettle();
      }

      Future<void> tasksOf(
        WidgetTester tester,
        Map<String, ({Priority priority, List<String> labels})> all,
      ) async {
        await tester.runAsync(() async {
          final inbox = await ProjectRepository.sealed(
            projectRows,
            keys,
          ).ensureInbox();
          final repository = TaskRepository.sealed(taskRows, keys);
          for (final MapEntry(key: title, value: task) in all.entries) {
            await repository.add(
              TaskContent(
                title: title,
                projectId: inbox,
                priority: task.priority,
                labelIds: task.labels,
              ),
            );
          }
        });
        projectRows.bringRemoteChanges();
        taskRows.bringRemoteChanges();
        await tester.pumpAndSettle();
      }

      testWidgets('a new filter says what it finds as it is typed, and '
          "can't be kept while it isn't understood", (tester) async {
        await start(tester, usedBefore: true);
        await tasksOf(tester, const {
          'Pay rent': (priority: Priority.p1, labels: []),
          'Water plants': (priority: Priority.none, labels: []),
        });
        await openFilters(tester);

        await tester.tap(find.byKey(filterAddKey));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(filterNameKey), 'Urgent');
        await tester.enterText(find.byKey(filterQueryKey), 'p1 & (');
        await tester.pumpAndSettle();
        expect(find.text('This query ends too soon'), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byKey(filterSaveKey)).onPressed,
          isNull,
        );

        await tester.enterText(find.byKey(filterQueryKey), 'p1');
        await tester.pumpAndSettle();
        expect(find.text('1 task matches'), findsOneWidget);
        await tester.tap(find.byKey(filterSaveKey));
        await tester.pumpAndSettle();
        filterRows.bringRemoteChanges();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Urgent'));
        await tester.pumpAndSettle();
        expect(find.text('Pay rent'), findsOneWidget);
        expect(find.text('Water plants'), findsNothing);
      });

      testWidgets('a favourite filter and a favourite label show in Browse; '
          'others stay on their screen', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(() async {
          final filters = FilterRepository.sealed(filterRows, keys);
          await filters.add(
            const FilterContent(name: 'Kept', query: 'p1', favorite: true),
          );
          await filters.add(const FilterContent(name: 'Plain', query: 'p2'));
          await LabelRepository.sealed(
            labelRows,
            keys,
          ).add(const LabelContent(name: 'errand', favorite: true));
        });
        filterRows.bringRemoteChanges();
        labelRows.bringRemoteChanges();
        await tester.pumpAndSettle();

        await goTab(tester, 'Browse');
        expect(find.text('Kept'), findsOneWidget);
        expect(find.text('errand'), findsOneWidget);
        expect(find.text('Plain'), findsNothing);
      });

      testWidgets("a label's screen lists its open tasks, those alone", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        final errand = await tester.runAsync(
          () => LabelRepository.sealed(
            labelRows,
            keys,
          ).add(const LabelContent(name: 'errand')),
        );
        labelRows.bringRemoteChanges();
        await tasksOf(tester, {
          'Post office': (priority: Priority.none, labels: [errand!]),
          'Read a book': (priority: Priority.none, labels: const []),
        });

        await openFilters(tester);
        await tester.tap(find.text('errand'));
        await tester.pumpAndSettle();

        expect(find.text('Post office'), findsOneWidget);
        expect(find.text('Read a book'), findsNothing);
      });

      testWidgets('a filter deleted is gone, after asking', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => FilterRepository.sealed(
            filterRows,
            keys,
          ).add(const FilterContent(name: 'Urgent', query: 'p1')),
        );
        filterRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        await openFilters(tester);
        await tester.tap(find.text('Urgent'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Filter menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete filter'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete filter').last);
        await tester.pumpAndSettle();
        filterRows.bringRemoteChanges();
        await tester.pumpAndSettle();

        expect(
          await tester.runAsync(
            () => FilterRepository.sealed(filterRows, keys).all(),
          ),
          isEmpty,
        );
      });
    });

    testWidgets('the tabs wash down from the top in strawberry', (
      tester,
    ) async {
      await start(tester, usedBefore: true);

      final wash = tester.element(find.byType(TopGradient).first);
      expect(ScreenColor.of(wash), PaletteColor.strawberry.background);
    });

    testWidgets("Settings' Sync card follows the sync as it goes, not where "
        'it stood as the app opened', (tester) async {
      await start(tester, usedBefore: true);
      await openSettings(tester);
      await tester.tap(find.text('Sync now'));
      await tester.pumpAndSettle();
      expect(find.text('Everything synced'), findsOneWidget);

      syncFailure = Exception('No connection');
      await tester.tap(find.text('Sync now'));
      await tester.pumpAndSettle();
      expect(find.text('Sync is failing'), findsOneWidget);

      syncFailure = null;
      await tester.tap(find.text('Sync now'));
      await tester.pumpAndSettle();
      expect(find.text('Everything synced'), findsOneWidget);
    });

    testWidgets("Browse's cog leads to Settings, over the tabs; the other "
        'tabs have none, and no account sheet is left', (tester) async {
      await start(tester, usedBefore: true);

      for (final tab in ['Today', 'Upcoming', 'Inbox']) {
        await goTab(tester, tab);
        expect(find.byTooltip('Settings'), findsNothing, reason: tab);
        expect(find.byTooltip('Account'), findsNothing, reason: tab);
      }
      await openSettings(tester);
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Browse'), findsOneWidget);
    });

    testWidgets("Browse's Profile row opens every Halkyon app's Profile over "
        'the tabs: the account, how the person signs in, and the public '
        'profile', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Browse');

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(HalkyonProfile), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.widgetWithText(ListTile, 'Public profile'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, 'Account'));
      await tester.pumpAndSettle();
      expect(find.text('Ways to sign in'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Browse'), findsOneWidget);
    });

    testWidgets(
      'Settings has Sync first, the account, then About Myrmex last and '
      'the version small at the very foot',
      (tester) async {
        await start(tester, usedBefore: true);
        await openSettings(tester);

        final order = [
          'Sync',
          'Account',
          'Sign out',
          'About Myrmex',
          'Version 0.1.0 (build 1)',
        ].map((text) => tester.getTopLeft(find.text(text)).dy).toList();
        expect(order, [...order]..sort());
      },
    );

    testWidgets("from medium windows on, a rail with Todo's icon on top", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      tester.view.physicalSize = const Size(1000, 800);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.bySemanticsLabel('Myrmex'),
        ),
        findsOneWidget,
      );
    });
  });

  group('tasks (ADR 0033, D8)', () {
    /// The person's tasks, read past the app as another device would.
    TaskRepository tasks() => TaskRepository.sealed(taskRows, keys);

    /// The Inbox's ID, as the app made it.
    String inbox() => ProjectRepository.sealed(projectRows, keys).inboxId;

    /// Adds [title] through quick add, from the current tab's button.
    Future<void> quickAdd(WidgetTester tester, String title) async {
      await tester.tap(find.byTooltip('Add task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, title);
      // Add is on once there is a title.
      await tester.pump();
      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      // The bar stays for the next one; a tap beside it closes it.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
    }

    /// Writes [content] as another device of the person's would, the sync
    /// bringing it.
    Future<void> seed(WidgetTester tester, TaskContent content) async {
      await tester.runAsync(() => tasks().add(content));
      taskRows.bringRemoteChanges();
      await tester.pumpAndSettle();
    }

    group('the list scrolls to a task as quick add adds it, as '
        "Todoist's (the developer's review, 10 Nov 2026)", () {
      /// The Inbox holding [count] tasks.
      Future<void> inboxOf(WidgetTester tester, int count) async {
        await start(tester, usedBefore: true);
        for (var index = 0; index < count; index++) {
          await seed(
            tester,
            TaskContent(
              title: 'Task $index',
              projectId: inbox(),
              position: index.toDouble(),
            ),
          );
        }
        await goTab(tester, 'Inbox');
      }

      /// Adds [title] through the quick add bar open.
      Future<void> add(WidgetTester tester, String title) async {
        await tester.enterText(find.byKey(quickAddTitleKey), title);
        await tester.pump();
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();
      }

      double barTop(WidgetTester tester) =>
          tester.getTopLeft(find.byType(QuickAddBar)).dy;

      testWidgets('on a phone, each one just above the bar, however long '
          'the list', (tester) async {
        await inboxOf(tester, 25);
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();

        for (final title in ['Newest', 'Newer still']) {
          await add(tester, title);
          final row = tester.getRect(find.text(title));
          expect(row.bottom, lessThanOrEqualTo(barTop(tester)));
          expect(row.bottom, greaterThan(barTop(tester) - 120));
        }
      });

      testWidgets('a list that has room for it stays where it is', (
        tester,
      ) async {
        await inboxOf(tester, 2);
        final top = tester.getTopLeft(find.text('Task 0'));
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();

        await add(tester, 'Newest');
        expect(tester.getTopLeft(find.text('Task 0')), top);
        expect(find.text('Newest'), findsOneWidget);
      });

      testWidgets('on the desktop, beside the dialog, into view', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await inboxOf(tester, 25);
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();

        await add(tester, 'Newest');
        final row = tester.getRect(find.text('Newest'));
        expect(
          row.bottom,
          lessThanOrEqualTo(
            tester.view.physicalSize.height / tester.view.devicePixelRatio,
          ),
        );
        expect(row.top, greaterThan(0));
        debugDefaultTargetPlatformOverride = null;
      });
    });

    testWidgets('a task added in the Inbox shows there, sealed on its way', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Inbox');

      await quickAdd(tester, 'Buy milk');

      expect(find.text('Buy milk'), findsOneWidget);
      final stored = await tester.runAsync(() => tasks().all());
      expect(stored!.single.content?.title, 'Buy milk');
      expect(stored.single.content?.projectId, inbox());
      expect(taskRows.byId.values.single.keyId, isNotNull);
    });

    group("a project's Display (D17)", () {
      Finder row(String title) => find.widgetWithText(ListTile, title);

      Future<void> display(WidgetTester tester) async {
        await tester.tap(find.byTooltip('Display'));
        await tester.pumpAndSettle();
      }

      Future<void> pick(
        WidgetTester tester,
        String setting,
        String value,
      ) async {
        await tester.ensureVisible(find.widgetWithText(ListTile, setting));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, setting));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, value).last);
        await tester.pumpAndSettle();
      }

      Future<void> done(WidgetTester tester) async {
        await tester.tap(find.widgetWithText(FilledButton, 'Done'));
        await tester.pumpAndSettle();
      }

      Future<void> inboxOf(WidgetTester tester) async {
        await start(tester, usedBefore: true);
        for (final (index, (title, priority)) in [
          ('cherry', Priority.none),
          ('Apple', Priority.p1),
          ('banana', Priority.p2),
        ].indexed) {
          await seed(
            tester,
            TaskContent(
              title: title,
              projectId: inbox(),
              position: index.toDouble(),
              priority: priority,
            ),
          );
        }
        await goTab(tester, 'Inbox');
      }

      List<String> order(WidgetTester tester) => ['cherry', 'Apple', 'banana']
        ..sort(
          (a, b) => tester
              .getCenter(row(a))
              .dy
              .compareTo(tester.getCenter(row(b)).dy),
        );

      testWidgets("the layouts as Todoist's: a picture of each above its "
          'name, on one line each, and a radio button marking the one in '
          "use (the developer's review, 3 Nov 2026)", (tester) async {
        await inboxOf(tester);
        await display(tester);

        final line = tester.getSize(find.text('List')).height;
        for (final name in ['List', 'Board', 'Calendar']) {
          expect(tester.getSize(find.text(name)).height, line, reason: name);
        }
        final radios = find.byType(Radio<ProjectLayout>);
        expect(radios, findsNWidgets(3));
        expect(
          tester
              .widget<RadioGroup<ProjectLayout>>(
                find.byType(RadioGroup<ProjectLayout>),
              )
              .groupValue,
          ProjectLayout.list,
        );

        await tester.tap(find.text('Board'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<RadioGroup<ProjectLayout>>(
                find.byType(RadioGroup<ProjectLayout>),
              )
              .groupValue,
          ProjectLayout.board,
        );
      });

      testWidgets('sorting by name orders the list, kept in the project for '
          'every device; a dot marks the button; Reset all puts it back', (
        tester,
      ) async {
        await inboxOf(tester);
        expect(order(tester), ['cherry', 'Apple', 'banana']);
        expect(
          tester.widget<Badge>(find.byType(Badge).first).isLabelVisible,
          isFalse,
        );

        await display(tester);
        await pick(tester, 'Sorting', 'Name');
        await done(tester);

        expect(order(tester), ['Apple', 'banana', 'cherry']);
        final projects = await tester.runAsync(
          () => ProjectRepository.sealed(projectRows, keys).all(),
        );
        expect(
          projects!
              .singleWhere((project) => project.id == inbox())
              .content
              ?.view
              .sorting,
          TaskSorting.name,
        );
        expect(
          tester.widget<Badge>(find.byType(Badge).first).isLabelVisible,
          isTrue,
        );

        await display(tester);
        await tester.tap(find.text('Reset all'));
        await tester.pumpAndSettle();
        await done(tester);
        expect(order(tester), ['cherry', 'Apple', 'banana']);
      });

      testWidgets('grouped by priority, each priority under its heading', (
        tester,
      ) async {
        await inboxOf(tester);

        await display(tester);
        await pick(tester, 'Grouping', 'Priority');
        await done(tester);

        expect(find.text('Priority 1  1'), findsOneWidget);
        expect(find.text('Priority 2  1'), findsOneWidget);
        expect(find.text('No priority  1'), findsOneWidget);
      });

      testWidgets('a filter by priority leaves out the others; none left, it '
          'says so', (tester) async {
        await inboxOf(tester);

        await display(tester);
        // Below the layouts' pictures: scrolled to on a phone.
        await tester.ensureVisible(find.widgetWithText(ListTile, 'Priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(CheckboxListTile, 'Priority 1'));
        await tester.pump();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ListTile, 'Priority 1'), findsOneWidget);
        await done(tester);

        expect(row('Apple'), findsOneWidget);
        expect(row('banana'), findsNothing);
        expect(row('cherry'), findsNothing);
      });

      testWidgets('rows are dragged only while sorted by hand', (tester) async {
        await inboxOf(tester);
        await display(tester);
        await pick(tester, 'Sorting', 'Priority');
        await done(tester);
        expect(find.byType(DraggableTask), findsNothing);

        await display(tester);
        await pick(tester, 'Sorting', 'Manual');
        await done(tester);
        expect(find.byType(DraggableTask), findsNWidgets(3));
      });

      group('Table (D36)', () {
        testWidgets('a wide window offers it and shows columns; the row opens '
            'its task', (tester) async {
          await inboxOf(tester);
          await seed(
            tester,
            TaskContent(
              title: 'Pay rent',
              projectId: inbox(),
              priority: Priority.p3,
            ),
          );
          tester.view.physicalSize = const Size(1400, 900);
          await tester.pumpAndSettle();
          await display(tester);
          await tester.tap(find.text('Table'));
          await tester.pumpAndSettle();
          await done(tester);

          expect(find.byKey(ProjectTable.headingKey), findsOneWidget);
          for (final column in ['Task', 'Date', 'Deadline', 'Labels']) {
            expect(
              find.descendant(
                of: find.byKey(ProjectTable.headingKey),
                matching: find.text(column),
              ),
              findsOneWidget,
            );
          }
          expect(find.text('Priority 3'), findsOneWidget);

          await tester.tap(find.text('Pay rent'));
          await tester.pumpAndSettle();
          expect(find.text('Pay rent'), findsNWidgets(2));
        });

        Future<void> asTable(WidgetTester tester, ProjectView view) async {
          final all = await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).all(),
          );
          await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).update(
              inbox(),
              all!
                  .firstWhere((project) => project.id == inbox())
                  .content!
                  .copyWith(view: view),
            ),
          );
          projectRows.bringRemoteChanges();
          tester.view.physicalSize = const Size(1400, 900);
          await tester.pumpAndSettle();
        }

        ProjectView? kept(List<StoredProject> projects) => projects
            .firstWhere((project) => project.id == inbox())
            .content
            ?.view;

        testWidgets("a heading offers what its column can do: Task can't be "
            'hidden or filtered, Labels not sorted, the ends not moved '
            'further', (tester) async {
          await inboxOf(tester);
          await asTable(
            tester,
            const ProjectView(layout: ProjectLayout.table),
          );

          await tester.tap(find.byKey(ProjectTable.columnKey(TaskColumn.task)));
          await tester.pumpAndSettle();
          expect(find.text('Sort ascending'), findsOneWidget);
          expect(find.text('Hide column'), findsNothing);
          expect(find.text('Filter'), findsNothing);
          expect(
            tester
                .widget<PopupMenuItem<Object?>>(
                  find.ancestor(
                    of: find.text('Move left'),
                    matching: find.byWidgetPredicate(
                      (widget) => widget is PopupMenuItem,
                    ),
                  ),
                )
                .enabled,
            isFalse,
          );
          await tester.tapAt(const Offset(700, 800));
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(ProjectTable.columnKey(TaskColumn.labels)),
          );
          await tester.pumpAndSettle();
          expect(find.text('Sort ascending'), findsNothing);
          expect(find.text('Filter'), findsOneWidget);
          expect(find.text('Hide column'), findsOneWidget);
        });

        testWidgets('hiding a column and sorting from a heading are kept', (
          tester,
        ) async {
          await inboxOf(tester);
          await asTable(
            tester,
            const ProjectView(layout: ProjectLayout.table),
          );

          await tester.tap(find.byKey(ProjectTable.columnKey(TaskColumn.date)));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Hide column'));
          await tester.pumpAndSettle();
          projectRows.bringRemoteChanges();
          await tester.pumpAndSettle();
          expect(
            find.byKey(ProjectTable.columnKey(TaskColumn.date)),
            findsNothing,
          );

          await tester.tap(find.byKey(ProjectTable.columnKey(TaskColumn.task)));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Sort descending'));
          await tester.pumpAndSettle();
          final projects = await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).all(),
          );
          expect(kept(projects!)?.sorting, TaskSorting.name);
          expect(kept(projects)?.descending, isTrue);
          expect(kept(projects)?.columns, isNot(contains(TaskColumn.date)));
        });

        testWidgets('more columns than fit scroll sideways, nothing '
            'overflowing', (tester) async {
          await inboxOf(tester);
          await asTable(
            tester,
            const ProjectView(
              layout: ProjectLayout.table,
              columns: TaskColumn.values,
            ),
          );
          tester.view.physicalSize = const Size(900, 700);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byKey(ProjectTable.headingKey), findsOneWidget);
          expect(
            find.byKey(ProjectTable.columnKey(TaskColumn.created)),
            findsOneWidget,
          );
        });

        testWidgets('a phone is not offered it, and shows a table kept '
            'elsewhere as a list', (tester) async {
          await inboxOf(tester);
          await display(tester);
          expect(find.text('Table'), findsNothing);
          await done(tester);

          final inboxContent = await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).all(),
          );
          await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).update(
              inbox(),
              inboxContent!
                  .firstWhere((project) => project.id == inbox())
                  .content!
                  .copyWith(
                    view: const ProjectView(layout: ProjectLayout.table),
                  ),
            ),
          );
          projectRows.bringRemoteChanges();
          await tester.pumpAndSettle();

          expect(find.byKey(ProjectTable.headingKey), findsNothing);
          expect(find.byType(TaskTile), findsWidgets);
        });
      });

      group('Board', () {
        /// The Inbox as a board, with a section "Errands" holding "Stamps".
        Future<String> boardOf(WidgetTester tester) async {
          await inboxOf(tester);
          final errands = await tester.runAsync(
            () => SectionRepository.sealed(
              sectionRows,
              keys,
            ).add(SectionContent(name: 'Errands', projectId: inbox())),
          );
          sectionRows.bringRemoteChanges();
          await seed(
            tester,
            TaskContent(
              title: 'Stamps',
              projectId: inbox(),
              sectionId: errands,
            ),
          );
          await display(tester);
          await tester.tap(find.text('Board'));
          await tester.pumpAndSettle();
          await done(tester);
          return errands!;
        }

        testWidgets('a column for the tasks in no section and one a section, '
            'paged on a phone with dots below; kept in the project', (
          tester,
        ) async {
          await boardOf(tester);

          expect(find.text('(No section)  3'), findsOneWidget);
          expect(find.byKey(ProjectBoard.dotsKey), findsOneWidget);
          final projects = await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).all(),
          );
          expect(
            projects!
                .singleWhere((project) => project.id == inbox())
                .content
                ?.view
                .layout,
            ProjectLayout.board,
          );

          await tester.fling(
            find.byType(PageView),
            const Offset(-300, 0),
            1000,
          );
          await tester.pumpAndSettle();
          expect(find.text('Errands  1'), findsOneWidget);
          expect(find.text('Stamps').hitTestable(), findsOneWidget);
        });

        testWidgets("a column's Add task adds into its section", (
          tester,
        ) async {
          final errands = await boardOf(tester);
          await tester.fling(
            find.byType(PageView),
            const Offset(-300, 0),
            1000,
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.widgetWithText(TextButton, 'Add task').hitTestable(),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byKey(quickAddTitleKey), 'Envelopes');
          await tester.pump();
          await tester.tap(find.byTooltip('Add'));
          await tester.pumpAndSettle();

          final all = await tester.runAsync(() => tasks().all());
          expect(
            all!
                .singleWhere((task) => task.content?.title == 'Envelopes')
                .content
                ?.sectionId,
            errands,
          );
        });

        testWidgets('on a wide window the columns stand side by side, and a '
            'card dragged onto another column goes last in it', (
          tester,
        ) async {
          final errands = await boardOf(tester);
          tester.view.physicalSize = const Size(1000, 900);
          await tester.pumpAndSettle();
          expect(find.byType(PageView), findsNothing);
          expect(find.text('Errands  1'), findsOneWidget);

          final from = tester.getCenter(row('Apple'));
          final gesture = await tester.startGesture(from);
          await tester.pump(
            kLongPressTimeout + const Duration(milliseconds: 50),
          );
          final to = tester.getBottomLeft(row('Stamps')) + const Offset(40, 80);
          for (var step = 1; step <= 10; step++) {
            await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
            await tester.pump();
          }
          await gesture.up();
          await tester.pumpAndSettle();

          final all = await tester.runAsync(() => tasks().all());
          final apple = all!.singleWhere((t) => t.content?.title == 'Apple');
          expect(apple.content?.sectionId, errands);
          expect(find.text('Errands  2'), findsOneWidget);
        });
      });
      group('Calendar', () {
        Future<void> calendarOf(WidgetTester tester) async {
          await inboxOf(tester);
          await display(tester);
          await tester.tap(find.text('Calendar'));
          await tester.pumpAndSettle();
          await done(tester);
        }

        testWidgets('the week strip and the days with the dated tasks; those '
            'without a date under No date; kept in the project', (
          tester,
        ) async {
          await calendarOf(tester);
          await seed(
            tester,
            TaskContent(
              title: 'Dentist',
              projectId: inbox(),
              date: TaskDate(Day.of(DateTime.now()).plus(1)),
            ),
          );

          expect(find.byType(WeekStrip), findsOneWidget);
          expect(row('Dentist'), findsOneWidget);
          expect(row('cherry'), findsNothing, reason: 'no date');
          final projects = await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).all(),
          );
          expect(
            projects!
                .singleWhere((project) => project.id == inbox())
                .content
                ?.view
                .layout,
            ProjectLayout.calendar,
          );

          await tester.tap(find.byKey(ProjectCalendarView.noDateKey));
          await tester.pumpAndSettle();
          for (final title in ['cherry', 'Apple', 'banana']) {
            expect(row(title), findsOneWidget);
          }
          expect(row('Dentist'), findsNWidgets(1), reason: 'behind the sheet');
        });

        testWidgets('Future occurrences shows a repeating task on its later '
            'days too, not ticked off there; grouping is left out', (
          tester,
        ) async {
          await calendarOf(tester);
          await seed(
            tester,
            TaskContent(
              title: 'Water plants',
              projectId: inbox(),
              date: TaskDate(
                Day.of(DateTime.now()),
                repeat: const Repeat(RepeatUnit.day),
              ),
            ),
          );
          expect(row('Water plants'), findsOneWidget);

          await display(tester);
          expect(find.widgetWithText(ListTile, 'Grouping'), findsNothing);
          await tester.tap(
            find.widgetWithText(SwitchListTile, 'Future occurrences'),
          );
          await tester.pumpAndSettle();
          await done(tester);

          expect(row('Water plants').evaluate().length, greaterThan(7));
          expect(
            find.byTooltip('A later time of a repeating task'),
            findsNWidgets(row('Water plants').evaluate().length - 1),
          );
          expect(find.byTooltip('Mark as done'), findsOneWidget);
        });

        testWidgets("the Inbox's Calendar is an Agenda or 3-day, as its "
            'Display picks, kept in the Inbox; another project offers '
            "neither (the developer's review, 7 Nov 2026, as Todoist's)", (
          tester,
        ) async {
          await calendarOf(tester);
          await seed(
            tester,
            TaskContent(
              title: 'Dentist',
              projectId: inbox(),
              date: TaskDate(Day.of(DateTime.now()), time: 10 * 60),
            ),
          );
          expect(find.byType(WeekStrip), findsOneWidget);

          await display(tester);
          expect(
            find.descendant(
              of: find.byKey(calendarLayoutKey),
              matching: find.text('Agenda'),
            ),
            findsOneWidget,
          );
          await tester.tap(find.byKey(calendarLayoutKey));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(ListTile, '3-day').last);
          await tester.pumpAndSettle();
          expect(
            find.descendant(
              of: find.byKey(calendarLayoutKey),
              matching: find.text('3-day'),
            ),
            findsOneWidget,
          );
          await done(tester);

          expect(find.byType(HourGrid), findsOneWidget);
          expect(find.byType(WeekStrip), findsNothing);
          expect(
            find.descendant(
              of: find.byType(HourGrid),
              matching: find.text('Dentist'),
            ),
            findsOneWidget,
          );
          final projects = await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).all(),
          );
          expect(
            projects!
                .singleWhere((project) => project.id == inbox())
                .content
                ?.view
                .calendarLayout,
            CalendarLayout.threeDay,
          );

          // A project of its own: its Calendar is the agenda alone.
          await tester.runAsync(
            () => ProjectRepository.sealed(projectRows, keys).save(
              const ProjectContent(
                name: 'Shopping',
                position: 1,
                view: ProjectView(
                  layout: ProjectLayout.calendar,
                  calendarLayout: CalendarLayout.threeDay,
                ),
              ),
            ),
          );
          projectRows.bringRemoteChanges();
          await goTab(tester, 'Browse');
          await tester.tap(find.text('Shopping'));
          await tester.pumpAndSettle();
          expect(find.byType(WeekStrip), findsOneWidget);
          expect(find.byType(HourGrid), findsNothing);
          await display(tester);
          expect(find.byKey(calendarLayoutKey), findsNothing);
        });

        group('as a month on a wide window', () {
          /// Another day of today's month, so in its grid.
          Day otherDay() {
            final today = Day.of(DateTime.now());
            return today.plus(1).month == today.month
                ? today.plus(1)
                : today.plus(-1);
          }

          /// The Inbox's Calendar on a desktop's window, [titles] today.
          Future<List<String>> monthOf(
            WidgetTester tester, [
            List<String> titles = const ['Dentist'],
          ]) async {
            await calendarOf(tester);
            for (final title in titles) {
              await seed(
                tester,
                TaskContent(
                  title: title,
                  projectId: inbox(),
                  date: TaskDate(Day.of(DateTime.now())),
                ),
              );
            }
            tester.view.physicalSize = const Size(1000, 900);
            await tester.pumpAndSettle();
            final stored = await tester.runAsync(() => tasks().all());
            return [
              for (final title in titles)
                stored!.singleWhere((t) => t.content?.title == title).id,
            ];
          }

          testWidgets('the month’s weeks, each day with its tasks; the agenda '
              'again once the window narrows', (tester) async {
            final [id] = await monthOf(tester);
            final today = Day.of(DateTime.now());
            expect(find.byType(MonthGrid), findsOneWidget);
            expect(find.byType(WeekStrip), findsNothing);
            expect(
              find.byKey(MonthGrid.chipKey(id, today)),
              findsOneWidget,
            );
            expect(
              find.byKey(MonthGrid.dayKey(Day(today.year, today.month, 1))),
              findsOneWidget,
            );

            // Two months on: the next month's grid may begin with today's
            // week (29 Nov 2026, a Sunday, opens December's).
            for (var i = 0; i < 2; i++) {
              await tester.tap(find.byTooltip('Following month'));
              await tester.pumpAndSettle();
            }
            expect(find.byKey(MonthGrid.chipKey(id, today)), findsNothing);
            expect(
              find.descendant(
                of: find.byTooltip('Back to today'),
                matching: find.byType(DayCalendarIcon),
              ),
              findsOneWidget,
            );
            await tester.tap(find.byTooltip('Back to today'));
            await tester.pumpAndSettle();
            expect(
              find.byKey(MonthGrid.chipKey(id, today)),
              findsOneWidget,
            );

            tester.view.physicalSize = const Size(412, 900);
            await tester.pumpAndSettle();
            expect(find.byType(MonthGrid), findsNothing);
            expect(find.byType(WeekStrip), findsOneWidget);
          });

          testWidgets('a task held and dropped on another day moves there, '
              'which can be undone', (tester) async {
            final [id] = await monthOf(tester);
            final today = Day.of(DateTime.now());
            final target = otherDay();
            final from = tester.getCenter(
              find.byKey(MonthGrid.chipKey(id, today)),
            );
            final to = tester.getCenter(find.byKey(MonthGrid.dayKey(target)));
            final gesture = await tester.startGesture(from);
            await tester.pump(
              kLongPressTimeout + const Duration(milliseconds: 50),
            );
            for (var step = 1; step <= 10; step++) {
              await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
              await tester.pump();
            }
            await gesture.up();
            await tester.pumpAndSettle();

            Future<Day?> dayOf() async {
              final stored = await tester.runAsync(() => tasks().all());
              return stored!.singleWhere((t) => t.id == id).content!.date?.day;
            }

            expect(await dayOf(), target);
            expect(find.byKey(MonthGrid.chipKey(id, target)), findsOneWidget);

            await tester.tap(find.text('Undo'));
            await tester.pumpAndSettle();
            expect(await dayOf(), today);
          });

          testWidgets('a day with more than fits counts the rest, which open '
              'with the others in a sheet', (tester) async {
            final titles = [for (var i = 1; i <= 8; i++) 'Task $i'];
            await monthOf(tester, titles);
            final today = Day.of(DateTime.now());
            final more = find.byKey(MonthGrid.moreKey(today));
            expect(more, findsOneWidget);
            final shown = titles
                .where((title) => find.text(title).evaluate().isNotEmpty)
                .length;
            expect(shown, lessThan(titles.length));
            expect(find.text('${titles.length - shown} more'), findsOneWidget);

            await tester.tap(more);
            await tester.pumpAndSettle();
            for (final title in titles) {
              expect(row(title), findsOneWidget);
            }
          });

          testWidgets('a day’s free space tapped adds a task on it', (
            tester,
          ) async {
            await monthOf(tester);
            final target = otherDay();
            final cell = find.byKey(MonthGrid.dayKey(target));
            await tester.tapAt(
              tester.getBottomRight(cell) - const Offset(8, 8),
            );
            await tester.pumpAndSettle();
            await tester.enterText(find.byKey(quickAddTitleKey), 'Call');
            await tester.pump();
            await tester.tap(find.byTooltip('Add'));
            await tester.pumpAndSettle();

            final stored = await tester.runAsync(() => tasks().all());
            final call = stored!.singleWhere((t) => t.content?.title == 'Call');
            expect(call.content!.date!.day, target);
            expect(call.content!.projectId, inbox());
          });
        });
      });
    });
    group("Upcoming's Display (D17)", () {
      Future<void> display(WidgetTester tester) async {
        await tester.tap(find.byTooltip('Display'));
        await tester.pumpAndSettle();
      }

      Future<void> done(WidgetTester tester) async {
        await tester.tap(find.widgetWithText(FilledButton, 'Done'));
        await tester.pumpAndSettle();
      }

      Future<void> threeDay(WidgetTester tester) async {
        await goTab(tester, 'Upcoming');
        await display(tester);
        await tester.tap(find.text('3-day'));
        await tester.pumpAndSettle();
        await done(tester);
      }

      testWidgets("the hours run on down to the navigation bar, the day's "
          "end just above it and its fade, as Todoist's (the developer's "
          'review, 7 Nov 2026)', (tester) async {
        await start(tester, usedBefore: true);
        await threeDay(tester);
        final hours = find.descendant(
          of: find.byKey(HourGrid.hoursKey),
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(hours).position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();

        final today = Day.of(DateTime.now());
        final bar = tester
            .getTopLeft(find.byKey(FlushNavigationBar.fadeKey))
            .dy;
        expect(
          tester.getBottomLeft(find.byKey(HourGrid.columnKey(today))).dy,
          moreOrLessEquals(bar, epsilon: 1),
        );
        // Further up, the hours go on under the bar.
        position.jumpTo(position.maxScrollExtent - 200);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomLeft(find.byKey(HourGrid.columnKey(today))).dy,
          greaterThan(900 - 1),
        );
      });

      testWidgets('the arrows stay at the left, whatever the way back to '
          'today or what is overdue beside them', (tester) async {
        await start(tester, usedBefore: true);
        await threeDay(tester);
        final later = find.byTooltip('Later days');
        final atToday = tester.getTopLeft(later);
        expect(
          atToday.dx,
          lessThan(tester.getTopLeft(find.byType(HourGrid)).dx + 80),
        );

        await tester.tap(later);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Back to today'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byTooltip('Back to today'),
            matching: find.byType(DayCalendarIcon),
          ),
          findsOneWidget,
        );
        expect(tester.getTopLeft(later), atToday);

        await tester.tap(find.byTooltip('Back to today'));
        await tester.pumpAndSettle();
        await seed(
          tester,
          TaskContent(
            title: 'Late',
            projectId: inbox(),
            date: TaskDate(Day.of(DateTime.now()).plus(-3)),
          ),
        );
        expect(find.byKey(HourGrid.overdueKey), findsOneWidget);
        expect(tester.getTopLeft(later), atToday);
      });

      testWidgets('3-day shows today and the next two days, a timed task as '
          'a block and one without a time all day; kept in the settings, '
          'sealed', (tester) async {
        await start(tester, usedBefore: true);
        final today = Day.of(DateTime.now());
        await seed(
          tester,
          TaskContent(
            title: 'Dentist',
            projectId: inbox(),
            date: TaskDate(today.plus(1), time: 9 * 60),
          ),
        );
        await seed(
          tester,
          TaskContent(
            title: 'Shop',
            projectId: inbox(),
            date: TaskDate(today.plus(2)),
          ),
        );
        await seed(
          tester,
          TaskContent(
            title: 'Far',
            projectId: inbox(),
            date: TaskDate(today.plus(3)),
          ),
        );
        await threeDay(tester);

        expect(find.byType(HourGrid), findsOneWidget);
        for (final day in [today, today.plus(1), today.plus(2)]) {
          expect(find.byKey(HourGrid.columnKey(day)), findsOneWidget);
        }
        final stored = await tester.runAsync(() => tasks().all());
        final dentist = find.byKey(
          HourGrid.blockKey(
            stored!.singleWhere((t) => t.content?.title == 'Dentist').id,
            today.plus(1),
          ),
        );
        expect(dentist, findsOneWidget);
        expect(tester.getSize(dentist).height, closeTo(28, 1));
        expect(find.text('Shop'), findsOneWidget);
        expect(find.text('Far'), findsNothing);
        expect(settingsRows.byId.values.single.keyId, isNotNull);

        await tester.tap(find.byTooltip('Later days'));
        await tester.pumpAndSettle();
        expect(find.text('Far'), findsOneWidget);
      });

      testWidgets('its Plan shows in 3-day alone; a task of no date dropped on '
          "a later day's hour gets that day and time (D34)", (tester) async {
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(title: 'Someday', projectId: inbox()),
        );
        await goTab(tester, 'Upcoming');
        expect(find.byKey(UpcomingTab.planKey), findsNothing);
        await threeDay(tester);
        expect(find.byKey(UpcomingTab.planKey), findsOneWidget);
        // Before search, Display and the menu every tab has (the
        // developer's review, 7 Nov 2026).
        expect(
          tester.getTopRight(find.byKey(UpcomingTab.planKey)).dx,
          lessThanOrEqualTo(tester.getTopLeft(find.byTooltip('Search')).dx),
        );
        tester.view.physicalSize = const Size(1400, 900);
        await tester.pumpAndSettle();
        expect(find.text('No date'), findsOneWidget);

        final today = Day.of(DateTime.now());
        final row = tester.getCenter(find.text('Someday'));
        final column = tester.getTopLeft(
          find.byKey(HourGrid.columnKey(today.plus(1))),
        );
        final gesture = await tester.startGesture(row);
        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        final to = column + const Offset(30, 11 * 60 + 5);
        for (var step = 1; step <= 10; step++) {
          await gesture.moveTo(Offset.lerp(row, to, step / 10)!);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();

        final date = (await tester.runAsync(
          () => tasks().all(),
        ))!.single.content!.date!;
        expect(date.day, today.plus(1));
        expect(date.time, inInclusiveRange(10 * 60 + 30, 11 * 60 + 30));
        expect(date.time! % 15, 0);
      });

      testWidgets(
        'a click adds a task at that quarter hour, for half an hour',
        (tester) async {
          await start(tester, usedBefore: true);
          await threeDay(tester);
          final today = Day.of(DateTime.now());
          final column = find.byKey(HourGrid.columnKey(today));
          // 14:15 and a little: an hour is 60 logical pixels.
          final at = tester.getTopLeft(column) + const Offset(20, 14 * 60 + 20);
          final mouse = await tester.startGesture(
            at,
            kind: PointerDeviceKind.mouse,
          );
          await mouse.up();
          await tester.pumpAndSettle();
          await tester.enterText(find.byKey(quickAddTitleKey), 'Call');
          await tester.pump();
          await tester.tap(find.byTooltip('Add'));
          await tester.pumpAndSettle();

          final date = (await tester.runAsync(() => tasks().all()))!
              .single
              .content!
              .date!;
          expect(date.day, today);
          expect(date.time, 14 * 60 + 15);
          expect(date.duration, const Duration(minutes: 30));
        },
      );

      testWidgets('a block leaves a strip of its day free on the right, '
          "where a tap still adds a task, as Proton Calendar's (the "
          "developer's review, 10 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        final today = Day.of(DateTime.now());
        await seed(
          tester,
          TaskContent(
            title: 'Dentist',
            projectId: inbox(),
            date: TaskDate(today, time: 9 * 60),
          ),
        );
        await threeDay(tester);
        final stored = await tester.runAsync(() => tasks().all());
        final block = find.byKey(
          HourGrid.blockKey(stored!.single.id, today),
        );
        final column = find.byKey(HourGrid.columnKey(today));

        final free =
            tester.getTopRight(column).dx - tester.getTopRight(block).dx;
        expect(free, closeTo(HourGrid.freeStrip, 1));
        expect(
          tester.getTopLeft(block).dx - tester.getTopLeft(column).dx,
          lessThan(4),
        );

        await tester.tapAt(
          Offset(
            tester.getTopRight(column).dx - HourGrid.freeStrip / 2,
            tester.getCenter(block).dy,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(quickAddTitleKey), findsOneWidget);
      });

      testWidgets('its + is not dragged, the hours taking a tap '
          "instead (the developer's review, 10 Nov 2026); a tap opens quick "
          'add', (tester) async {
        await start(tester, usedBefore: true);
        await threeDay(tester);
        final button = tester.getCenter(find.byType(AddTaskButton));
        final gesture = await tester.startGesture(button);
        for (var step = 1; step <= 5; step++) {
          await gesture.moveTo(button - Offset(0, 40.0 * step));
          await tester.pump();
        }
        expect(find.byKey(AddTaskButton.cancelKey), findsNothing);
        await gesture.up();
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AddTaskButton));
        await tester.pumpAndSettle();
        expect(find.byKey(quickAddTitleKey), findsOneWidget);
      });

      group('a stretch of time chosen by holding and dragging, as Proton '
          "Calendar's (the developer's review, 10 Nov 2026)", () {
        /// Presses at [from] down the [day]'s column with [kind], holds
        /// while a finger must, moves to [to] and lets go; then adds
        /// "Call".
        Future<TaskDate> stretch(
          WidgetTester tester,
          Day day, {
          required double from,
          required double to,
          PointerDeviceKind kind = PointerDeviceKind.touch,
          bool add = true,
        }) async {
          final top = tester.getTopLeft(find.byKey(HourGrid.columnKey(day)));
          final gesture = await tester.startGesture(
            top + Offset(20, from),
            kind: kind,
          );
          if (kind == PointerDeviceKind.touch) {
            await tester.pump(
              kLongPressTimeout + const Duration(milliseconds: 50),
            );
          }
          for (var step = 1; step <= 10; step++) {
            await gesture.moveTo(
              top + Offset(20, from + (to - from) * step / 10),
            );
            await tester.pump(const Duration(milliseconds: 16));
          }
          await gesture.up();
          await tester.pumpAndSettle();
          await tester.enterText(find.byKey(quickAddTitleKey), 'Call');
          await tester.pump();
          await tester.tap(find.byTooltip('Add'));
          await tester.pumpAndSettle();
          return (await tester.runAsync(
            () => tasks().all(),
          ))!.single.content!.date!;
        }

        testWidgets('a mouse dragged down from 10:05 to 11:40 adds a task '
            'from 10:00 to 11:45', (tester) async {
          await start(tester, usedBefore: true);
          await threeDay(tester);
          final today = Day.of(DateTime.now());

          final date = await stretch(
            tester,
            today,
            from: 10 * 60 + 5,
            to: 11 * 60 + 40,
            kind: PointerDeviceKind.mouse,
          );
          expect(date.day, today);
          expect(date.time, 10 * 60);
          expect(date.duration, const Duration(minutes: 105));
        });

        testWidgets('dragged up, from where it was let go to the end of the '
            'quarter pressed', (tester) async {
          await start(tester, usedBefore: true);
          await threeDay(tester);
          final today = Day.of(DateTime.now());

          final date = await stretch(
            tester,
            today,
            from: 12 * 60 + 5,
            to: 10 * 60 + 50,
            kind: PointerDeviceKind.mouse,
          );
          expect(date.time, 10 * 60 + 45);
          expect(date.duration, const Duration(minutes: 90));
        });

        testWidgets('a finger held, then dragged, does the same', (
          tester,
        ) async {
          await start(tester, usedBefore: true);
          await threeDay(tester);
          final today = Day.of(DateTime.now());

          final date = await stretch(
            tester,
            today,
            from: 10 * 60 + 5,
            to: 10 * 60 + 50,
          );
          expect(date.time, 10 * 60);
          expect(date.duration, const Duration(minutes: 60));
        });

        testWidgets('while dragged, the stretch shows with its times', (
          tester,
        ) async {
          await start(tester, usedBefore: true);
          await threeDay(tester);
          final top = tester.getTopLeft(
            find.byKey(HourGrid.columnKey(Day.of(DateTime.now()))),
          );
          final mouse = await tester.startGesture(
            top + const Offset(20, 10 * 60 + 5),
            kind: PointerDeviceKind.mouse,
          );
          await mouse.moveTo(top + const Offset(20, 10 * 60 + 40));
          await tester.pump();
          await mouse.moveTo(top + const Offset(20, 11 * 60 + 10));
          await tester.pump();

          expect(find.text('10:00 – 11:15'), findsOneWidget);
          await mouse.up();
          await tester.pumpAndSettle();
        });

        testWidgets('a scroll of the day by a finger chooses nothing', (
          tester,
        ) async {
          await start(tester, usedBefore: true);
          await threeDay(tester);
          final at = tester.getCenter(find.byType(HourGrid));
          await tester.dragFrom(at, const Offset(0, -200));
          await tester.pumpAndSettle();

          expect(find.byKey(quickAddTitleKey), findsNothing);
        });
      });

      testWidgets("a finger's tap adds a task at that quarter hour too", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await threeDay(tester);
        final today = Day.of(DateTime.now());
        final column = find.byKey(HourGrid.columnKey(today));
        await tester.tapAt(
          tester.getTopLeft(column) + const Offset(20, 14 * 60 + 35),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(quickAddTitleKey), 'Call');
        await tester.pump();
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();

        final date = (await tester.runAsync(
          () => tasks().all(),
        ))!.single.content!.date!;
        expect(date.time, 14 * 60 + 30);
      });

      testWidgets('a tap that stops the day scrolling adds nothing', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await threeDay(tester);
        final column = find.byKey(
          HourGrid.columnKey(Day.of(DateTime.now())),
        );
        final at = tester.getCenter(find.byType(HourGrid));
        await tester.flingFrom(at, const Offset(0, -300), 2000);
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.binding.hasScheduledFrame, isTrue);
        await tester.tapAt(at);
        await tester.pumpAndSettle();

        expect(column, findsOneWidget);
        expect(find.byKey(quickAddTitleKey), findsNothing);
      });

      testWidgets('a long press on a half hour adds a task there for half an '
          'hour', (tester) async {
        await start(tester, usedBefore: true);
        await threeDay(tester);
        final today = Day.of(DateTime.now());
        final column = find.byKey(HourGrid.columnKey(today));
        // 10:00 is 600 logical pixels down the day.
        await tester.longPressAt(
          tester.getTopLeft(column) + const Offset(20, 10 * 60 + 10),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(quickAddTitleKey), 'Call');
        await tester.pump();
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();

        final stored = await tester.runAsync(() => tasks().all());
        final date = stored!.single.content!.date!;
        expect(date.day, today);
        expect(date.time, 10 * 60);
        expect(date.duration, const Duration(minutes: 30));
      });

      group('a block held and dragged', () {
        /// Holds [from], moves to [to] in steps and lets go.
        Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
          final gesture = await tester.startGesture(from);
          await tester.pump(
            kLongPressTimeout + const Duration(milliseconds: 50),
          );
          for (var step = 1; step <= 10; step++) {
            await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
            await tester.pump();
          }
          await gesture.up();
          await tester.pumpAndSettle();
        }

        /// Tomorrow's 9:00 dentist, an hour long, weekly, in the 3-day grid;
        /// its ID.
        Future<String> dentist(WidgetTester tester) async {
          final today = Day.of(DateTime.now());
          await start(tester, usedBefore: true);
          await seed(
            tester,
            TaskContent(
              title: 'Dentist',
              projectId: inbox(),
              date: TaskDate(
                today.plus(1),
                time: 9 * 60,
                duration: const Duration(hours: 1),
                repeat: const Repeat(RepeatUnit.week),
              ),
            ),
          );
          await threeDay(tester);
          final stored = await tester.runAsync(() => tasks().all());
          return stored!.single.id;
        }

        Future<TaskDate> dateOf(WidgetTester tester) async {
          final stored = await tester.runAsync(() => tasks().all());
          return stored!.single.content!.date!;
        }

        testWidgets('onto another day and hour moves its task there, its '
            'duration and recurrence kept, the place under the pointer '
            'snapping to a quarter hour; which can be undone', (tester) async {
          final id = await dentist(tester);
          final today = Day.of(DateTime.now());
          final block = find.byKey(HourGrid.blockKey(id, today.plus(1)));
          await tester.ensureVisible(block);
          await tester.pumpAndSettle();
          // Held 20 minutes below its top, dropped where 14:27 is under the
          // pointer: its top at 14:07, which snaps to 14:00.
          final from = tester.getTopLeft(block) + const Offset(10, 20);
          final column = tester.getTopLeft(
            find.byKey(HourGrid.columnKey(today)),
          );
          await drag(tester, from, column + const Offset(20, 14 * 60 + 27));

          expect(
            find.byKey(quickAddTitleKey),
            findsNothing,
            reason: 'the hold a drag, not a new task',
          );
          final moved = await dateOf(tester);
          expect(moved.day, today);
          expect(moved.time, 14 * 60);
          expect(moved.duration, const Duration(hours: 1));
          expect(moved.repeat, const Repeat(RepeatUnit.week));
          expect(find.byKey(HourGrid.blockKey(id, today)), findsOneWidget);

          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();
          final back = await dateOf(tester);
          expect(back.day, today.plus(1));
          expect(back.time, 9 * 60);
        });

        testWidgets('onto a day’s All day takes its time away', (tester) async {
          final id = await dentist(tester);
          final today = Day.of(DateTime.now());
          final block = find.byKey(HourGrid.blockKey(id, today.plus(1)));
          await tester.ensureVisible(block);
          await tester.pumpAndSettle();
          final from = tester.getTopLeft(block) + const Offset(10, 20);
          final allDay = tester.getCenter(
            find.byKey(HourGrid.allDayKey(today.plus(2))),
          );
          await drag(tester, from, allDay);

          final moved = await dateOf(tester);
          expect(moved.day, today.plus(2));
          expect(moved.time, isNull);
          expect(moved.duration, isNull);
          expect(moved.repeat, const Repeat(RepeatUnit.week));
        });

        testWidgets('a later time of a repeating task stays where it is', (
          tester,
        ) async {
          final id = await dentist(tester);
          await tester.tap(find.byTooltip('Display'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.widgetWithText(SwitchListTile, 'Future occurrences'),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(FilledButton, 'Done'));
          await tester.pumpAndSettle();
          // Today's grid shows tomorrow and the day after; the next time is
          // a week on.
          await tester.tap(find.byTooltip('Later days'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Later days'));
          await tester.pumpAndSettle();
          final today = Day.of(DateTime.now());
          final later = find.byKey(HourGrid.blockKey(id, today.plus(8)));
          await tester.ensureVisible(later);
          await tester.pumpAndSettle();
          final column = tester.getTopLeft(
            find.byKey(HourGrid.columnKey(today.plus(6))),
          );
          await drag(
            tester,
            tester.getTopLeft(later) + const Offset(10, 20),
            column + const Offset(20, 14 * 60),
          );

          final date = await dateOf(tester);
          expect(date.day, today.plus(1));
          expect(date.time, 9 * 60);
        });
      });

      testWidgets('its filters keep the agenda to what they ask for; Reset '
          'all puts it back', (tester) async {
        await start(tester, usedBefore: true);
        final today = Day.of(DateTime.now());
        for (final (title, priority) in [
          ('Urgent', Priority.p1),
          ('Someday', Priority.none),
        ]) {
          await seed(
            tester,
            TaskContent(
              title: title,
              projectId: inbox(),
              priority: priority,
              date: TaskDate(today),
            ),
          );
        }
        await goTab(tester, 'Upcoming');
        expect(find.text('Someday'), findsOneWidget);

        await display(tester);
        // Below the layouts' pictures: scrolled to on a phone.
        await tester.ensureVisible(find.widgetWithText(ListTile, 'Priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(CheckboxListTile, 'Priority 1'));
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        await done(tester);
        expect(find.text('Urgent'), findsOneWidget);
        expect(find.text('Someday'), findsNothing);

        await display(tester);
        await tester.tap(find.text('Reset all'));
        await tester.pumpAndSettle();
        await done(tester);
        expect(find.text('Someday'), findsOneWidget);
      });
    });

    group("Today's Calendar and Plan (D30, as Todoist's desktop Today)", () {
      final today = Day.of(DateTime.now());

      /// Picks Today's Calendar layout in its Display.
      Future<void> calendar(WidgetTester tester) async {
        await tester.tap(find.byTooltip('Display'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Calendar'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Done'));
        await tester.pumpAndSettle();
      }

      testWidgets('its + is not dragged, the hours taking a tap '
          "instead (the developer's review, 10 Nov 2026); a tap opens quick "
          'add', (tester) async {
        await start(tester, usedBefore: true);
        await calendar(tester);
        final button = tester.getCenter(find.byType(AddTaskButton));
        final gesture = await tester.startGesture(button);
        for (var step = 1; step <= 5; step++) {
          await gesture.moveTo(button - Offset(0, 40.0 * step));
          await tester.pump();
        }
        expect(find.byKey(AddTaskButton.cancelKey), findsNothing);
        await gesture.up();
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AddTaskButton));
        await tester.pumpAndSettle();
        expect(find.byKey(quickAddTitleKey), findsOneWidget);
      });

      /// Scrolls the day so that [hour] is at the top of its hours.
      Future<void> showHour(WidgetTester tester, int hour) async {
        tester
            .state<ScrollableState>(
              find.descendant(
                of: find.byKey(HourGrid.hoursKey),
                matching: find.byType(Scrollable),
              ),
            )
            .position
            .jumpTo(hour * 60.0);
        await tester.pumpAndSettle();
      }

      /// Holds [from], moves to [to] in steps and lets go.
      Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
        final gesture = await tester.startGesture(from);
        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        for (var step = 1; step <= 10; step++) {
          await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }

      /// Where [minutes] after midnight is on today's column, a little in.
      Offset at(WidgetTester tester, int minutes) =>
          tester.getTopLeft(find.byKey(HourGrid.columnKey(today))) +
          Offset(20, minutes.toDouble());

      Future<String> idOf(WidgetTester tester, String title) async =>
          (await tester.runAsync(
            () => tasks().all(),
          ))!.singleWhere((t) => t.content?.title == title).id;

      Future<TaskDate?> dateOf(WidgetTester tester, String title) async =>
          (await tester.runAsync(
            () => tasks().all(),
          ))!.singleWhere((t) => t.content?.title == title).content!.date;

      Finder inPlan(String text) => find.descendant(
        of: find.byType(PlanPanel),
        matching: find.text(text),
      );

      /// A wide window, where the Plan stands beside the day.
      void wide(WidgetTester tester) =>
          tester.view.physicalSize = const Size(1000, 900);

      testWidgets("Today's Display lays it out as a list or a calendar; the "
          "calendar is today's hours, a timed task a block at its hour as "
          'long as it lasts, one without a time All day, a line at the time '
          'now; kept in the settings, sealed', (tester) async {
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(
            title: 'Dentist',
            projectId: inbox(),
            date: TaskDate(
              today,
              time: 9 * 60,
              duration: const Duration(hours: 1),
            ),
          ),
        );
        await seed(
          tester,
          TaskContent(title: 'Shop', projectId: inbox(), date: TaskDate(today)),
        );
        await seed(
          tester,
          TaskContent(
            title: 'Late',
            projectId: inbox(),
            date: TaskDate(today.plus(-1)),
          ),
        );
        await tester.tap(find.byTooltip('Display'));
        await tester.pumpAndSettle();
        expect(find.text('List'), findsOneWidget);
        expect(find.text('Board'), findsNothing, reason: 'no board of a day');
        expect(
          find.text('Completed tasks'),
          findsNothing,
          reason: 'its layout alone',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Done'));
        await tester.pumpAndSettle();
        await calendar(tester);

        expect(find.byType(HourGrid), findsOneWidget);
        expect(find.byKey(HourGrid.columnKey(today)), findsOneWidget);
        expect(find.byKey(HourGrid.columnKey(today.plus(1))), findsNothing);
        await showHour(tester, 8);
        final dentist = find.byKey(
          HourGrid.blockKey(await idOf(tester, 'Dentist'), today),
        );
        final column = find.byKey(HourGrid.columnKey(today));
        expect(
          tester.getTopLeft(dentist).dy - tester.getTopLeft(column).dy,
          closeTo(9 * 60, 2),
        );
        expect(tester.getSize(dentist).height, closeTo(58, 1));
        expect(
          find.descendant(
            of: find.byKey(HourGrid.allDayKey(today)),
            matching: find.text('Shop'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(HourGrid),
            matching: find.text('Late'),
          ),
          findsNothing,
          reason: 'what is overdue waits in the Plan',
        );
        expect(find.byKey(HourGrid.nowKey), findsOneWidget);
        final settings = await tester.runAsync(
          () => SettingsRepository.sealed(settingsRows, keys).read(),
        );
        expect(settings!.today.layout, TodayLayout.calendar);
        expect(settingsRows.byId.values.single.keyId, isNotNull);
      });

      testWidgets('a block of the day dragged to 15:00 moves it there, its '
          'duration kept', (tester) async {
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(
            title: 'Dentist',
            projectId: inbox(),
            date: TaskDate(
              today,
              time: 9 * 60,
              duration: const Duration(hours: 1),
            ),
          ),
        );
        await calendar(tester);
        await showHour(tester, 8);
        final block = find.byKey(
          HourGrid.blockKey(await idOf(tester, 'Dentist'), today),
        );
        // Held 20 minutes below its top, its top dropped at 15:00.
        await drag(
          tester,
          tester.getTopLeft(block) + const Offset(10, 20),
          at(tester, 15 * 60 + 20),
        );

        final moved = (await dateOf(tester, 'Dentist'))!;
        expect(moved.day, today);
        expect(moved.time, 15 * 60);
        expect(moved.duration, const Duration(hours: 1));
      });

      group('beside the day on a wide window', () {
        /// Life, Home under it, and Work.
        Future<Map<String, String>> seedProjects(WidgetTester tester) async {
          final ids = await tester.runAsync(() async {
            final projects = ProjectRepository.sealed(projectRows, keys);
            final life = await projects.save(
              const ProjectContent(name: 'Life', position: 1),
            );
            final home = await projects.save(
              ProjectContent(name: 'Home', position: 2, parentId: life),
            );
            final work = await projects.save(
              const ProjectContent(name: 'Work', position: 3),
            );
            return {'Life': life, 'Home': home, 'Work': work};
          });
          projectRows.bringRemoteChanges();
          await tester.pumpAndSettle();
          return ids!;
        }

        testWidgets('the Plan holds Overdue with Reschedule, To plan and '
            'Time-blocked, each counted and folding; All projects narrows '
            'it to the projects ticked, searched by name, a sub-project '
            "under its parent's name; Plan hides it, remembered", (
          tester,
        ) async {
          await start(tester, usedBefore: true);
          wide(tester);
          await tester.pumpAndSettle();
          final projects = await seedProjects(tester);
          await seed(
            tester,
            TaskContent(
              title: 'Late',
              projectId: inbox(),
              date: TaskDate(today.plus(-1)),
            ),
          );
          await seed(
            tester,
            TaskContent(
              title: 'Shop',
              projectId: projects['Home']!,
              date: TaskDate(today),
            ),
          );
          await seed(
            tester,
            TaskContent(
              title: 'Dentist',
              projectId: inbox(),
              date: TaskDate(today, time: 9 * 60),
            ),
          );
          await seed(
            tester,
            TaskContent(
              title: 'Gym',
              projectId: projects['Home']!,
              date: TaskDate(today, time: 18 * 60),
            ),
          );
          await calendar(tester);

          expect(find.byType(PlanPanel), findsOneWidget, reason: 'open');
          expect(find.text('Plan: 4'), findsOneWidget);
          Finder heading(String group) => find
              .ancestor(of: inPlan(group), matching: find.byType(Row))
              .first;
          for (final (group, count) in [
            ('Overdue', '1'),
            ('To plan', '1'),
            ('Time-blocked', '2'),
          ]) {
            expect(
              find.descendant(of: heading(group), matching: find.text(count)),
              findsOneWidget,
              reason: group,
            );
          }
          expect(
            find.descendant(
              of: heading('Overdue'),
              matching: find.text('Reschedule'),
            ),
            findsOneWidget,
          );
          for (final title in ['Late', 'Shop', 'Dentist', 'Gym']) {
            expect(inPlan(title), findsOneWidget, reason: title);
          }
          await tester.tap(find.byTooltip('Hide Time-blocked'));
          await tester.pumpAndSettle();
          expect(inPlan('Dentist'), findsNothing);
          await tester.tap(find.byTooltip('Show Time-blocked'));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(PlanPanel.projectsKey));
          await tester.pumpAndSettle();
          expect(find.text('Filter by project'), findsWidgets);
          expect(
            find.descendant(
              of: find.widgetWithText(CheckboxListTile, 'Home'),
              matching: find.text('Life'),
            ),
            findsOneWidget,
            reason: "a sub-project under its parent's name",
          );
          await tester.enterText(find.byType(TextField).last, 'wor');
          await tester.pumpAndSettle();
          expect(find.widgetWithText(CheckboxListTile, 'Home'), findsNothing);
          expect(find.widgetWithText(CheckboxListTile, 'Work'), findsOneWidget);
          await tester.enterText(find.byType(TextField).last, '');
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(CheckboxListTile, 'Home'));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(FilledButton, 'Done'));
          await tester.pumpAndSettle();

          expect(inPlan('Shop'), findsOneWidget);
          expect(inPlan('Gym'), findsOneWidget);
          expect(inPlan('Late'), findsNothing);
          expect(inPlan('Dentist'), findsNothing);
          expect(find.text('Plan: 2'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(PlanPanel.projectsKey),
              matching: find.text('Home'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byType(HourGrid),
              matching: find.text('Dentist'),
            ),
            findsOneWidget,
            reason: 'the filter is the Plan’s, the day shows all',
          );

          await tester.tap(find.byKey(TodayTab.planKey));
          await tester.pumpAndSettle();
          expect(find.byType(PlanPanel), findsNothing);
          final settings = await tester.runAsync(
            () => SettingsRepository.sealed(settingsRows, keys).read(),
          );
          expect(settings!.today.plan, isFalse);
        });

        testWidgets('a row of the Plan dropped on 14:00 is planned then, '
            'today; a block dropped on the Plan loses its time, staying '
            'today; either can be undone', (tester) async {
          await start(tester, usedBefore: true);
          wide(tester);
          await tester.pumpAndSettle();
          await seed(
            tester,
            TaskContent(
              title: 'Late',
              projectId: inbox(),
              date: TaskDate(today.plus(-2)),
            ),
          );
          await calendar(tester);
          await showHour(tester, 13);

          await drag(
            tester,
            tester.getCenter(inPlan('Late')),
            at(tester, 14 * 60 + 5),
          );
          final planned = (await dateOf(tester, 'Late'))!;
          expect(planned.day, today);
          expect(planned.time, 14 * 60);
          expect(planned.duration, isNull);
          expect(find.text('Undo'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(HourGrid),
              matching: find.text('Late'),
            ),
            findsOneWidget,
          );
          final block = find.byKey(
            HourGrid.blockKey(await idOf(tester, 'Late'), today),
          );
          await drag(
            tester,
            tester.getTopLeft(block) + const Offset(10, 10),
            tester.getCenter(find.byKey(PlanPanel.dropKey)),
          );
          final unplanned = (await dateOf(tester, 'Late'))!;
          expect(unplanned.day, today);
          expect(unplanned.time, isNull);
          expect(
            find.descendant(
              of: find.byType(PlanPanel),
              matching: find.text('To plan'),
            ),
            findsOneWidget,
          );
          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();
          expect((await dateOf(tester, 'Late'))!.time, 14 * 60);
        });

        testWidgets('nothing done nor a later time of a repeating task is '
            "offered to plan, and a Plan's row dropped back on the Plan "
            'changes nothing', (tester) async {
          await start(tester, usedBefore: true);
          wide(tester);
          await tester.pumpAndSettle();
          await seed(
            tester,
            TaskContent(
              title: 'Done',
              projectId: inbox(),
              date: TaskDate(today, time: 10 * 60),
              completedAt: DateTime.now(),
            ),
          );
          await seed(
            tester,
            TaskContent(
              title: 'Water plants',
              projectId: inbox(),
              date: TaskDate(
                today.plus(-1),
                time: 8 * 60,
                repeat: const Repeat(RepeatUnit.day),
              ),
            ),
          );
          await calendar(tester);

          expect(find.text('Done'), findsNothing);
          expect(inPlan('Water plants'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(HourGrid),
              matching: find.text('Water plants'),
            ),
            findsNothing,
            reason: 'its later times are no tasks of their own to plan',
          );
          await drag(
            tester,
            tester.getCenter(inPlan('Water plants')),
            tester.getCenter(inPlan('Water plants')) + const Offset(0, 40),
          );
          final date = (await dateOf(tester, 'Water plants'))!;
          expect(date.day, today.plus(-1));
          expect(date.time, 8 * 60);
        });
      });

      testWidgets('on a phone, Plan stands before search, pointing down where '
          'it opens; open, the navigation bar steps aside until it is '
          'closed or back is pressed, its projects and close button at its '
          "end (the developer's review, 7 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        // A wide phone, room to spare beside the heading's projects.
        tester.view.physicalSize = const Size(560, 900);
        await calendar(tester);
        final plan = find.byKey(TodayTab.planKey);
        final search = tester.getTopLeft(find.byTooltip('Search')).dx;
        expect(tester.getTopRight(plan).dx, lessThanOrEqualTo(search));
        expect(
          search,
          lessThan(tester.getTopLeft(find.byTooltip('Display')).dx),
        );
        expect(
          find.descendant(
            of: plan,
            matching: find.byIcon(LucideIcons.panelBottomOpen),
          ),
          findsOneWidget,
        );
        expect(find.byType(NavigationBar), findsOneWidget);

        await tester.tap(plan);
        await tester.pumpAndSettle();
        final sheet = find.byKey(TodayTab.planSheetKey);
        expect(sheet, findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(
          find.descendant(
            of: plan,
            matching: find.byIcon(LucideIcons.panelBottomClose),
          ),
          findsOneWidget,
        );
        expect(
          tester.getBottomLeft(sheet).dy,
          900,
          reason: 'down to the foot, no bar below it',
        );

        final close = find.ancestor(
          of: find.descendant(
            of: sheet,
            matching: find.byTooltip('Hide the Plan'),
          ),
          matching: find.byType(IconButton),
        );
        expect(tester.getTopRight(close).dx, tester.getTopRight(sheet).dx - 4);
        expect(
          tester.getTopRight(find.byKey(PlanPanel.projectsKey)).dx,
          moreOrLessEquals(tester.getTopLeft(close).dx, epsilon: 1),
        );

        await tester.tap(close);
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(find.byType(NavigationBar), findsOneWidget);

        await tester.tap(plan);
        await tester.pumpAndSettle();
        expect(find.byType(NavigationBar), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byKey(TodayTab.planKey), findsOneWidget, reason: 'stays');
      });

      testWidgets('on a phone, Plan opens a sheet over the day; a row held '
          'there lowers it out of the way and dropped on 14:00 is planned '
          'then', (tester) async {
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(title: 'Shop', projectId: inbox(), date: TaskDate(today)),
        );
        await calendar(tester);
        expect(find.byType(PlanPanel), findsNothing, reason: 'until asked');
        await showHour(tester, 13);
        await tester.tap(find.byKey(TodayTab.planKey));
        await tester.pumpAndSettle();
        final sheet = find.byKey(TodayTab.planSheetKey);
        expect(sheet, findsOneWidget);
        expect(inPlan('To plan'), findsOneWidget);
        final up = tester.getTopLeft(sheet).dy;

        final from = tester.getCenter(inPlan('Shop'));
        final gesture = await tester.startGesture(from);
        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        await gesture.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.getTopLeft(sheet).dy,
          greaterThan(up + 100),
          reason: 'lowered out of the way',
        );
        final to = at(tester, 14 * 60 + 5);
        for (var step = 1; step <= 10; step++) {
          await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();

        final planned = (await dateOf(tester, 'Shop'))!;
        expect(planned.day, today);
        expect(planned.time, 14 * 60);
        expect(tester.getTopLeft(sheet).dy, closeTo(up, 1), reason: 'back');
      });
    });

    group('quick add reads what is typed (D15)', () {
      Future<void> open(WidgetTester tester, String text) async {
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();
        // Its buttons from the start, as Todoist's bar above the keyboard
        // (the developer's review, 3 Nov 2026).
        expect(find.byTooltip('Priority'), findsOneWidget);
        await tester.enterText(find.byKey(quickAddTitleKey), text);
        await tester.pumpAndSettle();
      }

      Future<void> add(WidgetTester tester) async {
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();
      }

      testWidgets('swiped down with something typed, quick add asks before '
          "discarding it; empty, it just goes (the developer's, 1 Dec "
          '2026)', (tester) async {
        await start(tester, usedBefore: true);
        await open(tester, 'Buy milk');
        Future<void> swipeDown() async {
          // From its top edge, clear of the add button over its middle.
          await tester.flingFrom(
            tester.getTopLeft(find.byType(QuickAddBar)) + const Offset(60, 4),
            const Offset(0, 300),
            1500,
          );
          await tester.pumpAndSettle();
        }

        await swipeDown();
        expect(find.text('Discard this task?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Buy milk'), findsOneWidget);

        await swipeDown();
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(QuickAddBar), findsNothing);
        expect(find.text('Buy milk'), findsNothing);

        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();
        await swipeDown();
        expect(find.text('Discard this task?'), findsNothing);
        expect(find.byType(QuickAddBar), findsNothing);
      });

      testWidgets('the add button stays where it is as the tasks scroll, on '
          "every tab, their lists ending with room for it (the developer's, "
          '19 Dec 2026)', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(() async {
          for (var index = 0; index < 30; index++) {
            await tasks().add(
              TaskContent(
                title: 'Task $index',
                projectId: inbox(),
                position: index.toDouble(),
                date: TaskDate(Day.of(DateTime.now())),
              ),
            );
          }
        });
        taskRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        final button = find.byType(AddTaskButton);
        for (final tab in ['Inbox', 'Today', 'Upcoming']) {
          await goTab(tester, tab);
          final at = tester.getTopLeft(button);

          for (var i = 0; i < 6; i++) {
            // from the screen's middle, whatever row is there
            await tester.dragFrom(
              tester.view.physicalSize.center(Offset.zero) /
                  tester.view.devicePixelRatio,
              const Offset(0, -600),
            );
            await tester.pumpAndSettle();
          }
          expect(tester.getTopLeft(button), at, reason: tab);
          expect(
            tester.getBottomLeft(find.text('Task 29')).dy,
            lessThanOrEqualTo(tester.getTopLeft(button).dy),
            reason: tab,
          );
        }
      });

      testWidgets('behind the bar and the keyboard the tasks stay still, on '
          "every tab and under a task's sheet (the developer's review, 7 "
          "Nov 2026: they jumped up by the keyboard's height)", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(
            title: 'Call mum',
            projectId: inbox(),
            date: TaskDate(Day.of(DateTime.now())),
          ),
        );
        addTearDown(tester.view.resetViewInsets);
        for (final tab in ['Inbox', 'Today', 'Upcoming']) {
          await goTab(tester, tab);
          final before = tester.getRect(find.text('Call mum'));
          final button = find.byType(AddTaskButton);
          final under = tester.getRect(button);

          await tester.tap(find.byTooltip('Add task'));
          await tester.pumpAndSettle();
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pumpAndSettle();
          expect(find.byType(QuickAddBar), findsOneWidget);
          expect(tester.getRect(find.text('Call mum')), before, reason: tab);
          expect(tester.getRect(button), under, reason: tab);

          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          await tester.tapAt(const Offset(20, 20));
          await tester.pumpAndSettle();
        }

        // A sub-task added from the task's sheet: the sheet stays too.
        await goTab(tester, 'Inbox');
        await tester.tap(find.text('Call mum'));
        await tester.pumpAndSettle();
        final bar = tester.getRect(find.byKey(AddCommentBar.barKey));
        await tester.ensureVisible(find.text('Add sub-task'));
        await tester.pumpAndSettle();
        final add = tester.getRect(find.text('Add sub-task'));
        await tester.tap(find.text('Add sub-task'));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(find.byType(QuickAddBar), findsOneWidget);
        expect(tester.getRect(find.byKey(AddCommentBar.barKey)), bar);
        expect(tester.getRect(find.text('Add sub-task')), add);
      });

      testWidgets("a small bar docked just above the keyboard, as Todoist's, "
          'the list still in view above it', (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await seed(tester, TaskContent(title: 'Call mum', projectId: inbox()));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);

        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();

        final bar = tester.getRect(find.byType(QuickAddBar));
        expect(bar.bottom, lessThanOrEqualTo(900 - 300), reason: 'above it');
        expect(bar.bottom, greaterThan(900 - 300 - 24), reason: 'just above');
        expect(bar.height, lessThan(200), reason: 'small');
        expect(
          tester.getRect(find.text('Call mum')).bottom,
          lessThan(bar.top),
          reason: 'the list in view',
        );
        expect(find.text('Add task'), findsNothing, reason: 'no title bar');
        expect(
          find.descendant(
            of: find.byType(QuickAddBar),
            matching: find.text('Task name'),
          ),
          findsOneWidget,
          reason: "its hint, as Todoist's (the developer's review, 4 Nov 2026)",
        );
      });

      testWidgets('typed tokens set the task, shown on its chips, a label '
          'unknown made', (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await open(tester, 'Buy milk tomorrow 6pm p1 @Garden');

        expect(
          find.widgetWithText(QuickAddButton, 'Priority 1'),
          findsOneWidget,
        );
        expect(find.widgetWithText(QuickAddButton, '1 label'), findsOneWidget);
        await add(tester);

        final stored = await tester.runAsync(() => tasks().all());
        final content = stored!.single.content!;
        expect(content.title, 'Buy milk');
        expect(
          content.date,
          TaskDate(Day.of(DateTime.now()).plus(1), time: 18 * 60),
        );
        expect(content.priority, Priority.p1);
        final labels = await tester.runAsync(
          () => LabelRepository.sealed(labelRows, keys).all(),
        );
        expect(labels!.single.content?.name, 'Garden');
        expect(content.labelIds, [labels.single.id]);
      });

      testWidgets('# and @ suggest projects and labels as they are typed; '
          'one tapped completes the name', (tester) async {
        await start(tester, usedBefore: true);
        final shopping = await tester.runAsync(
          () => ProjectRepository.sealed(
            projectRows,
            keys,
          ).save(const ProjectContent(name: 'Shopping', position: 1)),
        );
        projectRows.bringRemoteChanges();
        final errand = await tester.runAsync(
          () => LabelRepository.sealed(
            labelRows,
            keys,
          ).add(const LabelContent(name: 'errand')),
        );
        labelRows.bringRemoteChanges();
        await goTab(tester, 'Inbox');
        await open(tester, 'Buy milk #sho');

        final suggestion = find.widgetWithText(ListTile, 'Shopping');
        expect(suggestion, findsOneWidget);
        await tester.tap(suggestion);
        await tester.pumpAndSettle();
        final title = tester
            .widget<TextField>(find.byKey(quickAddTitleKey))
            .controller!;
        expect(title.text, 'Buy milk #Shopping ');
        expect(suggestion, findsNothing, reason: 'done with');

        await tester.enterText(
          find.byKey(quickAddTitleKey),
          '${title.text}@er',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'errand'));
        await tester.pumpAndSettle();
        await add(tester);

        final stored = await tester.runAsync(() => tasks().all());
        final content = stored!.single.content!;
        expect(content.title, 'Buy milk');
        expect(content.projectId, shopping);
        expect(content.labelIds, [errand]);
      });

      testWidgets('every label matching is suggested, the list scrolling '
          "where they don't fit (the developer's, 16 Nov 2026); no hint "
          'under the title', (tester) async {
        await start(tester, usedBefore: true);
        for (var index = 1; index <= 8; index++) {
          await tester.runAsync(
            () => LabelRepository.sealed(
              labelRows,
              keys,
            ).add(LabelContent(name: 'errand $index')),
          );
        }
        labelRows.bringRemoteChanges();
        await goTab(tester, 'Inbox');
        await open(tester, 'Buy milk @err');

        final suggestions = find.byKey(quickAddSuggestionsKey);
        final last = find.descendant(
          of: suggestions,
          matching: find.widgetWithText(ListTile, 'errand 8'),
        );
        expect(
          tester.getSize(suggestions).height,
          lessThanOrEqualTo(240),
          reason: 'about five rows shown, not eight',
        );
        await tester.scrollUntilVisible(
          last,
          50,
          scrollable: find.descendant(
            of: suggestions,
            matching: find.byType(Scrollable),
          ),
        );
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        await tester.tap(last);
        await tester.pumpAndSettle();
        final title = tester
            .widget<TextField>(find.byKey(quickAddTitleKey))
            .controller!;
        expect(title.text, 'Buy milk @errand 8 ');
        expect(find.textContaining('keep it as text'), findsNothing);
      });

      group('+location (D32)', () {
        const edeka = TaskLocation(
          name: 'EDEKA',
          lat: 47.55,
          lon: 9.70,
          address: 'Aeschach, Lindau',
        );

        /// A task at [edeka], so that it is a recent place.
        Future<void> doneBefore(WidgetTester tester) async {
          await tester.runAsync(() async {
            final inbox = await ProjectRepository.sealed(
              projectRows,
              keys,
            ).ensureInbox();
            await tasks().add(
              TaskContent(
                title: 'Before',
                projectId: inbox,
                locations: const [edeka],
              ),
            );
          });
          taskRows.bringRemoteChanges();
          await tester.pumpAndSettle();
        }

        testWidgets('a recent place is offered; tapped, it goes with the '
            'task, its word out of the title', (tester) async {
          await start(tester, usedBefore: true);
          await doneBefore(tester);
          await goTab(tester, 'Inbox');
          expect(find.textContaining('EDEKA'), findsOneWidget, reason: 'row');
          await open(tester, 'Shop +ede');

          await tester.tap(
            find.descendant(
              of: find.byKey(quickAddSuggestionsKey),
              matching: find.text('EDEKA'),
            ),
          );
          await tester.pumpAndSettle();
          await add(tester);

          final stored = await tester.runAsync(() => tasks().all());
          final added = stored!.singleWhere(
            (task) => task.content!.title == 'Shop',
          );
          expect(added.content!.locations, [edeka]);
        });

        testWidgets('Backspace after it keeps it as text', (tester) async {
          await start(tester, usedBefore: true);
          await doneBefore(tester);
          await goTab(tester, 'Inbox');
          await open(tester, 'Shop +EDEKA');
          final title = tester
              .widget<TextField>(find.byKey(quickAddTitleKey))
              .controller!;
          expect(find.byTooltip('Location'), findsOneWidget);

          await tester.enterText(find.byKey(quickAddTitleKey), 'Shop +EDEK');
          await tester.pumpAndSettle();
          expect(title.text, 'Shop +EDEKA', reason: 'kept, not deleted');
          expect(find.byTooltip('Location'), findsNothing);
          await add(tester);

          final stored = await tester.runAsync(() => tasks().all());
          final added = stored!.singleWhere(
            (task) => task.content!.title == 'Shop +EDEKA',
          );
          expect(added.content!.locations, isEmpty);
        });

        testWidgets('a place not named before opens the search, which says '
            'where there is none', (tester) async {
          await start(tester, usedBefore: true);
          await goTab(tester, 'Inbox');
          await open(tester, 'Shop +Lindau EDEKA');

          await tester.tap(
            find.widgetWithText(ListTile, 'Search for “Lindau EDEKA”'),
          );
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byKey(locationMapKey), findsOneWidget);
          expect(
            find.textContaining("Search isn't available"),
            findsOneWidget,
          );
        });

        testWidgets('a sum is no place', (tester) async {
          await start(tester, usedBefore: true);
          await goTab(tester, 'Inbox');
          await open(tester, '2 + 2');
          expect(find.byKey(quickAddSuggestionsKey), findsNothing);
        });

        testWidgets("the + menu's Location opens the picker", (tester) async {
          await start(tester, usedBefore: true);
          await goTab(tester, 'Inbox');
          await open(tester, 'Shop');
          await tester.tap(find.byTooltip('More').last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Location'));
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byKey(locationMapKey), findsOneWidget);
        });

        testWidgets("a task's Where shows its places, each with its ⋮", (
          tester,
        ) async {
          await start(tester, usedBefore: true);
          await doneBefore(tester);
          await goTab(tester, 'Inbox');
          await tester.tap(find.text('Before'));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Add location'),
            100,
            scrollable: find.byType(Scrollable).last,
          );
          expect(find.textContaining('Aeschach, Lindau'), findsOneWidget);
          await tester.tap(find.byTooltip('Location'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Remove'));
          await tester.pumpAndSettle();

          final stored = await tester.runAsync(() => tasks().all());
          expect(stored!.single.content!.locations, isEmpty);
        });
      });

      testWidgets('nothing is suggested for a # inside a word, nor where no '
          'name matches', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => ProjectRepository.sealed(
            projectRows,
            keys,
          ).save(const ProjectContent(name: 'Shopping', position: 1)),
        );
        projectRows.bringRemoteChanges();
        await goTab(tester, 'Inbox');

        await open(tester, 'Fix C#sho');
        expect(find.widgetWithText(ListTile, 'Shopping'), findsNothing);
        await tester.enterText(find.byKey(quickAddTitleKey), 'Fix #zz');
        await tester.pumpAndSettle();
        expect(find.byKey(quickAddSuggestionsKey), findsNothing);
      });

      testWidgets('a token tapped stays text', (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        const text = 'Watch Friday';
        await open(tester, text);
        expect(find.textContaining('Friday,'), findsNothing);

        final editable = tester.state<EditableTextState>(
          find.descendant(
            of: find.byKey(quickAddTitleKey),
            matching: find.byType(EditableText),
          ),
        );
        final render = editable.renderEditable;
        final caret = render.getLocalRectForCaret(
          TextPosition(offset: text.indexOf('Friday') + 2),
        );
        await tester.tapAt(render.localToGlobal(caret.center));
        await tester.pumpAndSettle();
        await add(tester);

        final stored = await tester.runAsync(() => tasks().all());
        expect(stored!.single.content?.title, 'Watch Friday');
        expect(stored.single.content?.date, isNull);
      });

      testWidgets('a word tapped stays text there alone: the same word '
          "elsewhere still counts (the developer's, 4 Nov 2026)", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        const text = 'Watch The Daily Show Daily';
        await open(tester, text);

        final editable = tester.state<EditableTextState>(
          find.descendant(
            of: find.byKey(quickAddTitleKey),
            matching: find.byType(EditableText),
          ),
        );
        final render = editable.renderEditable;
        final caret = render.getLocalRectForCaret(
          TextPosition(offset: text.indexOf('Daily') + 2),
        );
        await tester.tapAt(render.localToGlobal(caret.center));
        await tester.pumpAndSettle();
        await add(tester);

        final stored = await tester.runAsync(() => tasks().all());
        final content = stored!.single.content!;
        expect(content.title, 'Watch The Daily Show');
        expect(content.date?.repeat, const Repeat(RepeatUnit.day));
      });

      testWidgets('Backspace right after a highlighted word keeps it as text, '
          "as Todoist's; the next Backspace deletes", (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byKey(quickAddTitleKey));
        TextEditingValue at(String text) => TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        tester.testTextInput.updateEditingValue(at('Call today'));
        await tester.pumpAndSettle();
        final title = tester
            .widget<TextField>(find.byKey(quickAddTitleKey))
            .controller!;

        // As a keyboard sends it: the text without the character before
        // the caret.
        tester.testTextInput.updateEditingValue(at('Call toda'));
        await tester.pumpAndSettle();
        expect(title.value.text, 'Call today', reason: 'nothing deleted');
        expect(
          title.value.selection,
          const TextSelection.collapsed(offset: 10),
        );
        expect(
          find.widgetWithText(QuickAddButton, 'Today'),
          findsNothing,
          reason: 'kept as text',
        );

        tester.testTextInput.updateEditingValue(at('Call toda'));
        await tester.pumpAndSettle();
        expect(title.value.text, 'Call toda');

        tester.testTextInput.updateEditingValue(at('Call today'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(QuickAddButton, 'Today'),
          findsOneWidget,
          reason: 'the word typed anew is a new word, read again',
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pumpAndSettle();
        expect(title.value.text, 'Call today', reason: "a desktop's key too");
        expect(find.widgetWithText(QuickAddButton, 'Today'), findsNothing);
      });

      testWidgets('Backspace right after a label takes it whole, so a '
          "label's every prefix doesn't become a label of its own (the "
          "developer's, 16 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byKey(quickAddTitleKey));
        TextEditingValue at(String text) => TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        tester.testTextInput.updateEditingValue(at('Buy milk @shopping'));
        await tester.pumpAndSettle();
        final title = tester
            .widget<TextField>(find.byKey(quickAddTitleKey))
            .controller!;
        expect(find.widgetWithText(QuickAddButton, '1 label'), findsOneWidget);

        tester.testTextInput.updateEditingValue(at('Buy milk @shoppin'));
        await tester.pumpAndSettle();
        expect(title.value.text, 'Buy milk ');
        expect(
          title.value.selection,
          const TextSelection.collapsed(offset: 9),
        );
        expect(find.widgetWithText(QuickAddButton, '1 label'), findsNothing);

        tester.testTextInput.updateEditingValue(at('Buy milk @shopping'));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pumpAndSettle();
        expect(title.value.text, 'Buy milk ', reason: "a desktop's key too");
        await add(tester);

        final stored = await tester.runAsync(() => tasks().all());
        final content = stored!.single.content!;
        expect(content.title, 'Buy milk');
        expect(content.labelIds, isEmpty);
        expect(
          await tester.runAsync(
            () => LabelRepository.sealed(labelRows, keys).all(),
          ),
          isEmpty,
        );
      });

      group('its last button the microphone while the title is empty, as '
          "Todoist's (D29)", () {
        Future<void> openEmpty(WidgetTester tester) async {
          await start(tester, usedBefore: true);
          await goTab(tester, 'Inbox');
          await tester.tap(find.byTooltip('Add task'));
          await tester.pumpAndSettle();
        }

        testWidgets('the microphone while empty, sending once there is text', (
          tester,
        ) async {
          await openEmpty(tester);
          expect(find.byTooltip('Dictate the task'), findsOneWidget);
          expect(find.byTooltip('Add'), findsNothing);

          await tester.enterText(find.byKey(quickAddTitleKey), 'Call');
          await tester.pumpAndSettle();
          expect(find.byTooltip('Dictate the task'), findsNothing);
          expect(find.byTooltip('Add'), findsOneWidget);
        });

        testWidgets('words said go into the title, read as typed; stopped, '
            'it sends', (tester) async {
          await openEmpty(tester);
          await tester.tap(find.byTooltip('Dictate the task'));
          await tester.pumpAndSettle();
          expect(speech.listening, isTrue);
          expect(speech.languages, ['en-US'], reason: "the app's language");

          speech.say('Buy milk tomorrow');
          await tester.pumpAndSettle();
          final title = tester
              .widget<TextField>(find.byKey(quickAddTitleKey))
              .controller!;
          expect(title.text, 'Buy milk tomorrow');
          expect(find.widgetWithText(QuickAddButton, 'Tomorrow'), findsOne);

          await tester.tap(find.byTooltip('Stop listening'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Add'));
          await tester.pumpAndSettle();

          final stored = await tester.runAsync(() => tasks().all());
          final content = stored!.single.content!;
          expect(content.title, 'Buy milk');
          expect(content.date?.day, Day.of(DateTime.now()).plus(1));
          expect(find.byTooltip('Dictate the task'), findsOneWidget);
        });

        testWidgets('with a voice input app installed, the microphone opens '
            'it, and what it returns becomes the title, read as typed; '
            "cancelled, nothing (Enhydra's ADR 0038, D18)", (tester) async {
          speech.app = true;
          await openEmpty(tester);
          await tester.tap(find.byTooltip('Dictate the task'));
          await tester.pump();
          expect(speech.appOpen, isTrue);
          expect(speech.listening, isFalse, reason: 'nothing else listens');
          expect(speech.prompts, ['Task name']);

          speech.cancel();
          await tester.pumpAndSettle();
          final title = tester
              .widget<TextField>(find.byKey(quickAddTitleKey))
              .controller!;
          expect(title.text, isEmpty);
          expect(find.byTooltip('Dictate the task'), findsOneWidget);

          await tester.tap(find.byTooltip('Dictate the task'));
          await tester.pump();
          speech.answer('Buy milk tomorrow');
          await tester.pumpAndSettle();
          expect(title.text, 'Buy milk tomorrow');
          expect(find.widgetWithText(QuickAddButton, 'Tomorrow'), findsOne);
          expect(find.byTooltip('Add'), findsOneWidget);
          expect(speech.languages, hasLength(2), reason: 'once a tap');
        });

        testWidgets('a device without speech recognition says how to get '
            'one, and the microphone stays a microphone', (tester) async {
          speech.hasRecognizer = false;
          await openEmpty(tester);
          await tester.tap(find.byTooltip('Dictate the task'));
          await tester.pumpAndSettle();

          expect(
            find.textContaining('no speech recognition installed'),
            findsOneWidget,
          );
          expect(find.byTooltip('Stop listening'), findsNothing);
          expect(find.byTooltip('Dictate the task'), findsOneWidget);
        });

        testWidgets('where nothing listens (Linux), the send button alone', (
          tester,
        ) async {
          speech.supported = false;
          await openEmpty(tester);
          expect(find.byTooltip('Dictate the task'), findsNothing);
          expect(find.byTooltip('Add'), findsOneWidget);
        });
      });

      testWidgets('a token is highlighted while the keyboard still composes '
          'it, the composing underline over it (Gboard, Japanese IMEs)', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byKey(quickAddTitleKey));
        const text = 'Pay rent today';
        tester.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
            composing: TextRange(start: 9, end: text.length),
          ),
        );
        await tester.pumpAndSettle();

        final field = find.byKey(quickAddTitleKey);
        final span = tester
            .widget<TextField>(field)
            .controller!
            .buildTextSpan(
              context: tester.element(field),
              withComposing: true,
            );
        final today = span.children!.cast<TextSpan>().singleWhere(
          (child) => child.text == 'today',
        );
        expect(today.style?.backgroundColor, isNotNull, reason: 'highlighted');
        expect(today.style?.decoration, TextDecoration.underline);
        final rest = span.children!.cast<TextSpan>().first;
        expect(rest.text, 'Pay rent ');
        expect(rest.style?.decoration, isNull);
      });

      testWidgets('a chip picked takes its token out of the title; the down '
          'arrow and the + open the description', (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await open(tester, 'Pay tomorrow');

        await tester.tap(find.widgetWithText(QuickAddButton, 'Tomorrow'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Today').last);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(find.byKey(quickAddTitleKey))
              .controller
              ?.text,
          'Pay',
        );
        expect(find.widgetWithText(QuickAddButton, 'Today'), findsOneWidget);

        await tester.tap(find.byKey(quickAddTitleKey));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(NoteComposer, 'Description'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('More').last);
        await tester.pumpAndSettle();
        expect(
          find.text('Description'),
          findsOneWidget,
          reason: 'the field alone: the menu no longer offers it',
        );
      });

      /// Whether the focus is in the description's editor.
      bool describing() =>
          FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<NoteComposer>() !=
          null;

      testWidgets('the down arrow moves the focus into the description '
          "(the developer's review, 9 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await open(tester, 'Pay rent');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(describing(), isTrue);
      });

      testWidgets('Tab moves from the title into the open description '
          "(the developer's review, 9 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await open(tester, 'Pay rent');
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(quickAddTitleKey));
        await tester.pumpAndSettle();
        expect(describing(), isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();

        expect(describing(), isTrue);
      });

      testWidgets('Escape closes quick add and discards what was typed '
          "(the developer's review, 9 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await open(tester, 'Pay rent');

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(find.byKey(quickAddTitleKey), findsNothing);
        final stored = await tester.runAsync(() => tasks().all());
        expect(stored, isEmpty);
      });

      testWidgets('Escape closes the suggestions first, keeping quick add '
          "(the developer's review, 9 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await open(tester, 'Pay rent #');
        expect(find.byKey(quickAddSuggestionsKey), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(find.byKey(quickAddSuggestionsKey), findsNothing);
        expect(find.byKey(quickAddTitleKey), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(quickAddTitleKey))
              .controller
              ?.text,
          'Pay rent #',
        );
      });
    });

    testWidgets("the Inbox's menu deletes its completed tasks once Undo "
        "has gone, and Undo keeps them (the developer's review, 9 Nov 2026)", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      final done = DateTime(2026, 11, 8);
      for (final title in ['Old', 'Older']) {
        await seed(
          tester,
          TaskContent(title: title, projectId: inbox(), completedAt: done),
        );
      }
      await seed(tester, TaskContent(title: 'Open', projectId: inbox()));
      await goTab(tester, 'Inbox');

      Future<void> deleteCompleted() async {
        // Today's menu stays behind the Inbox, out of reach.
        await tester.tap(find.byTooltip('More').hitTestable());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete completed tasks'));
        // The menu closed, so nothing covers the snack bar.
        await tester.pumpAndSettle();
      }

      await deleteCompleted();
      expect(find.text('2 completed tasks deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      // Kept once Undo's time is over.
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(await tester.runAsync(() => tasks().all()), hasLength(3));

      await deleteCompleted();
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      final left = await tester.runAsync(() => tasks().all());
      expect([for (final task in left!) task.content?.title], ['Open']);
    });

    testWidgets("a list's menu offers no Delete completed tasks while it has "
        "none, rather than greying it (the developer's review, 20 Nov "
        '2026)', (tester) async {
      await start(tester, usedBefore: true);
      await seed(tester, TaskContent(title: 'Open', projectId: inbox()));
      await goTab(tester, 'Inbox');

      await tester.tap(find.byTooltip('More').hitTestable());
      await tester.pumpAndSettle();

      expect(find.text('Select tasks'), findsOneWidget);
      expect(find.text('Delete completed tasks'), findsNothing);
    });

    testWidgets('a task added on Today is dated today and shows there with '
        'its project', (tester) async {
      await start(tester, usedBefore: true);

      await quickAdd(tester, 'Call Anna');

      expect(find.text('Call Anna'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Call Anna'),
          matching: find.text('Inbox'),
        ),
        findsOneWidget,
      );
      final stored = await tester.runAsync(() => tasks().all());
      expect(stored!.single.content?.date?.day, Day.of(DateTime.now()));
    });

    for (final width in [918.0, 1400.0]) {
      for (final sidebar in [false, true]) {
        final side = sidebar ? 'open' : 'closed';
        testWidgets('done in a window $width wide, its Undo shows and is '
            "taken (sidebar $side; the developer's review, 17 Nov 2026)", (
          tester,
        ) async {
          await start(tester, usedBefore: true);
          await seed(
            tester,
            TaskContent(title: 'Water plants', projectId: inbox()),
          );
          await goTab(tester, 'Inbox');
          tester.view.physicalSize = Size(width, 900);
          await tester.pumpAndSettle();
          if (sidebar) {
            await tester.tap(find.byTooltip('Open sidebar'));
            await tester.pumpAndSettle();
          }

          await tester.tap(find.byTooltip('Mark as done').first);
          await tester.pumpAndSettle();
          expect(find.text('Task done').hitTestable(), findsOneWidget);
          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();
          expect(find.text('Water plants'), findsWidgets);
        });
      }
    }

    testWidgets('done, a task leaves its list and can be undone; shown, it '
        'is struck through', (tester) async {
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(title: 'Water plants', projectId: inbox()),
      );
      await goTab(tester, 'Inbox');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Mark as done'));
      await tester.pumpAndSettle();
      expect(find.text('Water plants'), findsNothing);
      expect(find.text('Task done'), findsOneWidget);
      expect(felt, ['tick'], reason: "a phone's tick");

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Water plants'), findsOneWidget);
      expect(felt, ['tick'], reason: 'nothing on an undo');

      await tester.tap(find.byTooltip('Mark as done'));
      await tester.pumpAndSettle();
      expect(felt, ['tick', 'tick']);
      await tester.tap(find.byTooltip('Display'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Completed tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      final title = tester.widget<Text>(find.text('Water plants'));
      expect(title.style?.decoration, TextDecoration.lineThrough);
    });

    testWidgets('a task set to repeat every day, done, comes again '
        'tomorrow, when it was done kept', (tester) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Stretch',
          projectId: inbox(),
          date: TaskDate(today),
        ),
      );
      await goTab(tester, 'Inbox');
      await tester.tap(find.text('Stretch'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithIcon(ListTile, LucideIcons.calendar).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Repeat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Every day'));
      await tester.pumpAndSettle();
      expect(find.text('Every day'), findsOneWidget, reason: 'in the sheet');
      await closeTaskSheet(tester);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Stretch'),
          matching: find.byIcon(LucideIcons.repeat),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Mark as done'));
      await tester.pumpAndSettle();

      expect(find.text('Stretch'), findsOneWidget, reason: 'still to do');
      expect(find.text('Tomorrow'), findsOneWidget);
      final stored = (await tester.runAsync(() => tasks().all()))!.single;
      expect(
        stored.content?.date,
        TaskDate(today.plus(1), repeat: const Repeat(RepeatUnit.day)),
      );
      expect(stored.content?.completions, hasLength(1));
      expect(stored.content?.completed, isFalse);
    });

    testWidgets('a place with a reminder is watched, in the words of the '
        "app's language, until the task is done, not one without", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Shop',
          projectId: inbox(),
          locations: const [
            TaskLocation(
              name: 'EDEKA',
              lat: 47.55,
              lon: 9.70,
              trigger: LocationTrigger.arrive,
            ),
            TaskLocation(name: 'Lidl', lat: 47.56, lon: 9.71),
          ],
        ),
      );

      final watch = locationGateway.watched.single;
      expect(watch.title, 'Shop');
      expect(watch.body, "You're at EDEKA");

      await goTab(tester, 'Inbox');
      await tester.tap(find.byTooltip('Mark as done'));
      await tester.pumpAndSettle();
      expect(locationGateway.watched, isEmpty);
    });

    testWidgets('a place with a reminder asks to notify, as any reminder '
        'does, and says what the quiet notification says', (tester) async {
      reminders.allowed = false;
      await start(tester, usedBefore: true);
      expect(reminders.asked, 0);
      await seed(
        tester,
        TaskContent(
          title: 'Shop',
          projectId: inbox(),
          locations: const [
            TaskLocation(
              name: 'EDEKA',
              lat: 47.55,
              lon: 9.70,
              trigger: LocationTrigger.arrive,
            ),
          ],
        ),
      );

      expect(reminders.asked, 1);
      expect(locationGateway.watchingSays, 'Watching your places');
    });

    testWidgets('a place without a reminder asks nothing', (tester) async {
      reminders.allowed = false;
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Shop',
          projectId: inbox(),
          locations: const [
            TaskLocation(name: 'EDEKA', lat: 47.55, lon: 9.70),
          ],
        ),
      );

      expect(reminders.asked, 0);
    });

    testWidgets('an unchanged plan is not handed over again, nor is a person '
        'asked anything for it', (tester) async {
      locationGateway.allowed = LocationAccess.whileInUse;
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Shop',
          projectId: inbox(),
          locations: const [
            TaskLocation(
              name: 'EDEKA',
              lat: 47.55,
              lon: 9.70,
              trigger: LocationTrigger.leave,
            ),
          ],
        ),
      );
      final replaced = locationGateway.replaced;
      await seed(
        tester,
        TaskContent(title: 'Other', projectId: inbox()),
      );
      expect(locationGateway.replaced, replaced);
    });

    testWidgets("a person gone, their places aren't watched", (tester) async {
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Shop',
          projectId: inbox(),
          locations: const [
            TaskLocation(
              name: 'EDEKA',
              lat: 47.55,
              lon: 9.70,
              trigger: LocationTrigger.arrive,
            ),
          ],
        ),
      );
      expect(locationGateway.watched, hasLength(1));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(locationGateway.watched, isEmpty);
    });

    testWidgets("a task's reminder is scheduled on the device before its "
        'time, and goes once it is done', (tester) async {
      final tomorrow = Day.of(DateTime.now()).plus(1);
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Dentist',
          projectId: inbox(),
          date: TaskDate(tomorrow, time: 9 * 60),
          reminders: const [30],
        ),
      );

      expect(reminders.scheduled, hasLength(1));
      final notice = reminders.scheduled.single;
      expect(notice.title, 'Dentist');
      expect(notice.body, 'Due at 09:00');
      expect(
        notice.at,
        DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 8, 30),
      );

      await goTab(tester, 'Inbox');
      await tester.tap(find.byTooltip('Mark as done'));
      await tester.pumpAndSettle();
      expect(reminders.scheduled, isEmpty);
    });

    testWidgets('a notification tapped opens its task, over Today (ADR '
        '0054, D8)', (tester) async {
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Dentist',
          projectId: inbox(),
          date: TaskDate(Day.of(DateTime.now()).plus(3), time: 9 * 60),
        ),
      );
      final task = (await tester.runAsync(() => tasks().all()))!.single.id;
      final title = find.descendant(
        of: find.byKey(taskTitleFieldKey),
        matching: find.text('Dentist'),
      );
      expect(title, findsNothing);

      reminders.tap(task);
      await tester.pumpAndSettle();

      expect(title, findsOneWidget);
    });

    testWidgets("closed after a push's sync, the person's reminders stay "
        'scheduled; signed out, they go (ADR 0054, D5)', (tester) async {
      final tomorrow = Day.of(DateTime.now()).plus(1);
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Dentist',
          projectId: inbox(),
          date: TaskDate(tomorrow, time: 9 * 60),
          reminders: const [30],
        ),
      );
      final person = PersonScope.of<MyrmexPerson>(
        tester.element(find.byType(Scaffold).last),
      );

      await tester.runAsync(person.close);
      expect(reminders.scheduled, hasLength(1));

      await tester.runAsync(person.dispose);
      expect(reminders.scheduled, isEmpty);
    });

    testWidgets("a timed task's sheet sets its reminders, asking first to "
        'notify; refused, it says how to allow it', (tester) async {
      final tomorrow = Day.of(DateTime.now()).plus(1);
      reminders.allowed = false;
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(title: 'Undated', projectId: inbox()),
      );
      await seed(
        tester,
        TaskContent(
          title: 'Call the bank',
          projectId: inbox(),
          date: TaskDate(tomorrow, time: 14 * 60),
        ),
      );
      await goTab(tester, 'Inbox');
      await tester.tap(find.text('Undated'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No reminders'));
      await tester.pumpAndSettle();
      expect(find.text('At its time'), findsNothing, reason: 'no time');
      expect(find.text('Remind at a time'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(reminders.asked, 0, reason: 'nothing to remind of');
      await closeTaskSheet(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Call the bank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15 minutes before'));
      await tester.tap(find.text('At its time'));
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(reminders.asked, 1);
      expect(
        find.textContaining('Notifications are off for Myrmex'),
        findsOneWidget,
      );
      expect(find.text('At its time, 15 minutes before'), findsOneWidget);
      final stored = await tester.runAsync(() => tasks().all());
      expect(
        stored!
            .firstWhere((t) => t.content?.title == 'Call the bank')
            .content
            ?.reminders,
        [0, 15],
      );
    });

    testWidgets("a task's sheet adds a reminder at a time of its own, "
        'without a time of the task (D18)', (tester) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(title: 'Stretch', projectId: inbox()),
      );
      await goTab(tester, 'Inbox');
      await tester.tap(find.text('Stretch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remind at a time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Today 09:00'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(reminders.asked, 1);
      expect(find.text('Today 09:00'), findsOneWidget);
      final stored = await tester.runAsync(() => tasks().all());
      expect(
        stored!.single.content?.reminderTimes,
        [ReminderTime(today, 9 * 60)],
      );
    });

    testWidgets("a timed task's date sheet sets how long it lasts (D18)", (
      tester,
    ) async {
      final tomorrow = Day.of(DateTime.now()).plus(1);
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Write',
          projectId: inbox(),
          date: TaskDate(tomorrow, time: 14 * 60),
        ),
      );
      await goTab(tester, 'Inbox');
      await tester.tap(find.text('Write'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomorrow 14:00').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duration'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 h 30 min'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomorrow').first);
      await tester.pumpAndSettle();

      expect(find.text('Tomorrow 14:00–15:30'), findsWidgets);
      final stored = await tester.runAsync(() => tasks().all());
      expect(
        stored!.single.content?.date,
        TaskDate(
          tomorrow,
          time: 14 * 60,
          duration: const Duration(minutes: 90),
        ),
      );
    });

    group('a time picked counts however the date sheet closes (the '
        "developer's review, 4 Nov 2026)", () {
      testWidgets("in a task's sheet: on its day, or today where it had "
          'none, as Todoist', (tester) async {
        final today = Day.of(DateTime.now());
        final tomorrow = today.plus(1);
        await start(tester, usedBefore: true);
        await seed(tester, TaskContent(title: 'Stretch', projectId: inbox()));
        await seed(
          tester,
          TaskContent(
            title: 'Write',
            projectId: inbox(),
            date: TaskDate(tomorrow),
          ),
        );
        await goTab(tester, 'Inbox');

        await tester.tap(find.text('Stretch'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('No date').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Time'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close').last);
        await tester.pumpAndSettle();
        await closeTaskSheet(tester);

        await tester.tap(find.text('Write'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tomorrow').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Time'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        // Closed by a tap beside it, as the task's sheet.
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();

        final stored = await tester.runAsync(() => tasks().all());
        TaskDate? dateOf(String title) =>
            stored!.firstWhere((t) => t.content?.title == title).content?.date;
        expect(dateOf('Stretch'), TaskDate(today, time: 9 * 60));
        expect(dateOf('Write'), TaskDate(tomorrow, time: 9 * 60));
      });

      testWidgets('in quick add too', (tester) async {
        final today = Day.of(DateTime.now());
        await start(tester, usedBefore: true);
        await goTab(tester, 'Inbox');
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Call');
        await tester.pump();
        await tester.tap(find.byTooltip('Date'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Time'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();

        final stored = await tester.runAsync(() => tasks().all());
        expect(stored!.single.content?.date, TaskDate(today, time: 9 * 60));
      });
    });

    testWidgets("Today names a task's project and section on the line of "
        'its date, at its end', (tester) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      final section = await tester.runAsync(
        () => SectionRepository.sealed(
          sectionRows,
          keys,
        ).add(SectionContent(name: 'Errands', projectId: inbox())),
      );
      sectionRows.bringRemoteChanges();
      await seed(
        tester,
        TaskContent(
          title: 'Feed the dogs',
          projectId: inbox(),
          sectionId: section,
          date: TaskDate(today, time: 6 * 60),
        ),
      );

      final where = find.text('Inbox / Errands');
      expect(where, findsOneWidget);
      final date = find.descendant(
        of: find.widgetWithText(ListTile, 'Feed the dogs'),
        matching: find.textContaining('06:00'),
      );
      expect(
        tester.getCenter(where).dy,
        moreOrLessEquals(tester.getCenter(date).dy, epsilon: 2),
      );
      expect(
        tester.getTopRight(where).dx,
        greaterThan(tester.getTopRight(date).dx),
      );
      // At the row's end, as Todoist's, not halfway along (the developer's
      // review, 3 Nov 2026): only the place's icon and the padding after it.
      final row = find.widgetWithText(ListTile, 'Feed the dogs');
      expect(
        tester.getTopRight(row).dx - tester.getTopRight(where).dx,
        lessThan(48),
      );
    });

    testWidgets("Today's day is headed as Todoist heads it, without a "
        'Today after it; what is overdue folds under its heading', (
      tester,
    ) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Pay the bill',
          projectId: inbox(),
          date: TaskDate(today.plus(-3)),
        ),
      );
      await seed(
        tester,
        TaskContent(
          title: 'Water the plants',
          projectId: inbox(),
          date: TaskDate(today),
        ),
      );

      expect(
        find.text(DateFormat('EEEE, d MMM', 'en').format(today.toDate())),
        findsOneWidget,
      );
      expect(find.textContaining('· Today'), findsNothing);

      await tester.tap(find.byTooltip('Hide what is overdue'));
      await tester.pumpAndSettle();
      expect(find.text('Pay the bill'), findsNothing);
      expect(find.text('Water the plants'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);

      await tester.tap(find.byTooltip('Show what is overdue'));
      await tester.pumpAndSettle();
      expect(find.text('Pay the bill'), findsOneWidget);
    });

    testWidgets('Today counts what is overdue and due today under its '
        "title, as Todoist's; not while tasks are chosen (the developer's "
        'review, 4 Nov 2026)', (tester) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      expect(find.textContaining('task'), findsNothing, reason: 'none yet');
      for (final (title, day) in [
        ('Pay the bill', today.plus(-2)),
        ('Water plants', today),
        ('Call mum', today),
        ('Pack', today.plus(1)),
      ]) {
        await seed(
          tester,
          TaskContent(title: title, projectId: inbox(), date: TaskDate(day)),
        );
      }

      final count = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('3 tasks'),
      );
      expect(count, findsOneWidget);
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select tasks'));
      await tester.pumpAndSettle();
      expect(count, findsNothing);
    });

    testWidgets("a row's check stands by its title's first line, not in the "
        "middle of the row, as Todoist's (the developer's review, 4 Nov "
        '2026)', (tester) async {
      await start(tester, usedBefore: true);
      for (final title in [
        'Short',
        'A title long enough to run onto a second line and even onto a third',
      ]) {
        await seed(
          tester,
          TaskContent(
            title: title,
            description: noteOf('With a description'),
            projectId: inbox(),
            date: TaskDate(Day.of(DateTime.now()).plus(1)),
          ),
        );
      }
      await goTab(tester, 'Inbox');

      for (final title in ['Short', 'A title long']) {
        final tile = find.ancestor(
          of: find.textContaining(title),
          matching: find.byType(ListTile),
        );
        final check = tester.getRect(
          find.descendant(of: tile, matching: find.byIcon(LucideIcons.circle)),
        );
        final text = find.textContaining(title);
        final paragraph = tester.renderObject<RenderParagraph>(text);
        final firstLine = paragraph
            .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: 1),
            )
            .first;
        final lineCentre =
            tester.getTopLeft(text).dy + (firstLine.top + firstLine.bottom) / 2;
        expect(check.center.dy, moreOrLessEquals(lineCentre, epsilon: 1));
        expect(
          tester.getSize(
            find.descendant(of: tile, matching: find.byType(IconButton)),
          ),
          const Size.square(48),
          reason: 'its tap target kept',
        );
      }
    });

    testWidgets('Today puts what is overdue first; Reschedule moves it to '
        'the day picked', (tester) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Pay the bill',
          projectId: inbox(),
          date: TaskDate(today.plus(-3), time: 8 * 60),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Pay the bill'), findsOneWidget);

      await tester.tap(find.text('Reschedule'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Today').first);
      await tester.pumpAndSettle();

      expect(find.text('Overdue'), findsNothing);
      expect(find.text('Pay the bill'), findsOneWidget);
      final stored = await tester.runAsync(() => tasks().all());
      expect(
        stored!.single.content?.date,
        TaskDate(today, time: 8 * 60),
        reason: 'its time kept',
      );
    });

    testWidgets('a project made in Browse opens its screen; its task stays '
        'out of the Inbox; deleting it asks, and takes its tasks', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Browse');

      await tester.tap(find.byTooltip('Add project'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Home');
      await tester.pump();
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);
      await quickAdd(tester, 'Fix the tap');
      expect(find.text('Fix the tap'), findsOneWidget);

      await goTab(tester, 'Inbox');
      expect(find.text('Fix the tap'), findsNothing);
      await goTab(tester, 'Browse');
      // Browse keeps the screen it was left on.
      expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete project'));
      await tester.pumpAndSettle();
      expect(find.text('Delete the project?'), findsOneWidget);
      await tester.tap(find.text('Delete project').last);
      await tester.pumpAndSettle();

      expect(find.text('No projects of your own yet.'), findsOneWidget);
      expect(await tester.runAsync(() => tasks().all()), isEmpty);
    });

    testWidgets('a project exported from its menu is kept as a .zip, and '
        'imported in Settings comes back beside it (ADR 0052, D17)', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      final projects = ProjectRepository.sealed(projectRows, keys);
      final garden = await tester.runAsync(
        () => projects.save(const ProjectContent(name: 'Garden')),
      );
      await tester.runAsync(
        () => TaskRepository.sealed(
          taskRows,
          keys,
        ).add(TaskContent(title: 'Water roses', projectId: garden!)),
      );
      projectRows.bringRemoteChanges();
      await goTab(tester, 'Browse');
      await tester.tap(find.text('Garden'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export project'));
      await tester.pumpAndSettle();

      final saved = saver.saved.single;
      expect(saved.name, 'Garden.zip');
      expect(saved.mimeType, 'application/zip');

      picker.next = (name: saved.name, bytes: saved.bytes);
      await openSettings(tester);
      await tapInSettings(tester, 'Import a project');
      await tester.pumpAndSettle();

      expect(picker.asked.last, ['zip']);
      expect(find.text('"Garden" imported'), findsOneWidget);
      final stored = await tester.runAsync(projects.all);
      expect(
        stored!.where((p) => p.content?.name == 'Garden'),
        hasLength(2),
      );
      final tasks = await tester.runAsync(
        () => TaskRepository.sealed(taskRows, keys).all(),
      );
      expect(
        tasks!.where((t) => t.content?.title == 'Water roses'),
        hasLength(2),
      );
    });

    testWidgets("Settings' Export everything keeps every project and the "
        "Inbox's tasks in one .zip, and Import a project takes it all back, "
        "the Inbox's tasks into the Inbox (ADR 0055, D11)", (tester) async {
      await start(tester, usedBefore: true);
      final projects = ProjectRepository.sealed(projectRows, keys);
      final tasks = TaskRepository.sealed(taskRows, keys);
      final garden = await tester.runAsync(
        () => projects.save(const ProjectContent(name: 'Garden')),
      );
      await tester.runAsync(
        () => projects.save(const ProjectContent(name: 'Work')),
      );
      await tester.runAsync(
        () => tasks.add(TaskContent(title: 'Water roses', projectId: garden!)),
      );
      await tester.runAsync(
        () => tasks.add(
          TaskContent(title: 'Call mum', projectId: projects.inboxId),
        ),
      );
      projectRows.bringRemoteChanges();

      await openSettings(tester);
      await tapInSettings(tester, 'Export everything');
      await tester.pumpAndSettle();

      final saved = saver.saved.single;
      expect(saved.name, startsWith('Myrmex '));
      expect(saved.mimeType, 'application/zip');
      expect(
        find.text('Exported 2 projects and the Inbox.'),
        findsOneWidget,
      );

      picker.next = (name: saved.name, bytes: saved.bytes);
      await tapInSettings(tester, 'Import a project');
      await tester.pumpAndSettle();

      expect(
        find.text('Imported 2 projects and the Inbox.'),
        findsOneWidget,
      );
      final stored = await tester.runAsync(projects.all);
      expect(stored!.where((p) => p.inbox), hasLength(1));
      expect(
        stored.where((p) => p.content?.name == 'Garden'),
        hasLength(2),
      );
      final inInbox = (await tester.runAsync(tasks.all))!.where(
        (t) =>
            t.content?.title == 'Call mum' &&
            t.content?.projectId == projects.inboxId,
      );
      expect(inInbox, hasLength(2));
    });

    testWidgets('a file that is no exported project is refused on import, '
        'nothing written', (tester) async {
      await start(tester, usedBefore: true);
      picker.next = (
        name: 'notes.zip',
        bytes: Uint8List.fromList(utf8.encode('no zip')),
      );

      await openSettings(tester);
      await tapInSettings(tester, 'Import a project');
      await tester.pumpAndSettle();

      expect(
        find.text("This file isn't a project exported from Myrmex."),
        findsOneWidget,
      );
      final stored = await tester.runAsync(
        () => ProjectRepository.sealed(projectRows, keys).all(),
      );
      expect(stored!.where((p) => !p.inbox), isEmpty);
    });

    testWidgets("editing a project keeps its Display (the developer's "
        'review, 4 Nov 2026)', (tester) async {
      await start(tester, usedBefore: true);
      final projects = ProjectRepository.sealed(projectRows, keys);
      await tester.runAsync(
        () => projects.save(
          const ProjectContent(
            name: 'Garden',
            view: ProjectView(layout: ProjectLayout.board),
          ),
        ),
      );
      projectRows.bringRemoteChanges();
      await goTab(tester, 'Browse');
      await tester.tap(find.text('Garden'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit project'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Yard');
      await tester.pump();
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();

      final stored = await tester.runAsync(projects.all);
      final yard = stored!.singleWhere((p) => !p.inbox).content;
      expect(yard?.name, 'Yard');
      expect(yard?.view, const ProjectView(layout: ProjectLayout.board));
    });

    group("the weather (D40, the developer's decisions of 10 Nov 2026)", () {
      const garden = TaskLocation(name: 'Garden', lat: 47.6012, lon: 9.7333);
      const lindau = TaskLocation(name: 'Lindau', lat: 47.5461, lon: 9.6842);

      /// 17 days of fine weather from today's midnight, rain over all of
      /// tomorrow, at [place].
      void forecastAt(TaskLocation place) {
        final today = Day.of(DateTime.now());
        weather.forecasts[roundedPlace(place.lat, place.lon)] = [
          for (var hour = 0; hour < 17 * 24; hour++)
            if (today.toDate().add(Duration(hours: hour)) case final time)
              ForecastHour(
                time: time.toUtc(),
                temperature: Day.of(time) == today.plus(1) ? 5 : 12,
                precipitation: Day.of(time) == today.plus(1) ? 2 : 0,
                precipitationChance: 10,
                code: Day.of(time) == today.plus(1) ? 63 : 1,
                wind: 2,
                gusts: 4,
              ),
        ];
      }

      /// "Lawn" in the Inbox tomorrow at [locations], needing [needs].
      Future<void> seedLawn(
        WidgetTester tester, {
        WeatherNeeds? needs,
        List<TaskLocation> locations = const [garden],
      }) async {
        await tester.runAsync(() async {
          final inbox = await ProjectRepository.sealed(
            projectRows,
            keys,
          ).ensureInbox();
          await TaskRepository.sealed(taskRows, keys).add(
            TaskContent(
              title: 'Lawn',
              projectId: inbox,
              date: TaskDate(Day.of(DateTime.now()).plus(1)),
              locations: locations,
              weather: needs,
            ),
          );
        });
        projectRows.bringRemoteChanges();
        taskRows.bringRemoteChanges();
        await tester.pumpAndSettle();
      }

      testWidgets("a task whose day's forecast misses what it needs is "
          'marked, its details saying why, judged at its own place where '
          'the person set none', (tester) async {
        forecastAt(garden);
        await start(tester, usedBefore: true);
        await seedLawn(tester, needs: const WeatherNeeds(dry: true));
        expect(weather.asked, [roundedPlace(garden.lat, garden.lon)]);

        await goTab(tester, 'Inbox');
        expect(find.byKey(TaskTile.weatherMarkKey), findsOneWidget);
        await tester.tap(find.text('Lawn'));
        await tester.pumpAndSettle();
        expect(find.text("The forecast doesn't fit: rain"), findsOneWidget);
        expect(find.text('Dry'), findsOneWidget);
      });

      testWidgets('what a task needs is set in its details, and its date '
          'picker offers the days that fit', (tester) async {
        forecastAt(garden);
        await start(tester, usedBefore: true);
        await seedLawn(tester);
        await goTab(tester, 'Inbox');
        expect(find.byKey(TaskTile.weatherMarkKey), findsNothing);
        await tester.tap(find.text('Lawn'));
        await tester.pumpAndSettle();

        final row = find.text('Weather');
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dry'));
        await tester.tap(find.text('Not freezing'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        final stored = await tester.runAsync(
          () => TaskRepository.sealed(taskRows, keys).all(),
        );
        expect(
          stored!.single.content?.weather,
          const WeatherNeeds(dry: true, from: WeatherNeeds.notFreezing),
        );
        expect(find.text('Dry · from 1 °C'), findsOneWidget);
        expect(find.text("The forecast doesn't fit: rain"), findsOneWidget);

        // The sheet's date, the row behind it saying it too.
        final date = find.text('Tomorrow').last;
        await tester.ensureVisible(date);
        await tester.pumpAndSettle();
        await tester.tap(date);
        await tester.pumpAndSettle();
        final fitting = find.byKey(fittingDaysKey);
        expect(fitting, findsOneWidget);
        expect(
          find.descendant(of: fitting, matching: find.text('Today')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: fitting, matching: find.text('Tomorrow')),
          findsNothing,
        );
      });

      testWidgets("the person's own place, set in Settings, is the one "
          'asked for and shows on days; their tasks are judged by it', (
        tester,
      ) async {
        forecastAt(lindau);
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => SettingsRepository.sealed(
            settingsRows,
            keys,
          ).write(const MyrmexSettings(weatherPlace: lindau)),
        );
        settingsRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        await seedLawn(tester, needs: const WeatherNeeds(dry: true));
        expect(weather.asked, [roundedPlace(lindau.lat, lindau.lon)]);

        await goTab(tester, 'Upcoming');
        expect(find.text('5–5 °C'), findsOneWidget, reason: 'tomorrow');
        expect(find.byKey(TaskTile.weatherMarkKey), findsOneWidget);

        await openSettings(tester);
        final place = find.text('Lindau');
        await tester.ensureVisible(place);
        expect(place, findsOneWidget);
        final remove = find.byTooltip('Remove the place');
        await tester.ensureVisible(remove);
        await tester.pumpAndSettle();
        await tester.tap(remove);
        await tester.pumpAndSettle();
        final settings = await tester.runAsync(
          () => SettingsRepository.sealed(settingsRows, keys).read(),
        );
        expect(settings!.weatherPlace, isNull);
        expect(find.text("None: each task's own place"), findsOneWidget);
      });

      testWidgets('without a place of the person or the task, nothing is '
          'asked or marked', (tester) async {
        forecastAt(garden);
        await start(tester, usedBefore: true);
        await seedLawn(
          tester,
          needs: const WeatherNeeds(dry: true),
          locations: const [],
        );
        await goTab(tester, 'Inbox');
        expect(weather.asked, isEmpty);
        expect(find.byKey(TaskTile.weatherMarkKey), findsNothing);
      });

      testWidgets('Settings says where the instance gives no forecasts', (
        tester,
      ) async {
        weather.isOffered = false;
        await start(tester, usedBefore: true);
        await openSettings(tester);
        final off = find.text('This instance gives no forecasts.');
        await tester.ensureVisible(off);
        expect(off, findsOneWidget);
        expect(find.text('Weather data by Open-Meteo.com'), findsOneWidget);
      });
    });

    group("the sidebar (the developer's decisions of 9 and 10 Nov 2026)", () {
      testWidgets('from expanded windows on, the rail opens into it, kept '
          'open on this device', (tester) async {
        await start(tester, usedBefore: true);
        tester.view.physicalSize = const Size(1200, 900);
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Open sidebar'));
        await tester.pumpAndSettle();

        expect(find.byKey(NavigationFrame.sidebarKey), findsOneWidget);
        expect(looks.writes.last.sidebarOpen, isTrue);
      });

      /// Seeds Home, a favourite, with its sub-project Garden, where Weed
      /// is open, and Work, where Report is; opens the sidebar.
      Future<Map<String, String>> openWithProjects(WidgetTester tester) async {
        await start(tester, usedBefore: true);
        final ids = await tester.runAsync(() async {
          final projects = ProjectRepository.sealed(projectRows, keys);
          final home = await projects.save(
            const ProjectContent(name: 'Home', position: 1, favorite: true),
          );
          final garden = await projects.save(
            ProjectContent(name: 'Garden', position: 2, parentId: home),
          );
          final work = await projects.save(
            const ProjectContent(name: 'Work', position: 3),
          );
          final tasks = TaskRepository.sealed(taskRows, keys);
          await tasks.add(TaskContent(title: 'Weed', projectId: garden));
          await tasks.add(TaskContent(title: 'Report', projectId: work));
          return {'Home': home, 'Garden': garden, 'Work': work};
        });
        projectRows.bringRemoteChanges();
        taskRows.bringRemoteChanges();
        tester.view.physicalSize = const Size(1200, 900);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Open sidebar'));
        await tester.pumpAndSettle();
        return ids!;
      }

      Finder inSidebar(Finder finder) => find.descendant(
        of: find.byKey(NavigationFrame.sidebarKey),
        matching: finder,
      );

      testWidgets('closed, the rail lists the favourites below its tabs, '
          "each opening (the developer's, 16 Nov 2026)", (tester) async {
        final ids = await openWithProjects(tester);
        await tester.tap(find.byTooltip('Close sidebar'));
        await tester.pumpAndSettle();

        final rail = find.byKey(NavigationFrame.railKey);
        expect(
          find.descendant(of: rail, matching: find.byTooltip('Home')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: rail, matching: find.byTooltip('Work')),
          findsNothing,
          reason: 'not a favourite',
        );
        await tester.tap(
          find.descendant(of: rail, matching: find.byType(RailItem)),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<ProjectScreen>(find.byType(ProjectScreen)).projectId,
          ids['Home'],
        );
      });

      testWidgets('open, it lists the favourites, then the projects as a '
          'tree with their open tasks counted', (tester) async {
        await openWithProjects(tester);

        // The test's language is American English.
        final favorites = tester.getTopLeft(inSidebar(find.text('Favorites')));
        final projects = tester.getTopLeft(inSidebar(find.text('Projects')));
        expect(favorites.dy, lessThan(projects.dy));
        final homes = inSidebar(find.text('Home'));
        expect(homes, findsNWidgets(2), reason: 'a favourite and a project');
        expect(tester.getTopLeft(homes.first).dy, lessThan(projects.dy));
        expect(
          tester.getTopLeft(inSidebar(find.text('Garden'))).dx,
          greaterThan(tester.getTopLeft(homes.last).dx),
          reason: 'indented under its parent',
        );
        expect(
          find.descendant(
            of: find.ancestor(
              of: inSidebar(find.text('Garden')),
              matching: find.byType(SidebarItem),
            ),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        // The count as far from the outline as the icon at the start (the
        // developer's review, 17 Nov 2026: it touched the outline).
        final garden = find.ancestor(
          of: inSidebar(find.text('Garden')),
          matching: find.byType(SidebarItem),
        );
        final count = find.descendant(of: garden, matching: find.text('1'));
        expect(
          tester.getRect(garden).right - tester.getRect(count).right,
          greaterThanOrEqualTo(16),
        );
      });

      testWidgets('folding a project there folds it in Browse too, kept on '
          'the device', (tester) async {
        final ids = await openWithProjects(tester);

        await tester.tap(inSidebar(find.byTooltip('Hide sub-projects')));
        await tester.pumpAndSettle();

        expect(inSidebar(find.text('Garden')), findsNothing);
        expect(folded.isFolded(ids['Home']!), isTrue);
        await tester.tap(inSidebar(find.text('Browse')));
        await tester.pumpAndSettle();
        expect(find.text('Garden'), findsNothing);
        expect(
          find.byTooltip('Show sub-projects'),
          findsNWidgets(2),
          reason: "the sidebar's and Browse's",
        );
      });

      testWidgets('a project tapped there opens', (tester) async {
        await openWithProjects(tester);

        await tester.tap(inSidebar(find.text('Work')));
        await tester.pumpAndSettle();

        expect(find.text('Report'), findsOneWidget);
      });

      /// Whether the sidebar's rows named [name] show as the one open:
      /// halkyone_ui's row outlined, and read out as selected (the
      /// developer's, 17 Nov 2026).
      List<bool> selectedRows(WidgetTester tester, String name) {
        final rows = find.ancestor(
          of: inSidebar(find.text(name)),
          matching: find.byType(SidebarItem),
        );
        return [
          for (final (index, row)
              in tester.widgetList<SidebarItem>(rows).indexed)
            () {
              final at = rows.at(index);
              expect(
                tester
                    .widget<OpenItemOutline>(
                      find.descendant(
                        of: at,
                        matching: find.byType(OpenItemOutline),
                      ),
                    )
                    .open,
                row.selected,
              );
              expect(
                tester.getSemantics(
                  find.descendant(of: at, matching: find.byType(InkWell)).first,
                ),
                isSemantics(isSelected: row.selected, isButton: true),
              );
              return row.selected;
            }(),
        ];
      }

      testWidgets('the project open is highlighted, among the favourites and '
          "the projects alike, and on the closed rail (the developer's, 17 "
          'Nov 2026)', (tester) async {
        await openWithProjects(tester);
        expect(selectedRows(tester, 'Home'), [false, false]);

        await tester.tap(inSidebar(find.text('Home')).last);
        await tester.pumpAndSettle();
        expect(selectedRows(tester, 'Home'), [true, true]);
        expect(selectedRows(tester, 'Work'), [false]);

        await tester.tap(inSidebar(find.text('Work')));
        await tester.pumpAndSettle();
        expect(selectedRows(tester, 'Home'), [false, false]);
        expect(selectedRows(tester, 'Work'), [true]);

        await tester.tap(inSidebar(find.text('Home')).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close sidebar'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<RailItem>(find.byType(RailItem)).selected,
          isTrue,
        );

        await tester.tap(
          find.descendant(
            of: find.byKey(NavigationFrame.railKey),
            matching: find.text('Inbox'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<RailItem>(find.byType(RailItem)).selected,
          isFalse,
          reason: 'its screen no longer shows',
        );
      });

      testWidgets('Favorites and Projects fold from their headings, kept on '
          'the device; Favorites folded, the closed rail shows none', (
        tester,
      ) async {
        await openWithProjects(tester);

        await tester.tap(inSidebar(find.text('Favorites')));
        await tester.pumpAndSettle();
        expect(inSidebar(find.text('Home')), findsOneWidget);
        expect(looks.writes.last.foldedSidebarSections, {'favorites'});

        await tester.tap(inSidebar(find.text('Projects')));
        await tester.pumpAndSettle();
        expect(inSidebar(find.text('Home')), findsNothing);
        expect(inSidebar(find.text('Work')), findsNothing);
        expect(looks.writes.last.foldedSidebarSections, {
          'favorites',
          'projects',
        });

        await tester.tap(find.byTooltip('Close sidebar'));
        await tester.pumpAndSettle();
        expect(find.byType(RailItem), findsNothing);

        await tester.tap(find.byTooltip('Open sidebar'));
        await tester.pumpAndSettle();
        await tester.tap(inSidebar(find.text('Favorites')));
        await tester.pumpAndSettle();
        expect(inSidebar(find.text('Home')), findsOneWidget);
        expect(looks.writes.last.foldedSidebarSections, {'projects'});
      });
    });

    group("a project's linked calendar (D39, the developer's decisions of "
        '10 Nov 2026)', () {
      ProjectRepository projects() =>
          ProjectRepository.sealed(projectRows, keys);
      final school = Uri.parse('https://example.org/school.ics');

      /// A calendar with "Maths" today, nine to ten, and "Sports day" all
      /// of today.
      String feed() {
        final today = Day.of(DateTime.now());
        String date(Day day) =>
            '${day.year}${'${day.month}'.padLeft(2, '0')}'
            '${'${day.day}'.padLeft(2, '0')}';
        return 'BEGIN:VCALENDAR\r\nVERSION:2.0\r\n'
            'BEGIN:VEVENT\r\nUID:maths@test\r\n'
            'DTSTART:${date(today)}T090000\r\nDTEND:${date(today)}T100000\r\n'
            'SUMMARY:Maths\r\nLOCATION:Room 4\r\nEND:VEVENT\r\n'
            'BEGIN:VEVENT\r\nUID:sports@test\r\n'
            'DTSTART;VALUE=DATE:${date(today)}\r\n'
            'SUMMARY:Sports day\r\nEND:VEVENT\r\n'
            'END:VCALENDAR\r\n';
      }

      /// School, linked to its calendar, and Home, linked to none.
      Future<void> seedSchool(WidgetTester tester) async {
        calendarFeeds.served[school] = feed();
        await tester.runAsync(() async {
          await projects().save(
            ProjectContent(
              name: 'School',
              position: 1,
              calendarUrl: '$school',
            ),
          );
          await projects().save(
            const ProjectContent(name: 'Home', position: 2),
          );
        });
        projectRows.bringRemoteChanges();
        await tester.pumpAndSettle();
      }

      testWidgets("in a browser, the project's editor says its calendar shows "
          "in the apps alone (Halkyon's ADR 0046, D6)", (tester) async {
        await start(tester, usedBefore: true, inBrowser: true);
        await tester.runAsync(
          () => projects().save(const ProjectContent(name: 'School')),
        );
        projectRows.bringRemoteChanges();
        await goTab(tester, 'Browse');
        await tester.tap(find.text('School'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit project'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            "Its events show beside this project's tasks in the apps. A "
            "browser may not fetch other sites' calendars.",
          ),
          findsOneWidget,
        );
      });

      testWidgets("linked in the project's editor, an address no calendar is "
          'at refused, and fetched by the device once saved', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => projects().save(const ProjectContent(name: 'School')),
        );
        projectRows.bringRemoteChanges();
        calendarFeeds.served[school] = feed();
        await goTab(tester, 'Browse');
        await tester.tap(find.text('School'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit project'));
        await tester.pumpAndSettle();

        final address = find.widgetWithText(
          TextField,
          'Calendar address (iCal)',
        );
        await tester.ensureVisible(address);
        await tester.enterText(address, 'school timetable');
        await tester.pump();
        expect(
          find.text('An address starting with https:// or webcal://'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, LucideIcons.check),
              )
              .onPressed,
          isNull,
        );

        await tester.enterText(address, 'webcal://example.org/school.ics');
        await tester.pump();
        await tester.tap(find.byTooltip('Save'));
        await tester.pumpAndSettle();

        final stored = await tester.runAsync(projects().all);
        expect(
          stored!.singleWhere((p) => !p.inbox).content?.calendarUrl,
          'webcal://example.org/school.ics',
        );
        expect(calendarFeeds.fetched, [school]);
      });

      testWidgets('its events show in Upcoming and Today, read-only, a tap '
          'opening what they are', (tester) async {
        await start(tester, usedBefore: true);
        await seedSchool(tester);

        await goTab(tester, 'Upcoming');
        expect(find.text('Maths'), findsOneWidget);
        expect(find.text('Sports day'), findsOneWidget);
        await tester.tap(find.text('Maths'));
        await tester.pumpAndSettle();
        expect(find.text("From School's calendar"), findsOneWidget);
        expect(find.text('Room 4'), findsWidgets);
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();

        await goTab(tester, 'Today');
        expect(find.text('Maths'), findsOneWidget);
        expect(find.text('Sports day'), findsOneWidget);
        expect(find.byType(DraggableTask), findsNothing);
      });

      testWidgets("in Upcoming's 3-day grid, a timed one a block at its "
          'hours, an all-day one under All day; a tap opens what it is', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seedSchool(tester);
        await goTab(tester, 'Upcoming');
        await tester.tap(find.byTooltip('Display'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('3-day'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Done'));
        await tester.pumpAndSettle();
        final today = Day.of(DateTime.now());

        final maths = find.byKey(HourGrid.eventKey('maths@test', today));
        final column = find.byKey(HourGrid.columnKey(today));
        // An hour is 60 logical pixels down the day.
        expect(
          tester.getTopLeft(maths).dy - tester.getTopLeft(column).dy,
          closeTo(9 * 60, 2),
        );
        expect(tester.getSize(maths).height, closeTo(58, 2));
        expect(
          find.descendant(
            of: find.byKey(HourGrid.allDayKey(today)),
            matching: find.text('Sports day'),
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(maths);
        await tester.pumpAndSettle();
        await tester.tap(maths);
        await tester.pumpAndSettle();
        expect(find.text("From School's calendar"), findsOneWidget);
      });

      testWidgets("in its project's month, on a wide window, before the "
          "day's tasks", (tester) async {
        await start(tester, usedBefore: true);
        await seedSchool(tester);
        tester.view.physicalSize = const Size(1000, 900);
        final all = await tester.runAsync(projects().all);
        final id = all!.singleWhere((p) => p.content?.name == 'School').id;
        await tester.runAsync(
          () => projects().update(
            id,
            all
                .singleWhere((p) => p.id == id)
                .content!
                .copyWith(
                  view: const ProjectView(layout: ProjectLayout.calendar),
                ),
          ),
        );
        projectRows.bringRemoteChanges();
        await goTab(tester, 'Browse');
        await tester.tap(find.text('School'));
        await tester.pumpAndSettle();

        final today = Day.of(DateTime.now());
        expect(
          find.byKey(MonthGrid.eventKey('maths@test', today)),
          findsOneWidget,
        );
        expect(find.text('09:00 Maths'), findsOneWidget);
      });

      testWidgets("in a saved filter of days, today's; not in one of its "
          'project alone', (tester) async {
        await start(tester, usedBefore: true);
        await seedSchool(tester);
        await tester.runAsync(() async {
          final filters = FilterRepository.sealed(filterRows, keys);
          await filters.add(
            const FilterContent(name: 'Day', query: 'today', favorite: true),
          );
          await filters.add(
            const FilterContent(
              name: 'All of school',
              query: '#School',
              favorite: true,
            ),
          );
        });
        filterRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        await goTab(tester, 'Browse');

        await tester.tap(find.text('Day'));
        await tester.pumpAndSettle();
        expect(find.text('Maths'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('All of school'));
        await tester.pumpAndSettle();
        expect(find.text('Maths'), findsNothing);
      });

      testWidgets("in its project's Calendar, but not in another's", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seedSchool(tester);
        final all = await tester.runAsync(projects().all);
        for (final project in all!.where((p) => !p.inbox)) {
          await tester.runAsync(
            () => projects().update(
              project.id,
              project.content!.copyWith(
                view: const ProjectView(layout: ProjectLayout.calendar),
              ),
            ),
          );
        }
        projectRows.bringRemoteChanges();
        await goTab(tester, 'Browse');

        await tester.tap(find.text('School'));
        await tester.pumpAndSettle();
        expect(find.text('Maths'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Maths'), findsNothing);
      });
    });

    group("a project's editor as Todoist's Add project (D28)", () {
      ProjectRepository projects() =>
          ProjectRepository.sealed(projectRows, keys);

      /// Seeds Home with its sub-project Garden, and Work.
      Future<Map<String, String>> seedProjects(WidgetTester tester) async {
        final ids = await tester.runAsync(() async {
          final home = await projects().save(
            const ProjectContent(name: 'Home', position: 1),
          );
          final garden = await projects().save(
            ProjectContent(name: 'Garden', position: 2, parentId: home),
          );
          final work = await projects().save(
            const ProjectContent(name: 'Work', position: 3),
          );
          return {'Home': home, 'Garden': garden, 'Work': work};
        });
        projectRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        return ids!;
      }

      Future<StoredProject> stored(WidgetTester tester, String name) async =>
          (await tester.runAsync(projects().all))!.singleWhere(
            (p) => p.content?.name == name,
          );

      testWidgets('a full screen with its name counted to 120, description, '
          'colour, parent, favourite and layout; Browse lists it under its '
          'parent and among the Favourites', (tester) async {
        await start(tester, usedBefore: true);
        final ids = await seedProjects(tester);
        await goTab(tester, 'Browse');

        await tester.tap(find.byTooltip('Add project'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, 'Add project'), findsOneWidget);
        expect(find.text('0/120'), findsOneWidget);
        expect(
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, LucideIcons.check),
              )
              .onPressed,
          isNull,
          reason: 'no name yet',
        );
        await tester.enterText(find.byType(TextField).first, 'Roadmap');
        tester
            .widget<RichContentEditor>(find.byType(RichContentEditor))
            .onChanged(noteOf('What comes'));
        await tester.pump();
        expect(find.text('7/120'), findsOneWidget);
        await tester.tap(find.text('Parent project'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Home').last);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ListTile, 'Parent project'), findsOneWidget);
        // The test's language is American English.
        await tester.tap(find.text('Favorite'));
        await tester.ensureVisible(find.text('Board'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Board'));
        await tester.pump();
        await tester.tap(find.byTooltip('Save'));
        await tester.pumpAndSettle();

        final roadmap = (await stored(tester, 'Roadmap')).content!;
        expect(roadmap.description.text, 'What comes');
        expect(roadmap.parentId, ids['Home']);
        expect(roadmap.favorite, isTrue);
        expect(roadmap.view, const ProjectView(layout: ProjectLayout.board));
        expect(roadmap.defaultView, roadmap.view);

        expect(find.text('Favorites'), findsOneWidget);
        expect(find.text('Roadmap'), findsNWidgets(2));
        double startOf(String name) =>
            tester.getTopLeft(find.text(name).last).dx;
        expect(startOf('Garden'), greaterThan(startOf('Home')));
        expect(startOf('Roadmap'), startOf('Garden'));
        await tester.tap(find.byTooltip('Hide sub-projects'));
        await tester.pumpAndSettle();
        expect(find.text('Garden'), findsNothing);
        expect(find.text('Roadmap'), findsOneWidget, reason: 'a favourite');
        await tester.tap(find.byTooltip('Show sub-projects'));
        await tester.pumpAndSettle();
        expect(find.text('Garden'), findsOneWidget);
      });

      testWidgets("a new sub-project takes its parent's colour until one is "
          "picked, and Browse and quick add show it (the developer's review, "
          '9 Nov 2026)', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => projects().save(
            const ProjectContent(
              name: 'Home',
              color: PaletteColor.fern,
              position: 1,
            ),
          ),
        );
        projectRows.bringRemoteChanges();
        await goTab(tester, 'Browse');

        await tester.tap(find.byTooltip('Add project'));
        await tester.pumpAndSettle();
        expect(
          find.text('Same color as its parent'),
          findsNothing,
          reason: 'a project of its own has a colour of its own',
        );
        await tester.enterText(find.byType(TextField).first, 'Garden');
        await tester.tap(find.text('Parent project'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Home').last);
        await tester.pumpAndSettle();
        final inherit = find.widgetWithText(
          CheckboxListTile,
          'Same color as its parent',
        );
        expect(tester.widget<CheckboxListTile>(inherit).value, isTrue);
        expect(find.text('Fern'), findsOneWidget);
        await tester.tap(find.byTooltip('Save'));
        await tester.pumpAndSettle();

        expect((await stored(tester, 'Garden')).content!.color, isNull);
        final fern = paletteText(
          tester.element(find.text('Garden')),
          PaletteColor.fern,
        );
        Color? hashOf(String name) => tester
            .widget<Icon>(
              find.descendant(
                of: find.widgetWithText(ListTile, name),
                matching: find.byIcon(LucideIcons.hash),
              ),
            )
            .color;
        expect(hashOf('Garden'), fern);

        await tester.tap(find.text('Garden'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Add task').last);
        await tester.pumpAndSettle();
        final chip = find.widgetWithText(QuickAddButton, 'Garden');
        expect(
          tester
              .widget<Icon>(
                find.descendant(of: chip, matching: find.byType(Icon)),
              )
              .color,
          fern,
        );
      });

      testWidgets("unticking the parent's colour keeps the colour shown as "
          "the sub-project's own (the developer's review, 9 Nov 2026)", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(() async {
          final home = await projects().save(
            const ProjectContent(name: 'Home', color: PaletteColor.fern),
          );
          await projects().save(
            ProjectContent(name: 'Garden', position: 2, parentId: home),
          );
        });
        projectRows.bringRemoteChanges();
        await goTab(tester, 'Browse');
        await tester.tap(find.text('Garden'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit project'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Same color as its parent'));
        await tester.pump();
        await tester.tap(find.byTooltip('Save'));
        await tester.pumpAndSettle();

        expect(
          (await stored(tester, 'Garden')).content!.color,
          PaletteColor.fern,
        );
      });

      testWidgets('a project is never offered as its own parent, nor its '
          'sub-projects', (tester) async {
        await start(tester, usedBefore: true);
        await seedProjects(tester);
        await goTab(tester, 'Browse');
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit project'));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, 'Edit project'), findsOneWidget);
        await tester.tap(find.text('Parent project'));
        await tester.pumpAndSettle();

        final sheet = find.byType(SheetScaffold);
        Finder offered(String name) =>
            find.descendant(of: sheet, matching: find.text(name));
        expect(offered('No parent'), findsOneWidget);
        expect(offered('Work'), findsOneWidget);
        expect(offered('Home'), findsNothing);
        expect(offered('Garden'), findsNothing);
      });

      testWidgets("Display's Reset returns to the layout the project was made "
          'with', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => projects().save(
            const ProjectContent(
              name: 'Roadmap',
              color: PaletteColor.fern,
              view: ProjectView(layout: ProjectLayout.board, completed: true),
              defaultView: ProjectView(layout: ProjectLayout.board),
            ),
          ),
        );
        projectRows.bringRemoteChanges();
        await goTab(tester, 'Browse');
        await tester.tap(find.text('Roadmap'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Display'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset all'));
        await tester.pumpAndSettle();

        final roadmap = (await stored(tester, 'Roadmap')).content!;
        expect(roadmap.view, const ProjectView(layout: ProjectLayout.board));
        expect(roadmap.color, PaletteColor.fern);
      });

      testWidgets('deleting a project names its sub-projects first and takes '
          'them with it, as Todoist', (tester) async {
        await start(tester, usedBefore: true);
        final ids = await seedProjects(tester);
        await seed(
          tester,
          TaskContent(title: 'Weed', projectId: ids['Garden']!),
        );
        await goTab(tester, 'Browse');
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete project'));
        await tester.pumpAndSettle();
        expect(find.textContaining('sub-projects Garden'), findsOneWidget);
        await tester.tap(find.text('Delete project').last);
        await tester.pumpAndSettle();

        final left = await tester.runAsync(projects().all);
        expect(
          [
            for (final p in left!)
              if (!p.inbox) p.content?.name,
          ],
          ['Work'],
        );
        expect(await tester.runAsync(() => tasks().all()), isEmpty);
      });
    });

    testWidgets("a project's screen washes in its own colour, as a "
        "studyset's in Learn; one without keeps Todo's strawberry", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      final projects = ProjectRepository.sealed(projectRows, keys);
      await tester.runAsync(() async {
        await projects.save(
          const ProjectContent(name: 'Garden', color: PaletteColor.pacific),
        );
        await projects.save(const ProjectContent(name: 'Plain'));
      });
      projectRows.bringRemoteChanges();
      await goTab(tester, 'Browse');

      await tester.tap(find.text('Garden'));
      await tester.pumpAndSettle();
      expect(
        ScreenColor.of(tester.element(find.byType(TopGradient).last)),
        PaletteColor.pacific.background,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Plain'));
      await tester.pumpAndSettle();
      expect(
        ScreenColor.of(tester.element(find.byType(TopGradient).last)),
        PaletteColor.strawberry.background,
      );
    });

    testWidgets("a task's sheet opens partway up, as Todoist's, its parts in "
        'rounded boxes and its priority, labels and deadline as chips; '
        "dragged up, it fills the window (the developer's review, 3 Nov "
        '2026)', (tester) async {
      await start(tester, usedBefore: true);
      await seed(tester, TaskContent(title: 'Pack', projectId: inbox()));
      await goTab(tester, 'Inbox');

      await tester.tap(find.text('Pack'));
      await tester.pumpAndSettle();

      final sheet = find.byType(DraggableScrollableSheet);
      expect(tester.getRect(sheet).top, greaterThan(900 * 0.3));
      for (final chip in ['Priority', 'Labels', 'Deadline']) {
        expect(find.widgetWithText(ActionChip, chip), findsOneWidget);
      }
      expect(find.text('Add sub-task'), findsOneWidget);

      await tester.drag(find.byKey(taskSheetHandleKey), const Offset(0, -700));
      await tester.pumpAndSettle();
      expect(tester.getRect(sheet).top, lessThan(80));
    });

    testWidgets("a task's sheet sets its priority, adds a sub-task the row "
        'counts, and deletes it with its sub-tasks after asking', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await seed(tester, TaskContent(title: 'Pack', projectId: inbox()));
      await goTab(tester, 'Inbox');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pack'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, 'Priority'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Priority 1'));
      await tester.pumpAndSettle();
      expect(find.text('Priority 1'), findsOneWidget);

      await tester.ensureVisible(find.text('Add sub-task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add sub-task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Socks');
      await tester.pump();
      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Sub-tasks 0/1'), findsOneWidget);
      // The sub-task added was brought into view above quick add's bar.
      await tester.ensureVisible(
        find.byTooltip('Task options', skipOffstage: false),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Task options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete task'));
      await tester.pumpAndSettle();
      expect(
        find.text('"Pack" is deleted with its sub-task, on all your devices.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Delete task').last);
      await tester.pumpAndSettle();

      expect(find.text('Pack'), findsNothing);
      expect(await tester.runAsync(() => tasks().all()), isEmpty);
    });

    group("a task's title in its sheet and pane (the developer's review, 10 "
        'Nov 2026)', () {
      testWidgets('a long one wraps over several lines, whole', (tester) async {
        await start(tester, usedBefore: true);
        const long =
            'Ask the landlord about the heating in the back room before the '
            'cold weather comes';
        await seed(tester, TaskContent(title: long, projectId: inbox()));
        await goTab(tester, 'Inbox');
        await tester.tap(find.text(long));
        await tester.pumpAndSettle();

        final field = find.byKey(taskTitleFieldKey);
        expect(tester.widget<TextField>(field).maxLines, isNull);
        final line = tester.getSize(find.byKey(taskTitleFieldKey)).height;
        await tester.enterText(field, 'Short');
        await tester.pump();
        expect(
          tester.getSize(find.byKey(taskTitleFieldKey)).height,
          lessThan(line - 20),
        );
      });

      testWidgets('a day and its recurrence typed are highlighted as quick '
          "add's, and set as it is saved, the title left without them", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seed(tester, TaskContent(title: 'Water', projectId: inbox()));
        await goTab(tester, 'Inbox');
        await tester.tap(find.text('Water'));
        await tester.pumpAndSettle();

        final field = find.byKey(taskTitleFieldKey);
        await tester.enterText(field, 'Water plants every monday');
        await tester.pump();
        final controller =
            tester.widget<TextField>(field).controller! as TitleController;
        expect(
          controller.tokens.map(
            (token) => controller.text.substring(token.start, token.end),
          ),
          ['every monday'],
        );

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        final content = (await tester.runAsync(
          () => tasks().all(),
        ))!.single.content!;
        expect(content.title, 'Water plants');
        expect(content.date?.repeat, isNotNull);
        expect(content.date!.day.weekday, DateTime.monday);
        expect(controller.text, 'Water plants');
      });

      testWidgets('a word tapped is kept as text, as in quick add', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seed(tester, TaskContent(title: 'Read', projectId: inbox()));
        await goTab(tester, 'Inbox');
        await tester.tap(find.text('Read'));
        await tester.pumpAndSettle();

        final field = find.byKey(taskTitleFieldKey);
        await tester.enterText(field, 'Read Tomorrow');
        await tester.pump();
        final controller =
            tester.widget<TextField>(field).controller! as TitleController;
        controller.keep(controller.tokens.single);
        await tester.pump();
        expect(controller.tokens, isEmpty);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        final content = (await tester.runAsync(
          () => tasks().all(),
        ))!.single.content!;
        expect(content.title, 'Read Tomorrow');
        expect(content.date, isNull);
      });

      testWidgets('a line break pasted becomes a space', (tester) async {
        await start(tester, usedBefore: true);
        await seed(tester, TaskContent(title: 'Call', projectId: inbox()));
        await goTab(tester, 'Inbox');
        await tester.tap(find.text('Call'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(taskTitleFieldKey), 'Call Anna\nnow');
        await tester.pump();
        expect(
          tester
              .widget<TextField>(find.byKey(taskTitleFieldKey))
              .controller!
              .text,
          'Call Anna now',
        );
      });
    });

    testWidgets("a task's sheet shows where it is, the project as an icon "
        'once tasks are above it, each step opening what it names', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      final list = await tester.runAsync(
        () => tasks().add(TaskContent(title: 'Shopping', projectId: inbox())),
      );
      final dairy = await tester.runAsync(
        () => tasks().add(
          TaskContent(title: 'Dairy', projectId: inbox(), parentId: list),
        ),
      );
      await seed(
        tester,
        TaskContent(title: 'Butter', projectId: inbox(), parentId: dairy),
      );
      await goTab(tester, 'Inbox');

      await tester.tap(find.text('Shopping').first);
      await tester.pumpAndSettle();
      final path = find.byKey(taskPathKey);
      expect(
        find.descendant(of: path, matching: find.text('Inbox')),
        findsOneWidget,
        reason: 'a task of its own names its project',
      );
      await tester.tap(find.text('Dairy').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Butter').last);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: path.last, matching: find.text('Inbox')),
        findsNothing,
        reason: 'the project an icon once tasks are above',
      );
      expect(
        find.descendant(
          of: path.last,
          matching: find.byIcon(LucideIcons.inbox),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: path.last, matching: find.text('Shopping')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: path.last, matching: find.text('Dairy')),
      );
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextField, 'Dairy'),
        findsWidgets,
        reason: 'the step opened in the sheet',
      );
    });

    testWidgets("a sub-task opens in its task's sheet, not in another over "
        'it; back returns to the task, a tap beside closes it (the '
        "developer's review, 4 Nov 2026)", (tester) async {
      await start(tester, usedBefore: true);
      final list = await tester.runAsync(
        () =>
            tasks().add(TaskContent(title: 'Grocery List', projectId: inbox())),
      );
      final dairy = await tester.runAsync(
        () => tasks().add(
          TaskContent(title: 'Dairy', projectId: inbox(), parentId: list),
        ),
      );
      await seed(
        tester,
        TaskContent(title: 'Milk', projectId: inbox(), parentId: dairy),
      );
      await goTab(tester, 'Inbox');

      await tester.tap(find.text('Grocery List').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dairy').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Milk').last);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Milk'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Dairy'), findsOneWidget);

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets("a task's menu says when it was added, duplicates it with its "
        'sub-tasks and hides its done ones, on every device', (tester) async {
      await start(tester, usedBefore: true);
      final pack = await tester.runAsync(
        () => tasks().add(TaskContent(title: 'Pack', projectId: inbox())),
      );
      await tester.runAsync(
        () => tasks().add(
          TaskContent(title: 'Socks', projectId: inbox(), parentId: pack),
        ),
      );
      await seed(
        tester,
        TaskContent(
          title: 'Passport',
          projectId: inbox(),
          parentId: pack,
          completedAt: DateTime(2026, 10, 30),
        ),
      );
      await goTab(tester, 'Inbox');
      await tester.tap(find.text('Pack'));
      await tester.pumpAndSettle();
      expect(find.text('Passport'), findsOneWidget);
      expect(find.byTooltip('Close'), findsNothing, reason: 'the menu instead');

      await tester.tap(find.byTooltip('Task options'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Added on '), findsOneWidget);
      await tester.tap(find.text('Hide done sub-tasks'));
      await tester.pumpAndSettle();
      expect(find.text('Passport'), findsNothing);
      final stored = await tester.runAsync(() => tasks().all());
      expect(
        stored!.firstWhere((t) => t.id == pack).content!.hideDoneSubTasks,
        isTrue,
      );

      await tester.tap(find.byTooltip('Task options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      final after = await tester.runAsync(() => tasks().all());
      expect(after!.where((t) => t.content?.title == 'Pack'), hasLength(2));
      expect(after.where((t) => t.content?.title == 'Socks'), hasLength(2));
    });

    testWidgets('on the desktop a task opens in a dialog, however narrow '
        'the window', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await start(tester, usedBefore: true);
      await seed(tester, TaskContent(title: 'Pack', projectId: inbox()));
      await goTab(tester, 'Inbox');

      await tester.tap(find.text('Pack'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets("a section's heading stays atop the list while its tasks "
        'scroll beneath it, until the next section pushes it away', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      final sections = SectionRepository.sealed(sectionRows, keys);
      final errands = await tester.runAsync(
        () => sections.add(SectionContent(name: 'Errands', projectId: inbox())),
      );
      await tester.runAsync(
        () => sections.add(
          SectionContent(name: 'Later', projectId: inbox(), position: 1),
        ),
      );
      sectionRows.bringRemoteChanges();
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => tasks().add(
            TaskContent(
              title: 'Errand $i',
              projectId: inbox(),
              sectionId: errands,
              position: i.toDouble(),
            ),
          ),
        );
      }
      taskRows.bringRemoteChanges();
      await tester.pumpAndSettle();
      await goTab(tester, 'Inbox');
      final heading = find.textContaining('Errands');
      final listTop = tester.getBottomLeft(find.byType(AppBar)).dy;

      await tester.drag(find.text('Errand 2'), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(find.text('Errand 0').hitTestable(), findsNothing);
      expect(heading, findsOneWidget);
      expect(tester.getTopLeft(heading).dy, greaterThanOrEqualTo(listTop));
      expect(tester.getTopLeft(heading).dy, lessThan(listTop + 40));
    });

    group('choosing tasks (D14)', () {
      Future<void> seedToday(WidgetTester tester, List<String> titles) async {
        final today = Day.of(DateTime.now());
        for (final title in titles) {
          await seed(
            tester,
            TaskContent(
              title: title,
              projectId: inbox(),
              date: TaskDate(today),
            ),
          );
        }
      }

      Finder row(String title) => find.widgetWithText(ListTile, title);

      testWidgets('a right click on a task opens its menu, which sets its '
          "priority and moves it (the developer's review, 9 Nov 2026)", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => ProjectRepository.sealed(projectRows, keys).save(
            const ProjectContent(name: 'Garden', color: PaletteColor.fern),
          ),
        );
        projectRows.bringRemoteChanges();
        await seedToday(tester, ['Water plants', 'Cook']);

        await tester.tap(row('Water plants'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing, reason: 'no sheet');
        for (final entry in [
          'Mark as done',
          'Date',
          'Move to',
          'Labels',
          'Priority',
          'Deadline',
          'Duplicate',
          'Delete task',
        ]) {
          expect(find.text(entry), findsOneWidget, reason: entry);
        }
        await tester.tap(find.text('Priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Priority 2'));
        await tester.pumpAndSettle();

        await tester.tap(row('Water plants'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move to'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Garden'));
        await tester.pumpAndSettle();

        final stored = await tester.runAsync(() => tasks().all());
        final water = stored!.singleWhere(
          (task) => task.content!.title == 'Water plants',
        );
        expect(water.content!.priority, Priority.p2);
        expect(water.content!.projectId, isNot(inbox()));
        expect(
          stored
              .singleWhere((task) => task.content!.title == 'Cook')
              .content!
              .priority,
          Priority.none,
          reason: 'only the task clicked',
        );
        expect(find.text('1 task selected'), findsNothing, reason: 'none');
      });

      testWidgets("a task's menu deletes it after asking (the developer's "
          'review, 9 Nov 2026)', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants']);

        await tester.tap(row('Water plants'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete task'));
        await tester.pumpAndSettle();
        expect(find.text('Delete the task?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Delete task'));
        await tester.pumpAndSettle();

        expect(find.text('Water plants'), findsNothing);
        expect(await tester.runAsync(() => tasks().all()), isEmpty);
      });

      testWidgets('a row swiped right is chosen and a tap chooses another; '
          "the bar of what to do with them takes the navigation bar's "
          'place, and sets their priority', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants', 'Post letter', 'Cook']);

        await tester.drag(row('Water plants'), const Offset(500, 0));
        await tester.pumpAndSettle();

        expect(find.text('1 task selected'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byTooltip('Add task'), findsNothing);
        expect(find.text('Water plants'), findsOneWidget, reason: 'kept');
        // Its colour is painted on the row's own box, inside the list, not
        // on the screen below it, where it showed under the pinned week
        // strip as the list scrolled (the developer's review, 3 Nov 2026).
        final surface = find
            .ancestor(
              of: find.widgetWithText(ListTile, 'Water plants'),
              matching: find.byType(Material),
            )
            .first;
        expect(
          find.ancestor(of: surface, matching: find.byType(TaskTile)),
          findsOneWidget,
        );

        await tester.tap(row('Post letter'));
        await tester.pumpAndSettle();
        expect(find.text('2 tasks selected'), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing, reason: 'no sheet');

        await tester.tap(find.byTooltip('Priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Priority 1'));
        await tester.pumpAndSettle();

        expect(find.text('2 tasks selected'), findsNothing, reason: 'ended');
        expect(find.byType(NavigationBar), findsOneWidget);
        final stored = await tester.runAsync(() => tasks().all());
        expect(
          {
            for (final task in stored!)
              task.content!.title: task.content!.priority,
          },
          {
            'Water plants': Priority.p1,
            'Post letter': Priority.p1,
            'Cook': Priority.none,
          },
        );
      });

      testWidgets("Select tasks from Today's menu; a tap chooses, again lets "
          'go, and the arrow stops choosing, changing nothing', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants']);

        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Select tasks'));
        await tester.pumpAndSettle();
        expect(find.text('Select tasks'), findsOneWidget, reason: 'the title');
        expect(
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, LucideIcons.flag),
              )
              .onPressed,
          isNull,
          reason: 'none chosen yet',
        );

        await tester.tap(row('Water plants'));
        await tester.pumpAndSettle();
        expect(find.text('1 task selected'), findsOneWidget);
        await tester.tap(row('Water plants'));
        await tester.pumpAndSettle();
        expect(find.text('Select tasks'), findsOneWidget);

        await tester.tap(find.byTooltip('Stop selecting'));
        await tester.pumpAndSettle();
        expect(find.byType(NavigationBar), findsOneWidget);
        await tester.tap(row('Water plants'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(taskPathKey),
          findsOneWidget,
          reason: 'a tap opens the task again',
        );
      });

      testWidgets('a row swiped left asks for its date', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants']);

        await tester.drag(row('Water plants'), const Offset(-500, 0));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'Tomorrow').last);
        await tester.pumpAndSettle();

        expect(find.text('Water plants'), findsNothing, reason: 'off Today');
        final stored = await tester.runAsync(() => tasks().all());
        expect(
          stored!.single.content?.date?.day,
          Day.of(DateTime.now()).plus(1),
        );
      });

      testWidgets('Delete asks first and keeps them when the person changes '
          'their mind; Complete can be undone', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants', 'Post letter']);
        await tester.drag(row('Water plants'), const Offset(500, 0));
        await tester.pumpAndSettle();
        await tester.tap(row('Post letter'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete 2 tasks'));
        await tester.pumpAndSettle();
        expect(find.text('Delete the tasks?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('2 tasks selected'), findsOneWidget);
        expect(await tester.runAsync(() => tasks().all()), hasLength(2));

        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Complete 2 tasks'));
        await tester.pumpAndSettle();
        expect(find.text('Water plants'), findsNothing);
        expect(find.text('2 tasks done'), findsOneWidget);
        expect(felt, ['tick'], reason: 'once for both');
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(find.text('Water plants'), findsOneWidget);
        expect(find.text('Post letter'), findsOneWidget);
      });

      /// Chooses [titles], one swiped and the others tapped.
      Future<void> choose(WidgetTester tester, List<String> titles) async {
        await tester.drag(row(titles.first), const Offset(500, 0));
        await tester.pumpAndSettle();
        for (final title in titles.skip(1)) {
          await tester.tap(row(title));
          await tester.pumpAndSettle();
        }
      }

      /// Picks [item] from the bar's ⋮ menu.
      Future<void> more(WidgetTester tester, String item) async {
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(item));
        await tester.pumpAndSettle();
      }

      testWidgets('Delete takes them off at once, before the device has '
          'written it, and together', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants', 'Post letter', 'Cook']);
        await choose(tester, ['Water plants', 'Post letter']);
        final hold = taskRows.holdWrites = Completer<void>();
        taskRows.reads = 0;

        await more(tester, 'Delete 2 tasks');
        await tester.tap(find.text('Delete 2 tasks').last);
        await tester.pumpAndSettle();

        expect(find.text('Water plants'), findsNothing);
        expect(find.text('Post letter'), findsNothing);
        expect(find.text('Cook'), findsOneWidget);
        expect(taskRows.byId, hasLength(3), reason: 'not written yet');

        hold.complete();
        await tester.pumpAndSettle();
        expect(taskRows.byId, hasLength(1));
        expect(find.text('Water plants'), findsNothing);
        expect(
          taskRows.reads,
          lessThanOrEqualTo(3),
          reason: 'read once to delete, and by the screen after',
        );
      });

      testWidgets('Complete shows them done at once; where the device '
          "can't keep it, they are open again and a snack bar says so, "
          'with no Undo', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants', 'Post letter']);
        await choose(tester, ['Water plants', 'Post letter']);
        final hold = taskRows.holdWrites = Completer<void>();
        taskRows.failWrites = Exception('The disk is full');

        await more(tester, 'Complete 2 tasks');
        expect(find.text('Water plants'), findsNothing, reason: 'at once');
        expect(find.text('2 tasks selected'), findsNothing);

        hold.complete();
        await tester.pumpAndSettle();
        expect(find.text('Water plants'), findsOneWidget);
        expect(find.text('Post letter'), findsOneWidget);
        expect(
          find.text(
            "That wasn't saved, so your tasks are as they were. Try again.",
          ),
          findsOneWidget,
        );
        expect(find.text('Undo'), findsNothing);
      });

      testWidgets("a task's check fills at once; where the device can't "
          'keep it, the task is open again, with a snack bar', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants']);
        final hold = taskRows.holdWrites = Completer<void>();

        await tester.tap(find.byTooltip('Mark as done'));
        await tester.pump();
        expect(find.text('Water plants'), findsNothing, reason: 'at once');
        expect(
          (await tester.runAsync(() => tasks().all()))!
              .single
              .content!
              .completed,
          isFalse,
          reason: 'not written yet',
        );

        taskRows.failWrites = Exception('The disk is full');
        hold.complete();
        await tester.pumpAndSettle();
        expect(find.text('Water plants'), findsOneWidget);
        expect(
          find.text(
            "That wasn't saved, so your tasks are as they were. Try again.",
          ),
          findsOneWidget,
        );
        expect(find.text('Task done'), findsNothing);
      });

      testWidgets("a task's check kept offers Undo though its row went "
          'while it was written, as on a device (the developer missed it, '
          '17 Nov 2026)', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants']);
        final hold = taskRows.holdWrites = Completer<void>();

        await tester.tap(find.byTooltip('Mark as done'));
        await tester.pump();
        expect(find.text('Water plants'), findsNothing, reason: 'at once');
        hold.complete();
        await tester.pumpAndSettle();
        expect(find.text('Task done'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(find.text('Water plants'), findsOneWidget);
      });

      testWidgets("a task's check kept offers Undo, as before", (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants']);

        await tester.tap(find.byTooltip('Mark as done'));
        await tester.pumpAndSettle();
        expect(find.text('Water plants'), findsNothing);
        expect(find.text('Task done'), findsOneWidget);
        expect(
          (await tester.runAsync(() => tasks().all()))!
              .single
              .content!
              .completed,
          isTrue,
        );
      });

      testWidgets("a row swiped is chosen in the Inbox too, which a project's "
          'menu also starts', (tester) async {
        await start(tester, usedBefore: true);
        await seedToday(tester, ['Water plants']);
        await tester.drag(row('Water plants'), const Offset(500, 0));
        await tester.pumpAndSettle();
        expect(find.text('1 task selected'), findsOneWidget);

        await tester.tap(find.byTooltip('Stop selecting'));
        await tester.pumpAndSettle();
        await goTab(tester, 'Inbox');
        await tester.drag(row('Water plants'), const Offset(500, 0));
        await tester.pumpAndSettle();
        expect(find.text('1 task selected'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        await tester.tap(find.byTooltip('Stop selecting'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Select tasks'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Stop selecting'), findsOneWidget);
      });
    });

    group('dragging (D16)', () {
      Finder row(String title) => find.widgetWithText(ListTile, title);

      Future<Map<String, TaskContent>> stored(WidgetTester tester) async {
        final all = await tester.runAsync(() => tasks().all());
        return {for (final task in all!) task.content!.title: task.content!};
      }

      /// The Inbox holding [titles] in their order.
      Future<void> inboxOf(WidgetTester tester, List<String> titles) async {
        await start(tester, usedBefore: true);
        for (final (index, title) in titles.indexed) {
          await seed(
            tester,
            TaskContent(
              title: title,
              projectId: inbox(),
              position: index.toDouble(),
            ),
          );
        }
        await goTab(tester, 'Inbox');
      }

      /// Moves a pressed pointer from [from] to [to] in steps, held first
      /// where [hold], and lets go.
      Future<void> dragFrom(
        WidgetTester tester,
        Offset from,
        Offset to, {
        bool hold = true,
        bool mouse = false,
      }) async {
        final TestGesture gesture;
        if (mouse) {
          // A mouse hovers over the row before it is pressed, and moves a
          // little while pressed: its slop is a pixel, a finger's 18.
          gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
          await gesture.addPointer(location: from);
          await tester.pump();
          await gesture.down(from);
          await gesture.moveBy(const Offset(3, 0));
          await tester.pump(const Duration(milliseconds: 100));
        } else {
          gesture = await tester.startGesture(from);
        }
        if (hold) {
          await tester.pump(
            kLongPressTimeout + const Duration(milliseconds: 50),
          );
        }
        for (var step = 1; step <= 10; step++) {
          await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }

      List<String> order(WidgetTester tester, List<String> titles) =>
          [...titles]..sort(
            (a, b) => tester
                .getCenter(row(a))
                .dy
                .compareTo(tester.getCenter(row(b)).dy),
          );

      testWidgets("in a task's sheet, a sub-task held and dropped on the "
          'upper half of another goes before it, still its sub-task (the '
          "developer's review, 10 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        final pack = (await tester.runAsync(
          () => tasks().add(TaskContent(title: 'Pack', projectId: inbox())),
        ))!;
        for (final (index, title) in ['Alpha', 'Bravo', 'Charlie'].indexed) {
          await seed(
            tester,
            TaskContent(
              title: title,
              projectId: inbox(),
              parentId: pack,
              position: index.toDouble(),
            ),
          );
        }
        await goTab(tester, 'Inbox');
        await tester.tap(find.text('Pack'));
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(taskSheetHandleKey),
          const Offset(0, -700),
        );
        await tester.pumpAndSettle();
        Finder inSheet(String title) => find.descendant(
          of: find.byType(DraggableScrollableSheet),
          matching: row(title),
        );

        await dragFrom(
          tester,
          tester.getCenter(inSheet('Charlie')),
          tester.getTopLeft(inSheet('Alpha')) + const Offset(100, 6),
        );

        final after = await stored(tester);
        expect(after['Charlie']!.position, lessThan(after['Alpha']!.position));
        expect(after['Charlie']!.parentId, pack);
        final ys = [
          for (final title in ['Charlie', 'Alpha', 'Bravo'])
            tester.getCenter(inSheet(title)).dy,
        ];
        expect(ys, orderedEquals([...ys]..sort()));
      });

      for (final hold in [false, true]) {
        testWidgets('with a mouse, a row drags as soon as it moves, a '
            "wobble and all, never swiped (the developer's, 16 Nov 2026; "
            'held: $hold)', (tester) async {
          await inboxOf(tester, ['Alpha', 'Bravo', 'Charlie']);

          await dragFrom(
            tester,
            tester.getCenter(row('Charlie')),
            tester.getTopLeft(row('Alpha')) + const Offset(100, 6),
            hold: hold,
            mouse: true,
          );

          expect(order(tester, ['Alpha', 'Bravo', 'Charlie']), [
            'Charlie',
            'Alpha',
            'Bravo',
          ]);
        });
      }

      testWidgets('a row held and dropped on the upper half of another goes '
          'before it, which can be undone', (tester) async {
        await inboxOf(tester, ['Alpha', 'Bravo', 'Charlie']);

        await dragFrom(
          tester,
          tester.getCenter(row('Charlie')),
          tester.getTopLeft(row('Alpha')) + const Offset(100, 6),
        );

        expect(order(tester, ['Alpha', 'Bravo', 'Charlie']), [
          'Charlie',
          'Alpha',
          'Bravo',
        ]);
        final after = await stored(tester);
        expect(after['Charlie']!.position, lessThan(after['Alpha']!.position));

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(order(tester, ['Alpha', 'Bravo', 'Charlie']), [
          'Alpha',
          'Bravo',
          'Charlie',
        ]);
      });

      testWidgets('dropped below another a little to the right, a row becomes '
          'its sub-task; straight down, it stays a task beside it', (
        tester,
      ) async {
        await inboxOf(tester, ['Alpha', 'Bravo', 'Charlie']);

        // Straight: after Bravo, still a task of its own.
        await dragFrom(
          tester,
          tester.getCenter(row('Alpha')),
          tester.getBottomLeft(row('Bravo')) +
              Offset(tester.getCenter(row('Alpha')).dx, -6),
        );
        expect((await stored(tester))['Alpha']!.parentId, isNull);
        expect(order(tester, ['Alpha', 'Bravo', 'Charlie']), [
          'Bravo',
          'Alpha',
          'Charlie',
        ]);

        final from = tester.getCenter(row('Charlie'));
        await dragFrom(
          tester,
          from,
          Offset(from.dx + 80, tester.getBottomLeft(row('Bravo')).dy - 6),
        );
        final after = await stored(tester);
        expect(after['Charlie']!.parentId, isNotNull);
        final bravo = (await tester.runAsync(() => tasks().all()))!
            .singleWhere((task) => task.content!.title == 'Bravo');
        expect(after['Charlie']!.parentId, bravo.id);
        expect(row('Charlie'), findsNothing, reason: "in Bravo's sheet now");
        expect(find.text('0/1'), findsOneWidget);
      });

      testWidgets("dropped on a section's heading, a row goes first in it", (
        tester,
      ) async {
        await inboxOf(tester, ['Alpha']);
        await tester.runAsync(
          () => SectionRepository.sealed(
            sectionRows,
            keys,
          ).add(SectionContent(name: 'Errands', projectId: inbox())),
        );
        sectionRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        final heading = find.widgetWithText(ListTile, 'Errands  0');

        await dragFrom(
          tester,
          tester.getCenter(row('Alpha')),
          tester.getBottomLeft(heading) + const Offset(100, -6),
        );

        final sections = await tester.runAsync(
          () => SectionRepository.sealed(sectionRows, keys).all(),
        );
        expect(
          (await stored(tester))['Alpha']!.sectionId,
          sections!.single.id,
        );
      });

      testWidgets('the add button dropped below a row adds the task there; '
          'dropped back on its place, an ×, nothing', (tester) async {
        await inboxOf(tester, ['Alpha', 'Bravo']);
        final button = tester.getCenter(find.byTooltip('Add task'));

        await dragFrom(
          tester,
          button,
          tester.getBottomLeft(row('Alpha')) + const Offset(100, -6),
          hold: false,
        );
        await tester.enterText(find.byKey(quickAddTitleKey), 'Between');
        await tester.pump();
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        expect(order(tester, ['Alpha', 'Bravo', 'Between']), [
          'Alpha',
          'Between',
          'Bravo',
        ]);

        final gesture = await tester.startGesture(button);
        final away = button - const Offset(0, 200);
        for (final (from, to) in [(button, away), (away, button)]) {
          for (var step = 1; step <= 5; step++) {
            await gesture.moveTo(Offset.lerp(from, to, step / 5)!);
            await tester.pump();
          }
          expect(find.byKey(AddTaskButton.cancelKey), findsOneWidget);
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byKey(quickAddTitleKey), findsNothing);
      });

      testWidgets('a row of Upcoming held and dropped on another day moves '
          'there, its time kept, which can be undone', (tester) async {
        final today = Day.of(DateTime.now());
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(
            title: 'Water plants',
            projectId: inbox(),
            date: TaskDate(today, time: 23 * 60 + 30),
          ),
        );
        await goTab(tester, 'Upcoming');
        final day = find.byTooltip(RegExp('^Add a task on .*Tomorrow'));

        await dragFrom(
          tester,
          tester.getCenter(row('Water plants')),
          tester.getCenter(day) - const Offset(200, 0),
        );

        expect(
          (await stored(tester))['Water plants']!.date,
          TaskDate(today.plus(1), time: 23 * 60 + 30),
        );
        expect(find.textContaining('Moved to'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(
          (await stored(tester))['Water plants']!.date,
          TaskDate(today, time: 23 * 60 + 30),
        );
      });

      testWidgets('the add button dropped on a day in Upcoming adds a task '
          'for that day', (tester) async {
        final tomorrow = Day.of(DateTime.now()).plus(1);
        await start(tester, usedBefore: true);
        await goTab(tester, 'Upcoming');
        final button = tester.getCenter(find.byTooltip('Add task'));
        final day = find.byTooltip(RegExp('^Add a task on .*Tomorrow'));
        expect(day, findsOneWidget);

        await dragFrom(
          tester,
          button,
          tester.getCenter(day) - const Offset(200, 0),
          hold: false,
        );
        await tester.enterText(find.byKey(quickAddTitleKey), 'Later');
        await tester.pump();
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();

        expect((await stored(tester))['Later']!.date?.day, tomorrow);
      });
    });

    testWidgets('Upcoming lists the days ahead, the empty ones too', (
      tester,
    ) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Dentist',
          projectId: inbox(),
          date: TaskDate(today.plus(2)),
        ),
      );
      await goTab(tester, 'Upcoming');
      await tester.pumpAndSettle();

      expect(find.textContaining('Today'), findsWidgets);
      expect(find.textContaining('Tomorrow'), findsWidgets);
      expect(find.text('Dentist'), findsOneWidget);
    });

    testWidgets("search, from any tab's app bar, finds tasks and projects "
        'as typed; a task found opens, back returns to the tab', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await seed(
        tester,
        TaskContent(
          title: 'Buy oat milk',
          projectId: inbox(),
          description: noteOf('From the Café'),
        ),
      );
      await seed(tester, TaskContent(title: 'Call Anna', projectId: inbox()));
      await goTab(tester, 'Upcoming');

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Search runs on this device'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'cafe oat');
      await tester.pumpAndSettle();
      expect(find.text('Buy oat milk'), findsOneWidget);
      expect(find.text('Call Anna'), findsNothing);

      await tester.enterText(find.byType(TextField), 'nothing like it');
      await tester.pumpAndSettle();
      expect(find.text('Nothing found for “nothing like it”.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'inb');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Inbox'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'anna');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Call Anna'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Call Anna'), findsOneWidget);
      await closeTaskSheet(tester);
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(WeekStrip), findsOneWidget, reason: 'Upcoming again');
    });

    group("a task's view by the window's class, in the route (the "
        "developer's, 16 Nov 2026)", () {
      /// Where the router is.
      Uri location(WidgetTester tester) => GoRouter.of(
        tester.element(find.byType(MyrmexShell)),
      ).routerDelegate.currentConfiguration.uri;

      /// Milk's ID, seeded into the Inbox and shown there, the window
      /// [width] wide.
      Future<String> milk(WidgetTester tester, {double width = 412}) async {
        await start(tester, usedBefore: true);
        await seed(tester, TaskContent(title: 'Milk', projectId: inbox()));
        await goTab(tester, 'Inbox');
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpAndSettle();
        final all = await tester.runAsync(() => tasks().all());
        return all!.single.id;
      }

      final titleField = find.widgetWithText(TextField, 'Milk');

      /// Adds Bread through quick add, which stays open.
      Future<void> addBread(WidgetTester tester) async {
        await tester.tap(find.byTooltip('Add task'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(quickAddTitleKey), 'Bread');
        await tester.pump();
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();
      }

      final addedInQuickAdd = find.descendant(
        of: find.byType(QuickAddBar),
        matching: find.text('Task added'),
      );

      testWidgets('from medium windows on, quick add says a task was added, '
          "and Open opens it (the developer's, 16 Nov 2026)", (tester) async {
        await milk(tester, width: 700);
        await addBread(tester);
        expect(addedInQuickAdd, findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(QuickAddBar),
            matching: find.text('Open'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(QuickAddBar), findsNothing);
        expect(find.widgetWithText(TextField, 'Bread'), findsOneWidget);
        expect(find.byType(Dialog), findsOneWidget);
        final bread = (await tester.runAsync(() => tasks().all()))!
            .singleWhere((task) => task.content?.title == 'Bread');
        expect(location(tester).queryParameters['task'], bread.id);
      });

      testWidgets('it goes after six seconds', (tester) async {
        await milk(tester, width: 1200);
        await addBread(tester);
        expect(addedInQuickAdd, findsOneWidget);

        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
        expect(addedInQuickAdd, findsNothing);
      });

      testWidgets('on a phone the list shows the task instead', (tester) async {
        await milk(tester);
        await addBread(tester);
        expect(addedInQuickAdd, findsNothing);
      });

      for (final (width, form) in [
        (412.0, 'a sheet'),
        (700.0, 'a dialog'),
        (1200.0, 'the pane'),
      ]) {
        testWidgets('${width.toInt()} wide, it opens in $form, named in the '
            'route, and back closes it', (tester) async {
          final id = await milk(tester, width: width);

          await tester.tap(find.text('Milk'));
          await tester.pumpAndSettle();
          expect(titleField, findsOneWidget);
          expect(
            find.byType(BottomSheet),
            width < 600 ? findsOne : findsNothing,
          );
          expect(
            find.byType(Dialog),
            width >= 600 && width < 840 ? findsOne : findsNothing,
          );
          expect(location(tester).path, MyrmexPaths.inbox);
          expect(location(tester).queryParameters['task'], id);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(titleField, findsNothing);
          expect(location(tester).queryParameters, isNot(contains('task')));
          expect(location(tester).path, MyrmexPaths.inbox);
        });
      }

      testWidgets('open, it moves to the form of the window as it is '
          'resized, what was typed kept', (tester) async {
        final id = await milk(tester);
        await tester.tap(find.text('Milk'));
        await tester.pumpAndSettle();
        await tester.enterText(titleField, 'Oat milk');
        await tester.pumpAndSettle();
        final oat = find.widgetWithText(TextField, 'Oat milk');

        tester.view.physicalSize = const Size(700, 900);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(Dialog), findsOneWidget);
        expect(oat, findsOneWidget);

        tester.view.physicalSize = const Size(1200, 900);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(VerticalDivider), findsOneWidget);
        expect(oat, findsOneWidget);

        tester.view.physicalSize = const Size(412, 900);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(oat, findsOneWidget);
        expect(location(tester).queryParameters['task'], id);
      });

      group('the pane only where the room beside the rail or sidebar is '
          "840 dp wide, else a dialog (the developer's decision of 17 Nov "
          '2026)', () {
        /// Whether the open task shows in the pane, else in a dialog.
        bool inPane() {
          final dialog = find.byType(Dialog).evaluate().isNotEmpty;
          final pane = find.byType(SidePane).evaluate().isNotEmpty;
          expect(dialog != pane, isTrue, reason: 'one form at a time');
          return pane;
        }

        /// How wide the room beside the rail or sidebar is.
        double room(WidgetTester tester) =>
            tester.getSize(find.byType(TaskPane)).width;

        /// Opens the sidebar from the rail.
        Future<void> openSidebar(WidgetTester tester) async {
          await tester.tap(find.byTooltip('Open sidebar'));
          await tester.pumpAndSettle();
        }

        /// Opens Milk, and closes it again with back.
        Future<bool> milkInPane(WidgetTester tester) async {
          await tester.tap(find.text('Milk').first);
          await tester.pumpAndSettle();
          expect(titleField, findsOneWidget);
          final pane = inPane();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(titleField, findsNothing);
          return pane;
        }

        testWidgets('918 wide: a dialog with the sidebar open, and a dialog '
            'with it closed too, the rail leaving 826', (tester) async {
          await milk(tester, width: 918);
          expect(room(tester), 826);
          expect(await milkInPane(tester), isFalse);

          await openSidebar(tester);
          expect(room(tester), lessThan(840));
          expect(await milkInPane(tester), isFalse);
        });

        testWidgets('1000 wide, the sidebar opened or closed moves an open '
            'task between the pane and a dialog', (tester) async {
          await milk(tester, width: 1000);
          await tester.tap(find.text('Milk'));
          await tester.pumpAndSettle();
          expect(room(tester), greaterThanOrEqualTo(840));
          expect(inPane(), isTrue);

          await openSidebar(tester);
          expect(room(tester), lessThan(840));
          expect(inPane(), isFalse);
          expect(titleField, findsOneWidget);
        });

        testWidgets('1400 wide: the pane, the sidebar open or not', (
          tester,
        ) async {
          await milk(tester, width: 1400);
          await tester.tap(find.text('Milk'));
          await tester.pumpAndSettle();
          expect(inPane(), isTrue);

          await tester.tap(find.byTooltip('Open sidebar'));
          await tester.pumpAndSettle();
          expect(room(tester), greaterThanOrEqualTo(840));
          expect(inPane(), isTrue);
        });

        testWidgets('resized, it follows the room, what was typed kept', (
          tester,
        ) async {
          await milk(tester, width: 1400);
          await tester.tap(find.text('Milk'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Open sidebar'));
          await tester.pumpAndSettle();
          await tester.enterText(titleField, 'Oat milk');
          await tester.pumpAndSettle();

          tester.view.physicalSize = const Size(1000, 900);
          await tester.pumpAndSettle();
          expect(inPane(), isFalse, reason: '1000 less the sidebar');
          expect(find.widgetWithText(TextField, 'Oat milk'), findsOneWidget);

          tester.view.physicalSize = const Size(1400, 900);
          await tester.pumpAndSettle();
          expect(inPane(), isTrue);
          expect(find.widgetWithText(TextField, 'Oat milk'), findsOneWidget);
        });
      });

      testWidgets('a link naming a task opens it over its screen', (
        tester,
      ) async {
        final id = await milk(tester, width: 700);

        GoRouter.of(
          tester.element(find.byType(MyrmexShell)),
        ).go('${MyrmexPaths.inbox}?task=$id');
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(titleField, findsOneWidget);
      });

      testWidgets('closed with a tap beside it, it leaves the route', (
        tester,
      ) async {
        await milk(tester, width: 700);
        await tester.tap(find.text('Milk'));
        await tester.pumpAndSettle();

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(titleField, findsNothing);
        expect(location(tester).queryParameters, isNot(contains('task')));
      });

      testWidgets('opened from Search beside the pane, Search stays', (
        tester,
      ) async {
        await milk(tester, width: 1200);
        await tester.tap(find.byTooltip('Search'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'milk');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Milk').last);
        await tester.pumpAndSettle();
        expect(titleField, findsOneWidget);
        expect(
          find.textContaining('Search runs on this device'),
          findsNothing,
          reason: 'results shown',
        );
        expect(find.widgetWithText(TextField, 'milk'), findsOneWidget);
      });
    });

    testWidgets('from expanded windows on, a task opens beside the list, '
        'another in its place, and closes again; below, in a sheet', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await seed(tester, TaskContent(title: 'Milk', projectId: inbox()));
      await seed(tester, TaskContent(title: 'Bread', projectId: inbox()));
      await goTab(tester, 'Inbox');
      tester.view.physicalSize = const Size(1300, 900);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Milk'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Milk'), findsOneWidget);
      expect(find.text('Bread'), findsOneWidget, reason: 'the list stays');

      await tester.enterText(
        find.widgetWithText(TextField, 'Milk'),
        'Oat milk',
      );
      await tester.tap(find.text('Bread'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Bread'), findsOneWidget);
      final stored = await tester.runAsync(() => tasks().all());
      expect(
        {for (final task in stored!) task.content?.title},
        {'Oat milk', 'Bread'},
        reason: 'what was typed is kept as another opens',
      );

      // An x beside the menu closes the pane, the menu no longer (the
      // developer's review, 9 Nov 2026).
      await tester.tap(find.byTooltip('Task options'));
      await tester.pumpAndSettle();
      expect(find.text('Close'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(VerticalDivider), findsNothing);

      tester.view.physicalSize = const Size(412, 900);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bread'));
      await tester.pumpAndSettle();
      expect(find.byType(VerticalDivider), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets(
      "Upcoming's week strip starts on this week, none before; a week "
      'ahead picked, the agenda scrolls to it',
      (tester) async {
        final today = Day.of(DateTime.now());
        await start(tester, usedBefore: true);
        await goTab(tester, 'Upcoming');
        final firstWeekday = MaterialLocalizations.of(
          tester.element(find.byType(WeekStrip)),
        ).firstDayOfWeekIndex;
        final later = WeekStrip.weekOf(today, firstWeekday).plus(21);
        await seed(
          tester,
          TaskContent(
            title: 'Haircut',
            projectId: inbox(),
            date: TaskDate(later),
          ),
        );
        double top(Finder finder) => tester.getRect(finder).top;
        expect(find.byKey(WeekStrip.dayKey(today)), findsOneWidget);
        expect(find.byKey(WeekStrip.dayKey(later)), findsNothing);
        expect(
          top(find.text('Haircut')),
          greaterThan(900),
          reason: 'far below',
        );
        expect(find.byTooltip('Previous week'), findsOneWidget);
        expect(
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, LucideIcons.chevronLeft),
              )
              .onPressed,
          isNull,
          reason: 'no week before this one',
        );

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byTooltip('Following week'));
          await tester.pumpAndSettle();
        }

        expect(find.byKey(WeekStrip.dayKey(later)), findsOneWidget);
        expect(
          tester.getSemantics(find.byKey(WeekStrip.dayKey(later))),
          isSemantics(isSelected: true, isButton: true, hasSelectedState: true),
        );
        expect(top(find.text('Haircut')), lessThan(600), reason: 'scrolled to');
      },
    );
    group('Settings of tasks and reminders (D4)', () {
      Future<void> choose(
        WidgetTester tester,
        String setting,
        String value,
      ) async {
        // Settings run on below the screen since the look's second row.
        await tester.ensureVisible(find.text(setting));
        await tester.pumpAndSettle();
        await tester.tap(find.text(setting));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, value).last);
        await tester.pumpAndSettle();
      }

      Future<MyrmexSettings> stored(WidgetTester tester) async =>
          (await tester.runAsync(
            () => SettingsRepository.sealed(settingsRows, keys).read(),
          ))!;

      testWidgets('what a setting does stays behind its question mark until '
          "asked (the developer's review, 3 Nov 2026)", (tester) async {
        await start(tester, usedBefore: true);
        await openSettings(tester);
        const hint = 'Open them again when a recurring task is done';
        expect(find.text(hint), findsNothing);
        expect(
          find.textContaining('unless it has reminders of its own'),
          findsNothing,
        );

        final help = find.descendant(
          of: find.widgetWithText(SwitchListTile, 'Reset sub-tasks'),
          matching: find.byType(HelpButton),
        );
        await tester.ensureVisible(help);
        await tester.pumpAndSettle();
        await tester.tap(help);
        await tester.pumpAndSettle();
        expect(find.text(hint), findsOneWidget);
      });

      testWidgets('Tasks and Reminders come before the account; a week '
          "started on Sunday starts Upcoming's strip on it, kept for every "
          'device', (tester) async {
        await start(tester, usedBefore: true);
        await openSettings(tester);
        final order = [
          'Sync',
          'Tasks',
          'Reminders',
          'Account',
        ].map((text) => tester.getTopLeft(find.text(text)).dy).toList();
        expect(order, [...order]..sort());
        expect(find.text('As the language has it'), findsOneWidget);

        await choose(tester, 'Start the week on', 'Sunday');
        expect((await stored(tester)).tasks.weekStart, DateTime.sunday);
        expect(find.text('Sunday'), findsOneWidget);

        await tester.tap(find.text('Reset sub-tasks'));
        await tester.pumpAndSettle();
        expect((await stored(tester)).tasks.resetSubTasks, isFalse);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await goTab(tester, 'Upcoming');
        final sunday = WeekStrip.weekOf(Day.of(DateTime.now()), 0);
        expect(find.byKey(WeekStrip.dayKey(sunday)), findsOneWidget);
        expect(
          find.byKey(WeekStrip.dayKey(sunday.plus(7))),
          findsNothing,
          reason: 'the week ends on Saturday',
        );
      });

      testWidgets("a desktop's chime of a task done is turned off in Tasks, "
          'for the device; a phone, which ticks, is offered none', (
        tester,
      ) async {
        await start(tester, usedBefore: true);
        await openSettings(tester);
        expect(find.text('Sound when done'), findsNothing);

        await tester.pumpWidget(const SizedBox());
        completion = CompletionFeedback(
          sounds: true,
          tick: () async => felt.add('tick'),
          chime: () async => felt.add('chime'),
        );
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(title: 'Water plants', projectId: inbox()),
        );
        await goTab(tester, 'Inbox');
        await tester.tap(find.byTooltip('Mark as done'));
        await tester.pumpAndSettle();
        expect(felt, ['chime']);
        // The undo's snack bar gone first, as it would be by the time.
        ScaffoldMessenger.of(
          tester.element(find.byType(SnackBar)),
        ).removeCurrentSnackBar();
        await tester.pumpAndSettle();

        await openSettings(tester);
        await tapInSettings(tester, 'Sound when done');
        expect(completion.soundOn, isFalse);
        expect(
          tester
              .widget<SwitchListTile>(
                find.widgetWithText(SwitchListTile, 'Sound when done'),
              )
              .value,
          isFalse,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        await seed(
          tester,
          TaskContent(title: 'Post letter', projectId: inbox()),
        );
        await goTab(tester, 'Inbox');
        await tester.tap(find.byTooltip('Mark as done'));
        await tester.pumpAndSettle();
        expect(felt, ['chime'], reason: 'quiet now');
      });

      testWidgets('a task added with a time gets the automatic reminder; '
          'reminders are snoozed for as long as set', (tester) async {
        await start(tester, usedBefore: true);
        await openSettings(tester);
        expect(
          find.descendant(
            of: find.widgetWithText(ListTile, 'Automatic reminder'),
            matching: find.text('None'),
          ),
          findsOneWidget,
        );
        await choose(tester, 'Automatic reminder', '30 minutes before');
        await choose(tester, 'When snoozed', '10 minutes');
        final settings = await stored(tester);
        expect(settings.reminders.automatic, 30);
        expect(settings.reminders.snooze, 10);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await goTab(tester, 'Inbox');
        await quickAdd(tester, 'Call tomorrow 9am');
        await quickAdd(tester, 'Shop tomorrow');
        final all = await tester.runAsync(() => tasks().all());
        final kept = {
          for (final task in all!) task.content!.title: task.content!.reminders,
        };
        expect(kept, {
          'Call': [30],
          'Shop': <int>[],
        });
        expect(
          reminders.snooze,
          (minutes: 10, label: 'Snooze 10 min'),
        );
      });
    });

    group('Notifications asked for wherever a reminder is planned (D31)', () {
      /// Whether Settings' Reminders say that notifications are off.
      Finder off() => find.text('Notifications are off');

      testWidgets('in a browser, Settings says reminders come only while a '
          "tab is open, and where to allow the site's notifications "
          "(Halkyon's ADR 0046, D6)", (tester) async {
        reminders.allowed = false;
        await start(tester, usedBefore: true, inBrowser: true);
        await goTab(tester, 'Inbox');
        await quickAdd(tester, 'Leave !30m');
        await openSettings(tester);
        await tester.scrollUntilVisible(off(), 200);

        expect(
          find.text(
            "Reminders can't show until this site may notify you: allow it "
            "in the browser's settings for this site.",
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'In a browser, reminders come only while Myrmex is open in a tab.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('on a device, Settings says nothing of tabs', (tester) async {
        await start(tester, usedBefore: true);
        await openSettings(tester);
        await tester.scrollUntilVisible(find.text('Reminders'), 200);

        expect(find.textContaining('open in a tab'), findsNothing);
      });

      testWidgets('a reminder typed in quick add asks to notify, once an '
          'app start, however many follow', (tester) async {
        reminders.allowed = false;
        await start(tester, usedBefore: true);
        expect(reminders.asked, 0, reason: 'nothing to remind of yet');
        await goTab(tester, 'Inbox');

        await quickAdd(tester, 'Leave !30m');
        expect(reminders.scheduled, hasLength(1));
        expect(reminders.asked, 1);

        await quickAdd(tester, 'Call back !1h');
        expect(reminders.scheduled, hasLength(2));
        expect(reminders.asked, 1, reason: 'refused once, not asked again');
      });

      testWidgets('the automatic reminder of a task given a time asks to '
          'notify', (tester) async {
        await start(tester, usedBefore: true);
        await tester.runAsync(
          () => SettingsRepository.sealed(settingsRows, keys).write(
            const MyrmexSettings(reminders: ReminderSettings(automatic: 15)),
          ),
        );
        settingsRows.bringRemoteChanges();
        await tester.pumpAndSettle();
        await goTab(tester, 'Inbox');

        await quickAdd(tester, 'Call tomorrow 9am');

        expect(reminders.scheduled, hasLength(1));
        expect(reminders.asked, 1);
        expect(reminders.enabled, isTrue);
      });

      testWidgets('a reminder another device synced asks to notify; nothing '
          'is asked where none is planned', (tester) async {
        final tomorrow = Day.of(DateTime.now()).plus(1);
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(
            title: 'Call the bank',
            projectId: inbox(),
            date: TaskDate(tomorrow, time: 14 * 60),
          ),
        );
        await goTab(tester, 'Inbox');
        await quickAdd(tester, 'Buy milk');
        expect(reminders.asked, 0, reason: 'nothing to remind of');
        await openSettings(tester);
        expect(off(), findsNothing, reason: 'no reminder needs them');
        await tester.pageBack();
        await tester.pumpAndSettle();

        await seed(
          tester,
          TaskContent(
            title: 'Dentist',
            projectId: inbox(),
            date: TaskDate(tomorrow, time: 9 * 60),
            reminders: const [30],
          ),
        );

        expect(reminders.asked, 1);
      });

      testWidgets("refused, Settings' Reminders say notifications are off; "
          "Turn on asks again, then opens the system's settings, and "
          'notifications allowed there count once Todo is back', (
        tester,
      ) async {
        final tomorrow = Day.of(DateTime.now()).plus(1);
        reminders.allowed = false;
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(
            title: 'Dentist',
            projectId: inbox(),
            date: TaskDate(tomorrow, time: 9 * 60),
            reminders: const [30],
          ),
        );
        expect(reminders.asked, 1);

        await openSettings(tester);
        expect(off(), findsOneWidget);
        await tester.ensureVisible(
          find.widgetWithText(FilledButton, 'Turn on'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Turn on'));
        await tester.pumpAndSettle();
        expect(reminders.asked, 2);
        expect(
          reminders.openedSettings,
          1,
          reason: 'refused again, or the system no longer asks',
        );
        expect(off(), findsOneWidget);

        // Allowed in the system's settings, then back to Todo.
        reminders.enabled = true;
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(off(), findsNothing);
        expect(reminders.asked, 2);
      });

      testWidgets('Turn on allowed asks no more and opens nothing', (
        tester,
      ) async {
        final tomorrow = Day.of(DateTime.now()).plus(1);
        reminders.allowed = false;
        await start(tester, usedBefore: true);
        await seed(
          tester,
          TaskContent(
            title: 'Dentist',
            projectId: inbox(),
            date: TaskDate(tomorrow, time: 9 * 60),
            reminders: const [30],
          ),
        );
        await openSettings(tester);

        reminders.allowed = true;
        await tester.ensureVisible(
          find.widgetWithText(FilledButton, 'Turn on'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Turn on'));
        await tester.pumpAndSettle();

        expect(reminders.asked, 2);
        expect(reminders.openedSettings, 0);
        expect(off(), findsNothing);
      });
    });
  });

  group("Upcoming's strip (ADR 0033, D8, D14)", () {
    testWidgets('once another day than today is picked, a button beside the '
        'month goes back to today', (tester) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      await goTab(tester, 'Upcoming');
      expect(find.byTooltip('Back to today'), findsNothing);

      // Another day of this week picked: the way back shows already.
      final strip = tester.element(find.byType(WeekStrip));
      final week = WeekStrip.weekOf(
        today,
        MaterialLocalizations.of(strip).firstDayOfWeekIndex,
      );
      if (today < week.plus(6)) {
        await tester.tap(find.byKey(WeekStrip.dayKey(today.plus(1))));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Back to today'), findsOneWidget);
        // Today's day in a calendar, as Today's tab shows it (the
        // developer's review, 7 Nov 2026).
        expect(
          tester
              .widget<DayCalendarIcon>(
                find.descendant(
                  of: find.byTooltip('Back to today'),
                  matching: find.byType(DayCalendarIcon),
                ),
              )
              .day,
          today.day,
        );
        await tester.tap(find.byTooltip('Back to today'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Back to today'), findsNothing);
      }

      await tester.tap(find.byTooltip('Following week'));
      await tester.pumpAndSettle();
      expect(find.byKey(WeekStrip.dayKey(today)), findsNothing);

      await tester.tap(find.byTooltip('Back to today'));
      await tester.pumpAndSettle();
      expect(find.byKey(WeekStrip.dayKey(today)), findsOneWidget);
      expect(find.byTooltip('Back to today'), findsNothing);
    });

    testWidgets("the month's name unfolds the month in place, not in a "
        'dialog; a day there picks it, and the handle folds it again', (
      tester,
    ) async {
      final today = Day.of(DateTime.now());
      await start(tester, usedBefore: true);
      await goTab(tester, 'Upcoming');
      final strip = tester.element(find.byType(WeekStrip));
      final firstWeekday = MaterialLocalizations.of(strip).firstDayOfWeekIndex;
      final week = WeekStrip.weekOf(today, firstWeekday);
      // A day of this month outside this week, where there is one ahead.
      final monthEnd = Day(today.year, today.month, today.daysInMonth);
      final other = monthEnd > week.plus(6) ? monthEnd : null;

      await tester.tap(find.byKey(WeekStrip.monthKey));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsNothing);
      expect(find.byKey(WeekStrip.dayKey(today)), findsOneWidget);
      if (other != null) {
        expect(find.byKey(WeekStrip.dayKey(other)), findsOneWidget);
        await tester.tap(find.byKey(WeekStrip.dayKey(other)));
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.byKey(WeekStrip.dayKey(other))),
          isSemantics(
            isSelected: true,
            isButton: true,
            hasSelectedState: true,
          ),
        );
      }

      await tester.drag(find.byKey(WeekStrip.handleKey), const Offset(0, -80));
      await tester.pumpAndSettle();
      expect(
        find.byKey(WeekStrip.dayKey(week.plus(-1))),
        findsNothing,
        reason: 'one week again',
      );

      await tester.drag(find.byKey(WeekStrip.handleKey), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(
        find.byKey(WeekStrip.dayKey(Day(today.year, today.month, 1))),
        findsOneWidget,
        reason:
            'the month, dragged open: its first day, not the picked '
            "day's week",
      );
    });
  });

  testWidgets('signed out, it asks how to start, with an account to create '
      'where passwords are offered (ADR 0017), no GitHub (ADR 0020, D36) and '
      "no SimpleLogin (Halkyon's ADR 0055)", (tester) async {
    await start(tester, usedBefore: true, signedOut: true);

    expect(find.text('Start on todo.example.org:'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.textContaining('GitHub'), findsNothing);
    expect(find.textContaining('SimpleLogin'), findsNothing);
  });

  testWidgets('where no account can be made, it says so', (tester) async {
    await start(tester, usedBefore: true, signedOut: true, passwords: false);

    expect(
      find.text('todo.example.org offers no way to create an account.'),
      findsOneWidget,
    );
  });

  testWidgets('the account says on which instance it is signed in; signing '
      'out deletes nothing and asks how to start', (tester) async {
    await start(tester, usedBefore: true);
    await openSettings(tester);

    expect(find.text('Signed in on todo.example.org'), findsOneWidget);
    expect(find.text('Switch account'), findsOneWidget);

    await tapInSettings(tester, 'Sign out');

    expect(gateway.signOuts, 1);
    expect(gateway.accountDeletions, 0);
    expect(gateway.status, const SignedOut());
    expect(find.text('Start on todo.example.org:'), findsOneWidget);
  });

  testWidgets("Settings' account keeps a password and an authenticator, the "
      "only way in, and nothing of SimpleLogin (Halkyon's ADR 0055)", (
    tester,
  ) async {
    await start(tester, usedBefore: true);

    await openSettings(tester);
    await tester.ensureVisible(find.text('Password and authenticator'));
    await tester.pumpAndSettle();
    expect(find.text('Password and authenticator'), findsOneWidget);
    expect(find.textContaining('SimpleLogin'), findsNothing);
  });

  testWidgets('deleting the account asks first; Cancel keeps it, Delete '
      'deletes it and asks how to start', (tester) async {
    await start(tester, usedBefore: true);
    await openSettings(tester);

    await tapInSettings(tester, 'Delete account');
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(gateway.accountDeletions, 0);

    await tapInSettings(tester, 'Delete account');
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();

    expect(gateway.accountDeletions, 1);
    expect(find.text('Start on todo.example.org:'), findsOneWidget);
  });

  testWidgets('a deletion the instance never got says so in Settings, the '
      'person still signed in', (tester) async {
    await start(tester, usedBefore: true);
    await openSettings(tester);
    gateway.deletionError = Exception('No connection');

    await tapInSettings(tester, 'Delete account');
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(
        SnackBar,
        "Couldn't delete your account: the instance wasn't reached. "
        'Try again.',
      ),
      findsOneWidget,
    );
    expect(gateway.status, isA<SignedIn>());
  });

  testWidgets('About names the source of what the instance runs, which both '
      'licences ask to offer', (tester) async {
    await start(tester, usedBefore: true);
    await openSettings(tester);

    await tapInSettings(tester, 'About Myrmex');

    expect(find.text('The source of what this instance runs:'), findsOneWidget);
    expect(
      find.text('https://code.halkyon.app/halkyon-days/halkyon'),
      findsOneWidget,
    );
  });

  group('sharing a project (ADR 0052, step 4c)', () {
    /// Starts with the project Garden, holding a task, and opens it.
    Future<String> openGarden(WidgetTester tester) async {
      await start(tester, usedBefore: true);
      final garden = await tester.runAsync(
        () => ProjectRepository.sealed(
          projectRows,
          keys,
        ).save(const ProjectContent(name: 'Garden')),
      );
      await tester.runAsync(
        () => TaskRepository.sealed(
          taskRows,
          keys,
        ).add(TaskContent(title: 'Water roses', projectId: garden!)),
      );
      projectRows.bringRemoteChanges();
      await goTab(tester, 'Browse');
      await tester.tap(find.text('Garden'));
      await tester.pumpAndSettle();
      return garden!;
    }

    Future<void> shareFromMenu(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
    }

    testWidgets('Share in its menu says what it does, then moves it into a '
        'space of its own and opens it there, its people then in its '
        'Share sheet', (tester) async {
      final garden = await openGarden(tester);
      await shareFromMenu(tester);

      expect(find.text('Share Garden'), findsOneWidget);
      await tester.tap(find.byKey(shareWithPeopleKey));
      await tester.pumpAndSettle();
      expect(find.text('Share Garden with people'), findsOneWidget);
      // Nothing moved before it is confirmed.
      expect(spaceServer.spaces, isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();

      final space = spaceServer.spaces.single;
      final stored = await tester.runAsync(
        () => ProjectRepository.sealed(
          projectRows,
          keys,
          spaces: rowSpaces,
        ).all(),
      );
      final shared = stored!.singleWhere(
        (project) => project.content?.name == 'Garden',
      );
      expect(shared.id, isNot(garden));
      expect(shared.sharedIn, space);
      // Its screen is the shared one's, its task with it.
      expect(find.widgetWithText(AppBar, 'Garden'), findsOneWidget);
      expect(find.text('Water roses'), findsOneWidget);

      await shareFromMenu(tester);
      expect(find.byType(SpaceMembers), findsOneWidget);
      expect(find.byKey(shareWithPeopleKey), findsNothing);
    });

    testWidgets('a shared project is marked in Browse, and its menu has no '
        'Delete: it goes from its Share sheet', (tester) async {
      await openGarden(tester);
      await shareFromMenu(tester);
      await tester.tap(find.byKey(shareWithPeopleKey));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      expect(find.text('Delete project'), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Garden'),
          matching: find.byIcon(LucideIcons.users),
        ),
        findsOneWidget,
      );
    });

    testWidgets("refused on a device without the account's keys, said in "
        'words, the project as it was', (tester) async {
      final garden = await openGarden(tester);
      spaceSetup.canSeal = false;
      await shareFromMenu(tester);
      await tester.tap(find.byKey(shareWithPeopleKey));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "This device doesn't hold your account's keys. Sign in with your "
          'password first.',
        ),
        findsOneWidget,
      );
      expect(spaceServer.spaces, isEmpty);
      final stored = await tester.runAsync(
        () => ProjectRepository.sealed(projectRows, keys).all(),
      );
      expect(stored!.map((project) => project.id), contains(garden));
    });

    testWidgets('an invitation shows on the bell atop Browse and on its tab, '
        'and is joined in Notifications (D19)', (tester) async {
      final bob = spaceServer.as('bob');
      final space = await bob.create('project');
      await bob.invite(space, 'me', SpaceRole.editor);
      await start(tester, usedBefore: true);
      await goTab(tester, 'Browse');

      final bell = find.byKey(notificationsButtonKey);
      expect(
        find.descendant(of: bell, matching: find.text('1')),
        findsOneWidget,
      );
      // On Browse's tab's badge: Today's icon may show a 1 of its own, on
      // a month's first day.
      expect(
        find.descendant(
          of: find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byType(NotificationsBadge),
          ),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Notifications'), findsOneWidget);
      expect(
        find.textContaining('wants to share a project with you'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Join'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'You joined. The project arrives in Browse with the next sync.',
        ),
        findsOneWidget,
      );
      expect((await bob.members(space)).map((m) => m.handle), contains('me'));
    });

    testWidgets('a task moved into a shared project from its sheet stays '
        'open there, under the ID it has now (D18)', (tester) async {
      await openGarden(tester);
      await shareFromMenu(tester);
      await tester.tap(find.byKey(shareWithPeopleKey));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();
      final inbox = ProjectRepository.sealed(projectRows, keys).inboxId;
      final seeds = await tester.runAsync(
        () => TaskRepository.sealed(
          taskRows,
          keys,
        ).add(TaskContent(title: 'Buy seeds', projectId: inbox)),
      );
      taskRows.bringRemoteChanges();
      await goTab(tester, 'Inbox');
      await tester.tap(find.text('Buy seeds'));
      await tester.pumpAndSettle();

      final chip = find.widgetWithText(ActionChip, 'Inbox');
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Garden').last);
      await tester.pumpAndSettle();

      expect(find.text('This task was deleted.'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'Garden'), findsOneWidget);
      expect(
        GoRouter.of(
          tester.element(find.byType(NavigationBar)),
        ).state.uri.queryParameters['task'],
        allOf(isNotNull, isNot(seeds)),
      );
    });

    /// Shares Garden from its menu, Bob joining it as [bob], their members
    /// then kept on the device as after a sync; the space.
    Future<String> shareGarden(
      WidgetTester tester, {
      SpaceRole bob = SpaceRole.editor,
    }) async {
      await openGarden(tester);
      await shareFromMenu(tester);
      await tester.tap(find.byKey(shareWithPeopleKey));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();
      final space = spaceServer.spaces.single;
      await tester.runAsync(() async {
        final me = spaceServer.as('person-1');
        await me.invite(space, 'bob', bob);
        await spaceServer.joinAll('bob');
        await spaceFaces.keep(space, await me.members(space));
      });
      // Back in Browse and in again, the faces read anew.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Garden'));
      await tester.pumpAndSettle();
      return space;
    }

    testWidgets('a comment by another member shows them by name, with no '
        "Edit: that is the writer's alone (D8)", (tester) async {
      final space = await shareGarden(tester);
      await tester.runAsync(() async {
        // The key sealed to Bob, then Bob's device writing on the task.
        await spaceKeys.upkeep();
        final bobCipher = FakeContentCipher();
        final bobAccount = FakeAccountCrypto().keysNumbered(2);
        final bobPins = KeyPins(MemoryKeyPinStore());
        final bobSpaceKeys = SharedSpaceKeys(
          SharedKeys(keyServer.as('bob'), bobPins, bobCipher, me: 'bob'),
          bobCipher,
          () async => {space},
        );
        final bobKeys = MyrmexKeys(
          MemoryContentKeyGateway(),
          bobCipher,
          () async => bobAccount,
          spaces: bobSpaceKeys,
        );
        await bobKeys.refresh();
        await bobSpaceKeys.upkeep();
        final task = (await TaskRepository.sealed(
          taskRows,
          keys,
          spaces: rowSpaces,
        ).all()).singleWhere((task) => task.content?.title == 'Water roses');
        await CommentRepository.sealed(
          commentRows,
          bobKeys,
          spaces: rowSpaces,
          signatures: SpaceSignatures(bobCipher, bobPins, me: 'bob'),
        ).add(
          CommentContent(
            taskId: task.id,
            text: noteOf('Oak, not pine'),
            writtenAt: DateTime.utc(2026, 11, 19, 9),
          ),
        );
        await spaceFaces.keep(
          space,
          await spaceServer.as('person-1').members(space),
          accounts: {
            for (final member
                in await keyServer.as('person-1').memberKeys(space))
              ?member.member: member.person,
          },
        );
        await bobSpaceKeys.dispose();
      });
      commentRows.bringRemoteChanges();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Water roses'));
      await tester.pumpAndSettle();
      final bar = find.byKey(AddCommentBar.barKey);
      await tester.ensureVisible(bar);
      await tester.pumpAndSettle();
      await tester.tap(bar);
      await tester.pumpAndSettle();

      expect(find.text('Oak, not pine', findRichText: true), findsWidgets);
      expect(find.textContaining('@bob', findRichText: true), findsOneWidget);
      await tester.tap(find.byTooltip('Comment menu'));
      await tester.pumpAndSettle();
      expect(find.text('Copy text'), findsOneWidget);
      expect(find.text('Edit comment'), findsNothing);
    });

    testWidgets("a task is assigned from its sheet to its project's Owner or "
        'an Editor, by their membership, and shows their face (D7)', (
      tester,
    ) async {
      final space = await shareGarden(tester);
      await tester.tap(find.text('Water roses'));
      await tester.pumpAndSettle();

      final chip = find.byKey(assignChipKey);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.text('Nobody'), findsOneWidget);
      expect(find.text('@me (you)'), findsOneWidget);
      await tester.tap(find.text('@bob'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: chip, matching: find.text('@bob')),
        findsOneWidget,
      );
      final members = await tester.runAsync(
        () => spaceServer.as('person-1').members(space),
      );
      String memberOf(String handle) =>
          members!.singleWhere((member) => member.handle == handle).id;
      final stored = await tester.runAsync(
        () => TaskRepository.sealed(taskRows, keys, spaces: rowSpaces).all(),
      );
      final task = stored!.singleWhere(
        (task) => task.content?.title == 'Water roses',
      );
      expect(task.content!.assigneeId, memberOf('bob'));
      expect(task.content!.assignedBy, memberOf('me'));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Assigned to @bob'), findsOneWidget);
    });

    testWidgets('a Viewer is told the project is theirs to view: nothing '
        'adds, completes or assigns there (D12)', (tester) async {
      final space = await shareGarden(tester);
      rowSpaces.viewing.add(space);
      projectRows.bringRemoteChanges();
      await tester.pumpAndSettle();

      expect(find.byKey(ViewOnlyNote.noteKey), findsOneWidget);
      expect(find.byType(AddTaskButton), findsNothing);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, LucideIcons.circle),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.text('Water roses'));
      await tester.pumpAndSettle();
      expect(find.byKey(ViewOnlyNote.noteKey), findsWidgets);
      expect(find.byType(AddCommentBar), findsNothing);
      final chip = find.byKey(assignChipKey);
      await tester.ensureVisible(chip);
      expect(tester.widget<ActionChip>(chip).onPressed, isNull);
      // Their own reminders and labels are theirs to set (D5, D10).
      expect(
        tester
            .widget<ActionChip>(find.widgetWithText(ActionChip, 'Labels'))
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<ListTile>(
              find.ancestor(
                of: find.byIcon(LucideIcons.bell),
                matching: find.byType(ListTile),
              ),
            )
            .onTap,
        isNotNull,
      );
    });

    /// Garden shared with Bob as an Editor, holding [tasks] there, each
    /// assigned to the handle given (none: nobody); the members' IDs by
    /// handle.
    Future<Map<String, String>> gardenHolding(
      WidgetTester tester,
      Map<String, String?> tasks, {
      Day? day,
    }) async {
      final space = await shareGarden(tester);
      final members = await tester.runAsync(
        () => spaceServer.as('person-1').members(space),
      );
      final ids = {for (final member in members!) member.handle!: member.id};
      final projects = await tester.runAsync(
        () => ProjectRepository.sealed(
          projectRows,
          keys,
          spaces: rowSpaces,
        ).all(),
      );
      final garden = projects!.singleWhere((p) => p.sharedIn == space).id;
      await tester.runAsync(() async {
        final repository = TaskRepository.sealed(
          taskRows,
          keys,
          spaces: rowSpaces,
        );
        for (final MapEntry(key: title, value: to) in tasks.entries) {
          await repository.addAsIs(
            TaskContent(
              title: title,
              projectId: garden,
              date: day == null ? null : TaskDate(day),
              assigneeId: to == null ? null : ids[to],
            ),
          );
        }
      });
      taskRows.bringRemoteChanges();
      await tester.pumpAndSettle();
      return ids;
    }

    testWidgets("Today keeps the person's tasks and nobody's at first, "
        "everyone's once its Display says so (D9)", (tester) async {
      final today = Day.of(DateTime.now());
      await gardenHolding(tester, {
        'Prune roses': 'me',
        'Rake leaves': null,
        "Bob's hedge": 'bob',
      }, day: today);
      await tester.runAsync(
        () => TaskRepository.sealed(taskRows, keys).add(
          TaskContent(
            title: 'Call mum',
            projectId: ProjectRepository.sealed(projectRows, keys).inboxId,
            date: TaskDate(today),
          ),
        ),
      );
      taskRows.bringRemoteChanges();
      await goTab(tester, 'Today');

      expect(find.text('Prune roses'), findsOneWidget);
      expect(find.text('Rake leaves'), findsOneWidget);
      expect(find.text('Call mum'), findsOneWidget);
      expect(find.text("Bob's hedge"), findsNothing);

      await tester.tap(find.byTooltip('Display'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Assigned to'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Others'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      expect(find.text("Bob's hedge"), findsOneWidget);
      expect(find.text('Prune roses'), findsNothing);
      expect(find.text('Call mum'), findsNothing);
      final settings = await tester.runAsync(
        () => SettingsRepository.sealed(settingsRows, keys).read(),
      );
      expect(settings!.today.assignees, AssigneeFilter.others);
    });

    testWidgets('tasks chosen together in one shared project are assigned '
        'together from the bar (D7)', (
      tester,
    ) async {
      final ids = await gardenHolding(tester, {
        'Prune roses': null,
        'Rake leaves': null,
      });
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prune roses'));
      await tester.tap(find.text('Rake leaves'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(selectionAssignKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('@bob'));
      await tester.pumpAndSettle();

      final stored = await tester.runAsync(
        () => TaskRepository.sealed(taskRows, keys, spaces: rowSpaces).all(),
      );
      final assigned = {
        for (final task in stored!)
          if (task.content case final content?)
            content.title: content.assigneeId,
      };
      expect(assigned['Prune roses'], ids['bob']);
      expect(assigned['Rake leaves'], ids['bob']);
      expect(find.byTooltip('Assigned to @bob'), findsNWidgets(2));
    });

    testWidgets('Notifications says so where nothing waits', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Browse');
      await tester.tap(find.byKey(notificationsButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Nothing new'), findsOneWidget);
    });
  });
}
