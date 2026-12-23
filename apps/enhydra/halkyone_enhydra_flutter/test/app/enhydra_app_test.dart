import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart' show MemoryDocumentShelf;
import 'package:halkyone_enhydra_flutter/src/app/enhydra_app.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/data/enhydra_archive_file.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/lesson_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/library_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/widget/sitting_screen.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/journal_tab.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_library.dart';
import '../support/memory_content_key_gateway.dart';
import '../support/memory_sealed_row_gateway.dart';
import '../support/recording_device.dart';

void main() {
  final builtIn = Instance.parse('enhydra.example.org')!;
  late MemoryInstanceStore store;

  /// The device's appearance and language, kept from start to start.
  late MemoryLookStore looks;
  late FakeAuthGateway gateway;
  late List<SignedIn> opened;
  late MemoryFileSaver saver;
  late FakeFilePicker picker;
  late MemorySignInAddresses addresses;
  late EnhydraKeys keys;
  late SyncService sync;

  /// What the next sync throws; null goes through.
  Exception? syncFailure;
  late MemorySealedRowGateway settingsRows;
  late MemorySealedRowGateway sittingRows;
  late MemorySealedRowGateway dreamRows;
  late FakeSpeechInput speech;
  late FakeLibraryGateway library;
  late MemoryLibraryDownloads downloads;
  late MemorySealedRowGateway lessonRows;
  late RecordingGuidePlayer guide;
  late RecordingBells bells;
  late RecordingScreen screen;

  tearDown(() async {
    await sync.dispose();
    keys.dispose();
  });

  setUp(() {
    // The account's keys on this device, sealing with halkyone_app's fake
    // cipher; each table's rows in memory.
    keys = EnhydraKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    syncFailure = null;
    sync = SyncService(
      ({required onMerge}) async {
        if (syncFailure case final failure?) {
          throw failure;
        }
      },
      debounce: const Duration(days: 1),
    );
    settingsRows = MemorySealedRowGateway();
    sittingRows = MemorySealedRowGateway();
    dreamRows = MemorySealedRowGateway();
    speech = FakeSpeechInput();
    library = FakeLibraryGateway();
    downloads = MemoryLibraryDownloads();
    lessonRows = MemorySealedRowGateway();
    guide = RecordingGuidePlayer();
    bells = RecordingBells();
    screen = RecordingScreen();
    store = MemoryInstanceStore();
    looks = MemoryLookStore();
    gateway = FakeAuthGateway();
    addresses = MemorySignInAddresses();
    opened = [];
    saver = MemoryFileSaver();
    picker = FakeFilePicker();
  });

  /// The person's sittings, as another device of theirs reads them.
  SittingRepository sittings() => SittingRepository.sealed(sittingRows, keys);

  /// The person's dreams, as another device of theirs reads them.
  DreamRepository dreams() => DreamRepository.sealed(dreamRows, keys);

  /// The person's settings, as another device of theirs reads them.
  SettingsRepository settings() =>
      SettingsRepository.sealed(settingsRows, keys);

  /// Starts Enhydra on a new install ([usedBefore] false), where nobody is
  /// signed in, or on one that chose its instance before, signed in unless
  /// [signedOut].
  Future<void> start(
    WidgetTester tester, {
    bool usedBefore = false,
    bool signedOut = false,
    bool passwords = true,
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
      EnhydraApp(
        choice: choice,
        checker: FakeInstanceChecker({builtIn}),
        appBuild: 1,
        shelf: MemoryDocumentShelf(),
        look: look,
        countryNames: MemoryCountryNames(const {}),
        open: (instance) async => EnhydraDependencies(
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
          profiles: PublicProfileRepository(
            FakePublicProfileGateway(),
            drawAvatar: (picture) async => picture,
          ),
          appVersion: (version: '0.1.0', build: 1),
          sourceCodeUrl: () async =>
              'https://code.halkyon.app/halkyon-days/halkyon',
          openPerson: (person) async {
            opened.add(person);
            return EnhydraPerson(
              person,
              sync: sync,
              settings: settings(),
              sittings: sittings(),
              dreams: dreams(),
              library: LibraryRepository(
                library,
                store: MemoryCatalogueStore(),
                downloads: downloads,
              ),
              lessons: LessonRepository.sealed(lessonRows, keys),
              bells: bells,
              screen: screen,
              speech: speech,
              guide: guide,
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

  /// Opens Settings from Today's cog (ADR 0038, D2).
  Future<void> openSettings(WidgetTester tester) async {
    await goTab(tester, 'Today');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  /// Taps [text] in Settings, scrolled into view: the account is near the
  /// foot, below Enhydra's own groups.
  Future<void> tapInSettings(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  /// Scrolls Today down until [finder] is built and in view: its list builds
  /// what's below lazily, and from 4 to 12 o'clock the morning card (D14)
  /// pushes the rest further down.
  Future<void> scrollToday(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(TodayTab),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  /// Taps [finder] in a scrolling tab, scrolled into view first.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Scrolls the tab's list until [finder] shows: its rows are built as
  /// they scroll into view.
  Future<void> scrollTo(
    WidgetTester tester,
    Finder finder, {
    bool up = false,
  }) async {
    await tester.scrollUntilVisible(
      finder,
      up ? -200 : 200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  /// Lets [time] of a sitting pass, a second's frame at a time: its clock
  /// ticks every second, so `pumpAndSettle` would sit it out.
  Future<void> sit(WidgetTester tester, Duration time) async {
    for (var second = 0; second < time.inSeconds; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('Settings export everything as a file named by the day, and '
      'import it back: into an empty account whole, a second time nothing '
      'new, and a file that is none refused', (tester) async {
    await sittings().keep(
      Sitting(
        startedAt: DateTime.utc(2026, 11, 3, 7),
        offsetMinutes: 60,
        plannedSeconds: 600,
        satSeconds: 600,
      ),
    );
    await start(tester, usedBefore: true);
    await openSettings(tester);

    await withClock(Clock.fixed(DateTime(2026, 12, 3)), () async {
      await tapInSettings(tester, 'Export everything');
    });
    expect(saver.saved.single.name, 'Enhydra 2026-12-03.zip');
    expect(saver.saved.single.mimeType, 'application/zip');
    expect(find.text('Everything exported.'), findsOneWidget);
    final file = saver.saved.single.bytes;
    expect(readEnhydraArchive(file).sittings, hasLength(1));

    // the sitting gone, as from an account that lacks it
    await sittings().delete((await sittings().all()).single.id);
    picker.next = (name: 'Enhydra 2026-12-03.zip', bytes: file);
    await tapInSettings(tester, 'Import');
    expect(picker.asked.last, ['zip']);
    expect(find.text('1 entry imported.'), findsOneWidget);
    expect(await sittings().all(), hasLength(1));

    await tapInSettings(tester, 'Import');
    expect(
      find.text('Nothing new: everything in this file is here already.'),
      findsOneWidget,
    );

    picker.next = (
      name: 'notes.zip',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    await tapInSettings(tester, 'Import');
    expect(
      find.text("This file isn't an export from Enhydra."),
      findsOneWidget,
    );
    expect(await sittings().all(), hasLength(1));
  });

  testWidgets("Settings choose the app's appearance and language, first of "
      "Enhydra's own: a choice applies at once and stays after a restart", (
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

  testWidgets("a new install chooses its instance first, in Enhydra's words "
      'and look', (tester) async {
    await start(tester);

    expect(
      find.byWidgetPredicate(
        (widget) => widget is BrandWordmark && widget.product == 'Enhydra',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Choose the instance to keep your practice on. Someone runs each '
        'one; you can add others later.',
      ),
      findsOneWidget,
    );
    expect(find.text('enhydra.example.org'), findsOneWidget);
    expect(find.text('Another instance'), findsOneWidget);
    expect(opened, isEmpty, reason: 'nothing made anywhere yet');
  });

  testWidgets("the build's instance in one tap, then how to start on it, "
      'making no account by itself (ADR 0020, D25)', (tester) async {
    await start(tester);

    await tester.tap(find.text('enhydra.example.org'));
    await tester.pumpAndSettle();

    expect(find.text('Start on enhydra.example.org:'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(opened, isEmpty);
  });

  group("Enhydra's frame (ADR 0038, D1 to D3)", () {
    testWidgets(
      'a phone has Today, Explore, Journal and Profile, and opens on Today',
      (
        tester,
      ) async {
        await start(tester, usedBefore: true);

        expect(opened.single, FakeAuthGateway.person);
        expect(tabs(tester), ['Today', 'Explore', 'Journal', 'Profile']);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          0,
        );
        expect(find.widgetWithText(AppBar, 'Today'), findsOneWidget);
      },
    );

    testWidgets('the tab shown chosen again scrolls its first screen back to '
        "the top (the developer's, 17 Nov 2026, as Halkyon's and Myrmex's)", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Explore');
      double scrolled() => [
        for (final scrollable in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        ))
          if (scrollable.position.axis == Axis.vertical)
            scrollable.position.pixels,
      ].fold(0, (a, b) => a > b ? a : b);

      await tester.dragFrom(const Offset(200, 600), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(scrolled(), greaterThan(100));
      await goTab(tester, 'Explore');
      expect(scrolled(), 0);
    });

    testWidgets('the tabs wash down from the top in fern', (tester) async {
      await start(tester, usedBefore: true);

      final wash = tester.element(find.byType(TopGradient).first);
      expect(ScreenColor.of(wash), PaletteColor.fern.background);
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

    testWidgets("Today's and Profile's cogs lead to Settings over the tabs; "
        "Explore's app bar has none", (tester) async {
      await start(tester, usedBefore: true);

      await goTab(tester, 'Explore');
      expect(find.byTooltip('Settings'), findsNothing);
      await goTab(tester, 'Profile');
      expect(find.byTooltip('Settings'), findsOneWidget);

      await openSettings(tester);
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets("Profile is every Halkyon app's, the person's own tab first, "
        'then their practice', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Profile');

      expect(find.byType(HalkyonProfile), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Account'), findsOneWidget);
      expect(find.text('Practice'), findsOneWidget);

      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();
      expect(find.text('Minutes'), findsOneWidget);
      expect(find.text('Your sittings'), findsOneWidget);
    });

    testWidgets(
      'Settings has Sync first, then Sitting, Practice and Journal, the account, '
      'About Enhydra last and the version small at the very foot',
      (tester) async {
        await start(tester, usedBefore: true);
        await openSettings(tester);

        final order = [
          'Sync',
          'Sitting',
          'Bell',
          'Show the days in a row',
          "Ask for last night's dream",
          'Account',
          'Sign out',
          'About Enhydra',
          'Version 0.1.0 (build 1)',
        ].map((text) => tester.getTopLeft(find.text(text).first).dy).toList();
        expect(order, [...order]..sort());
      },
    );

    testWidgets("from medium windows on, a rail with Enhydra's icon on top", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      tester.view.physicalSize = const Size(1000, 800);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.bySemanticsLabel('Enhydra'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Today (ADR 0038, D9)', () {
    testWidgets('greets, offers to sit now, suggests the practice of the day '
        'and says what holds nothing yet', (tester) async {
      await start(tester, usedBefore: true);

      expect(find.textContaining(RegExp('^(Good|A quiet)')), findsOneWidget);
      expect(find.text('Sit now'), findsOneWidget);
      for (final minutes in [5, 10, 20]) {
        expect(find.widgetWithText(ActionChip, '$minutes min'), findsOneWidget);
      }
      expect(find.text('Practice of the day'), findsOneWidget);
      await scrollToday(tester, find.text('Nothing sat yet.'));
      expect(find.text('No days in a row yet'), findsOneWidget);
      expect(
        find.text(
          'No favourites yet. Mark a practice with its heart in Explore.',
        ),
        findsOneWidget,
      );
    });

    testWidgets("the timer's own length joins the lengths offered", (
      tester,
    ) async {
      await keys.refresh();
      await settings().write(const EnhydraSettings(timerMinutes: 25));
      await start(tester, usedBefore: true);

      expect(find.widgetWithText(ActionChip, '25 min'), findsOneWidget);
    });
  });

  group('sitting (ADR 0038, D5, D6)', () {
    testWidgets('sat to its end: a bell at the start and at the end, the '
        'screen kept on meanwhile, the sitting kept and shown', (tester) async {
      await start(tester, usedBefore: true);

      await tester.tap(find.widgetWithText(ActionChip, '5 min'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SittingScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('5:00'), findsOneWidget);
      expect(bells.rung, [Bell.bowl]);
      expect(screen.on, isTrue);

      await sit(tester, const Duration(minutes: 2));
      expect(find.text('3:00'), findsOneWidget);

      await sit(tester, const Duration(minutes: 3, seconds: 1));
      expect(find.text('Well sat'), findsOneWidget);
      expect(find.text('5 minutes sat.'), findsOneWidget);
      expect(bells.rung, [Bell.bowl, Bell.bowl]);
      expect(screen.on, isFalse);
      final kept = (await sittings().all()).single.sitting;
      expect(kept.practiceId, isNull);
      expect(kept.satSeconds, 300);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      await scrollToday(tester, find.text('Silent timer'));
      expect(find.text('Silent timer'), findsOneWidget);
      expect(find.text('1 day in a row'), findsOneWidget);
    });

    testWidgets('paused, the time stands until resumed', (tester) async {
      await start(tester, usedBefore: true);
      await tester.tap(find.widgetWithText(ActionChip, '5 min'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Pause'));
      await tester.pump();
      await sit(tester, const Duration(minutes: 1));
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text('5:00'), findsOneWidget);

      await tester.tap(find.text('Resume'));
      await sit(tester, const Duration(seconds: 30));
      expect(find.text('4:30'), findsOneWidget);

      // Under a minute sat: End leaves without asking, keeping nothing.
      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(await sittings().all(), isEmpty);
    });

    testWidgets('ended early, it asks: Sit on goes on, Keep keeps what was '
        'sat', (tester) async {
      await start(tester, usedBefore: true);
      await tester.tap(find.widgetWithText(ActionChip, '10 min'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await sit(tester, const Duration(minutes: 2));

      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();
      expect(find.text('End the sitting?'), findsOneWidget);
      expect(
        find.text(
          '2 minutes sat so far. Keep them among your sittings?',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Sit on'));
      await tester.pump();
      await sit(tester, const Duration(seconds: 2));
      expect(find.byType(SittingScreen), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);

      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      final kept = (await sittings().all()).single.sitting;
      expect(kept.satSeconds, greaterThanOrEqualTo(120));
      expect(kept.plannedSeconds, 600);
      expect(screen.on, isFalse);
    });

    testWidgets('ended early and discarded, nothing is kept', (tester) async {
      await start(tester, usedBefore: true);
      await tester.tap(find.widgetWithText(ActionChip, '10 min'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await sit(tester, const Duration(minutes: 2));

      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(await sittings().all(), isEmpty);
    });
  });

  group('Explore (ADR 0038, D10)', () {
    testWidgets('lists every practice; a search narrows them, without case '
        'or accents', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Explore');

      expect(find.text('What brings you here?'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'BODY');
      await tester.pumpAndSettle();
      expect(find.text('Body scan'), findsOneWidget);
      expect(find.text('Counting breaths'), findsNothing);

      await tester.enterText(find.byType(TextField), 'nothing like it');
      await tester.pumpAndSettle();
      expect(find.text('No practice matches.'), findsOneWidget);
    });

    testWidgets("a goal's tile shows what serves it, and chosen again lets "
        'go', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Explore');

      await tester.tap(find.text('Sleep').first);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Settling for sleep'));
      expect(find.text('Settling for sleep'), findsOneWidget);
      expect(find.text('Kind wishes'), findsNothing);

      await scrollTo(tester, find.text('Sleep').first, up: true);
      await tester.tap(find.text('Sleep').first);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Kind wishes'));
      expect(find.text('Kind wishes'), findsOneWidget);
    });

    testWidgets("a practice's page: how it goes, its lengths, its heart "
        'making it a favourite on every device, and Start with its first '
        'cue', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Explore');
      await tester.enterText(find.byType(TextField), 'scan');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Body scan'));
      await tester.pumpAndSettle();
      expect(find.text('How it goes'), findsOneWidget);
      expect(
        find.text(
          'Lie or sit comfortably. Feel where the body meets the ground.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(ChoiceChip, '30 min'), findsOneWidget);

      await tester.tap(find.byTooltip('Add to favourites'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favourites'), findsOneWidget);
      expect((await settings().read()).favourites, ['body-scan']);

      await tester.tap(find.widgetWithText(ChoiceChip, '15 min'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SittingScreen), findsOneWidget);
      expect(find.text('15:00'), findsOneWidget);
      expect(
        find.text(
          'Lie or sit comfortably. Feel where the body meets the ground.',
        ),
        findsOneWidget,
      );

      // A fifth in, the second cue.
      await sit(tester, const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text('Bring your attention to your feet and legs. Just notice.'),
        findsOneWidget,
      );

      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      expect((await sittings().all()).single.sitting.practiceId, 'body-scan');
    });
  });

  group('Profile (ADR 0038, D8)', () {
    testWidgets('the figures add up the sittings kept; deleting one asks '
        'first', (tester) async {
      final now = DateTime.now().toUtc();
      await keys.refresh();
      await sittings().keep(
        Sitting(
          practiceId: 'loving-kindness',
          startedAt: now,
          offsetMinutes: 0,
          plannedSeconds: 600,
          satSeconds: 600,
        ),
      );
      await start(tester, usedBefore: true);
      await goTab(tester, 'Profile');
      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      expect(find.text('Kind wishes'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);

      await tapVisible(tester, find.byTooltip('Delete'));
      expect(find.text('Delete this sitting?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await sittings().all(), hasLength(1));

      await tapVisible(tester, find.byTooltip('Delete'));
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(await sittings().all(), isEmpty);
      expect(find.text('Kind wishes'), findsNothing);
    });

    testWidgets('the streak hidden in Settings shows neither on Today nor in '
        'Profile', (tester) async {
      await keys.refresh();
      await settings().write(const EnhydraSettings(showStreak: false));
      await start(tester, usedBefore: true);

      await tester.ensureVisible(find.text('This week'));
      expect(find.text('No days in a row yet'), findsNothing);
    });
  });

  group('Settings of sitting (ADR 0038, D11)', () {
    testWidgets('what a setting does stays behind its question mark until '
        "asked (the developer's review, 3 Nov 2026)", (tester) async {
      await start(tester, usedBefore: true);
      await openSettings(tester);
      expect(find.text('While a sitting runs'), findsNothing);

      final help = find.descendant(
        of: find.widgetWithText(SwitchListTile, 'Keep the screen on'),
        matching: find.byType(HelpButton),
      );
      await tester.ensureVisible(help);
      await tester.pumpAndSettle();
      await tester.tap(help);
      await tester.pumpAndSettle();
      expect(find.text('While a sitting runs'), findsOneWidget);
    });

    testWidgets('the bell picked, the bells between and the screen are kept '
        "in the person's sealed settings", (tester) async {
      await start(tester, usedBefore: true);
      await openSettings(tester);

      await tapInSettings(tester, 'Bell');
      await tester.tap(find.text('Wooden block'));
      await tester.pumpAndSettle();
      await tapInSettings(tester, 'Bells between');
      await tester.tap(find.text('Every 5 min'));
      await tester.pumpAndSettle();
      await tapInSettings(tester, 'Keep the screen on');

      expect(
        await settings().read(),
        const EnhydraSettings(
          bell: Bell.woodBlock,
          intervalMinutes: 5,
          keepScreenOn: false,
        ),
      );
      expect(sittingRows.byId, isEmpty);
      expect(settingsRows.byId.values.single.keyId, isNotNull);
    });
  });

  group('the Journal (ADR 0038, D14)', () {
    final lighthouse = Dream(
      night: DateTime.utc(2026, 11, 2),
      title: 'The lighthouse',
      text: 'I flew over the sea to my grandmother.',
      marks: const {DreamMark.lucid},
      labels: const ['Grandmother'],
      writtenAt: DateTime.utc(2026, 11, 2, 6),
    );
    final exam = Dream(
      night: DateTime.utc(2026, 10, 20),
      text: 'Late for an exam at my old school.',
      marks: const {DreamMark.nightmare},
      writtenAt: DateTime.utc(2026, 10, 20, 7),
    );

    /// The Journal's dreams as their tiles show them, top to bottom.
    List<String> tiles(WidgetTester tester) => [
      for (final tile in tester.widgetList<ListTile>(
        find.descendant(
          of: find.byType(JournalTab),
          matching: find.byType(ListTile),
        ),
      ))
        (tile.title! as Text).data!,
    ];

    /// Every dream kept, as another device of the person reads them.
    Future<List<Dream>> kept() async => [
      for (final stored in await dreams().all()) stored.dream,
    ];

    testWidgets('a fourth tab between Explore and Profile; empty, it says '
        'that dreams are sealed on the device', (tester) async {
      await start(tester, usedBefore: true);

      expect(tabs(tester), ['Today', 'Explore', 'Journal', 'Profile']);
      await goTab(tester, 'Journal');
      expect(find.text('Your dream journal'), findsOneWidget);
      expect(
        find.textContaining('sealed on this device before it syncs'),
        findsOneWidget,
      );
    });

    testWidgets('+ opens a new dream with its text first and focused and '
        "the rest folded; saved, it is last night's, sealed", (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Journal');

      await tester.tap(find.byTooltip('Write down a dream'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'New dream'), findsOneWidget);
      final text = find.byType(TextField).first;
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: text, matching: find.byType(EditableText)),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      expect(find.text('Night, title, marks and more'), findsOneWidget);
      expect(find.text('Title (optional)'), findsNothing);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Save'))
            .onPressed,
        isNull,
        reason: 'nothing written yet',
      );

      await tester.enterText(text, 'A house by the sea.');
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();

      final dream = (await kept()).single;
      expect(dream.text, 'A house by the sea.');
      expect(dream.night, dayOf(DateTime.now()));
      expect(dreamRows.byId.values.single.keyId, isNotNull);
      expect(find.byType(JournalTab), findsOneWidget);
      expect(tiles(tester), ['A house by the sea.']);
      expect(find.textContaining('Last night'), findsOneWidget);
    });

    testWidgets('leaving a dream written but not saved asks first', (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Journal');
      await tester.tap(find.byTooltip('Write down a dream'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'A house.');
      await tester.pump();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard this dream?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('A house.'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(JournalTab), findsOneWidget);
      expect(await kept(), isEmpty);
    });

    testWidgets('the newest month first; the search reads titles, texts and '
        'labels, the marks filter', (tester) async {
      await keys.refresh();
      await dreams().add(exam);
      await dreams().add(lighthouse);
      await start(tester, usedBefore: true);
      await goTab(tester, 'Journal');

      expect(tiles(tester), ['The lighthouse', exam.text]);
      expect(
        tester.getTopLeft(find.text('November 2026')).dy,
        lessThan(tester.getTopLeft(find.text('October 2026')).dy),
      );

      await tester.enterText(find.byType(TextField), 'grandmother');
      await tester.pumpAndSettle();
      expect(tiles(tester), ['The lighthouse']);
      await tester.enterText(find.byType(TextField), 'SCHOOL');
      await tester.pumpAndSettle();
      expect(tiles(tester), [exam.text]);
      await tester.enterText(find.byType(TextField), 'mountain');
      await tester.pumpAndSettle();
      expect(find.text('No dream matches.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.widgetWithText(FilterChip, 'Lucid'));
      await tester.pumpAndSettle();
      expect(tiles(tester), ['The lighthouse']);
      await tester.tap(find.widgetWithText(FilterChip, 'Nightmare'));
      await tester.pumpAndSettle();
      expect(find.text('No dream matches.'), findsOneWidget);
    });

    testWidgets('a dream opens to read; Edit changes it; Delete asks first', (
      tester,
    ) async {
      await keys.refresh();
      await dreams().add(lighthouse);
      await start(tester, usedBefore: true);
      await goTab(tester, 'Journal');

      await tester.tap(find.text('The lighthouse'));
      await tester.pumpAndSettle();
      expect(find.text(lighthouse.text), findsOneWidget);
      expect(find.text('Grandmother'), findsOneWidget);
      expect(find.byType(TextField), findsNothing, reason: 'read, not edited');

      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      // A kept dream's editor shows everything, unfolded.
      await tester.enterText(
        find.widgetWithText(TextField, 'Title (optional)'),
        'The tall lighthouse',
      );
      await tapVisible(tester, find.widgetWithText(FilterChip, 'Recurring'));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, '4'));
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('The tall lighthouse'), findsOneWidget);
      expect(find.text('Clarity 4/5'), findsOneWidget);
      expect(
        (await kept()).single,
        lighthouse.copyWith(
          title: 'The tall lighthouse',
          marks: {DreamMark.lucid, DreamMark.recurring},
          clarity: () => 4,
        ),
      );

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this dream?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await kept(), hasLength(1));

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(await kept(), isEmpty);
      expect(dreamRows.byId, isEmpty);
      expect(find.text('Your dream journal'), findsOneWidget);
    });

    testWidgets("in the morning, Today asks for last night's dream and "
        'leads to writing it', (tester) async {
      await withClock(Clock.fixed(DateTime(2026, 11, 3, 8)), () async {
        await start(tester, usedBefore: true);

        expect(find.text("Write down last night's dream"), findsOneWidget);
        await tester.tap(find.text("Write down last night's dream"));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, 'New dream'), findsOneWidget);
      });
    });

    /// Starts Enhydra signed in, the wall clock standing at [now].
    Future<void> startAt(WidgetTester tester, DateTime now) =>
        withClock(Clock.fixed(now), () => start(tester, usedBefore: true));

    const prompt = "Write down last night's dream";

    testWidgets("Today doesn't ask in the afternoon", (tester) async {
      await startAt(tester, DateTime(2026, 11, 3, 14));
      expect(find.text(prompt), findsNothing);
    });

    testWidgets("Today doesn't ask once last night has a dream", (
      tester,
    ) async {
      await keys.refresh();
      await dreams().add(lighthouse.copyWith(night: DateTime.utc(2026, 11, 3)));
      await startAt(tester, DateTime(2026, 11, 3, 8));
      expect(find.text(prompt), findsNothing);
    });

    testWidgets("Today doesn't ask where Settings switched it off", (
      tester,
    ) async {
      await keys.refresh();
      await settings().write(const EnhydraSettings(dreamPrompt: false));
      await startAt(tester, DateTime(2026, 11, 3, 8));
      expect(find.text(prompt), findsNothing);
    });

    testWidgets("Settings' Journal switches Today's question off, in the "
        "person's sealed settings", (tester) async {
      await start(tester, usedBefore: true);
      await openSettings(tester);

      await tapInSettings(tester, "Ask for last night's dream");
      expect(
        await settings().read(),
        const EnhydraSettings(dreamPrompt: false),
      );
    });

    testWidgets("Profile's Practice counts this month's dreams and the lucid "
        'ones', (tester) async {
      await keys.refresh();
      final now = DateTime.now();
      await dreams().add(lighthouse.copyWith(night: dayOf(now)));
      await dreams().add(exam.copyWith(night: DateTime.utc(2000)));
      await start(tester, usedBefore: true);
      await goTab(tester, 'Profile');
      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Dream journal'));
      expect(find.text('This month'), findsOneWidget);
      expect(find.text('Lucid'), findsOneWidget);
    });
  });

  group('dictating a dream (ADR 0038, D15)', () {
    /// Opens a new dream from the Journal's +.
    Future<void> newDream(WidgetTester tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Journal');
      await tester.tap(find.byTooltip('Write down a dream'));
      await tester.pumpAndSettle();
    }

    final text = find.byType(TextField).first;

    testWidgets('the microphone writes what is said where the cursor stands, '
        "in the app's language, showing it listens; tapped again, it stops", (
      tester,
    ) async {
      await newDream(tester);
      await tester.enterText(text, 'I was there.');
      tester.widget<TextField>(text).controller!.selection =
          const TextSelection.collapsed(offset: 5);

      await tester.tap(find.byTooltip('Dictate'));
      await tester.pump();
      expect(speech.languages, [startsWith('en')]);
      expect(find.byTooltip('Stop dictating'), findsOneWidget);
      expect(find.text('Listening…'), findsOneWidget);

      speech.say('at the sea');
      await tester.pump();
      expect(find.text('Listening… at the sea'), findsOneWidget);
      expect(
        tester.widget<TextField>(text).controller!.text,
        'I was at the sea there.',
      );

      await tester.tap(find.byTooltip('Stop dictating'));
      await tester.pump();
      expect(speech.listening, isFalse);
      expect(find.byTooltip('Dictate'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        (await dreams().all()).single.dream.text,
        'I was at the sea there.',
      );
    });

    testWidgets('with a voice input app installed, the microphone opens it, '
        'asking what was dreamt, and what it returns goes where the cursor '
        'stands, once; cancelled, nothing (D18)', (tester) async {
      speech.app = true;
      await newDream(tester);
      await tester.enterText(text, 'I was there.');
      tester.widget<TextField>(text).controller!.selection =
          const TextSelection.collapsed(offset: 5);

      await tester.tap(find.byTooltip('Dictate'));
      await tester.pump();
      expect(speech.appOpen, isTrue);
      expect(speech.listening, isFalse, reason: 'nothing else listens');
      expect(speech.prompts, ['What did you dream?']);
      expect(find.byTooltip('Stop dictating'), findsOneWidget);

      speech.answer('at the sea');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(text).controller!.text,
        'I was at the sea there.',
      );
      expect(speech.languages, hasLength(1), reason: 'not opened again');
      expect(find.byTooltip('Dictate'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(find.byTooltip('Dictate'));
      await tester.pump();
      speech.cancel();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(text).controller!.text,
        'I was at the sea there.',
      );
      expect(find.byTooltip('Dictate'), findsOneWidget);
    });

    testWidgets("the recogniser's pause doesn't end it: it listens on, the "
        'next words after the last, until stopped', (tester) async {
      await newDream(tester);
      await tester.tap(find.byTooltip('Dictate'));
      await tester.pump();
      speech
        ..say('A house')
        ..finish();
      await tester.pump();

      expect(speech.listening, isTrue);
      expect(find.byTooltip('Stop dictating'), findsOneWidget);
      speech.say('by the sea');
      await tester.pump();
      expect(
        tester.widget<TextField>(text).controller!.text,
        'A house by the sea',
      );
    });

    testWidgets("where the device can't listen now, it says so", (
      tester,
    ) async {
      speech.listens = false;
      await newDream(tester);
      await tester.tap(find.byTooltip('Dictate'));
      await tester.pumpAndSettle();

      expect(find.textContaining("can't listen now"), findsOneWidget);
      expect(find.byTooltip('Dictate'), findsOneWidget);
    });

    testWidgets('where no speech recognition is installed, it says so and '
        'how to get one', (tester) async {
      speech.hasRecognizer = false;
      await newDream(tester);
      await tester.tap(find.byTooltip('Dictate'));
      await tester.pumpAndSettle();

      expect(find.textContaining('FUTO Voice Input'), findsOneWidget);
      expect(find.byTooltip('Dictate'), findsOneWidget, reason: 'not stuck');
    });

    testWidgets('where the device recognises no speech, there is no '
        'microphone, here or on Today', (tester) async {
      speech.supported = false;
      await withClock(Clock.fixed(DateTime(2026, 11, 3, 8)), () async {
        await start(tester, usedBefore: true);
        expect(find.text('Speak it'), findsNothing);
      });
      await goTab(tester, 'Journal');
      await tester.tap(find.byTooltip('Write down a dream'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Dictate'), findsNothing);
    });

    testWidgets("Today's Speak it opens a new dream already listening", (
      tester,
    ) async {
      await withClock(Clock.fixed(DateTime(2026, 11, 3, 8)), () async {
        await start(tester, usedBefore: true);
        await tester.tap(find.text('Speak it'));
        await tester.pumpAndSettle();
      });

      expect(find.widgetWithText(AppBar, 'New dream'), findsOneWidget);
      expect(speech.listening, isTrue);
      expect(find.byTooltip('Stop dictating'), findsOneWidget);
    });
  });

  testWidgets('signed out, it asks how to start, with an account to create '
      'where passwords are offered (ADR 0017), no GitHub (ADR 0020, D36) and '
      "no SimpleLogin (Halkyon's ADR 0055)", (tester) async {
    await start(tester, usedBefore: true, signedOut: true);

    expect(find.text('Start on enhydra.example.org:'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.textContaining('GitHub'), findsNothing);
    expect(find.textContaining('SimpleLogin'), findsNothing);
  });

  testWidgets('where no account can be made, it says so', (tester) async {
    await start(tester, usedBefore: true, signedOut: true, passwords: false);

    expect(
      find.text('enhydra.example.org offers no way to create an account.'),
      findsOneWidget,
    );
  });

  testWidgets('the account says on which instance it is signed in; signing '
      'out deletes nothing and asks how to start', (tester) async {
    await start(tester, usedBefore: true);
    await openSettings(tester);

    expect(find.text('Signed in on enhydra.example.org'), findsOneWidget);
    expect(find.text('Switch account'), findsOneWidget);

    await tapInSettings(tester, 'Sign out');

    expect(gateway.signOuts, 1);
    expect(gateway.accountDeletions, 0);
    expect(gateway.status, const SignedOut());
    expect(find.text('Start on enhydra.example.org:'), findsOneWidget);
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
    expect(find.text('Start on enhydra.example.org:'), findsOneWidget);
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

    await tapInSettings(tester, 'About Enhydra');

    expect(find.text('The source of what this instance runs:'), findsOneWidget);
    expect(
      find.text('https://code.halkyon.app/halkyon-days/halkyon'),
      findsOneWidget,
    );
  });

  group("the instance's library (ADR 0038, D16)", () {
    /// Opens Explore on an instance with the sample library.
    Future<void> exploreLibrary(WidgetTester tester) async {
      library.answer = sampleCatalogue();
      await start(tester, usedBefore: true);
      await goTab(tester, 'Explore');
    }

    /// Opens the library item [title] from Explore.
    Future<void> openItem(WidgetTester tester, String title) async {
      await exploreLibrary(tester);
      await scrollTo(tester, find.text(title));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    testWidgets('an instance without a library shows nothing of one: no '
        'section in Explore, no credits in Settings', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Explore');
      await scrollTo(tester, find.text('Kind wishes'));
      expect(find.text('From enhydra.example.org'), findsNothing);

      await openSettings(tester);
      expect(find.text('Library credits'), findsNothing);
    });

    testWidgets('a chosen chip keeps its icon: no check over it (the '
        "developer's review, 5 Nov 2026)", (tester) async {
      await exploreLibrary(tester);
      await scrollTo(tester, find.text('From enhydra.example.org'));
      final chips = tester.widgetList<ChoiceChip>(
        find.byWidgetPredicate(
          (widget) => widget is ChoiceChip && widget.avatar != null,
        ),
      );
      expect(chips, isNotEmpty);
      expect(chips.every((chip) => chip.showCheckmark == false), isTrue);
    });

    group('spoken languages (5 Nov 2026)', () {
      const german = LibraryItem(
        id: 'abendruhe',
        title: 'Abendruhe',
        category: 'meditation',
        language: 'de-CH',
        audio: [
          LibraryAudio(file: 'b.mp3', durationSeconds: 300, size: 1),
        ],
        licence: 'CC0',
        credit: 'Niemand',
      );

      testWidgets('asked only where the library has several', (tester) async {
        await exploreLibrary(tester);
        await scrollTo(tester, find.text('From enhydra.example.org'));
        expect(find.text('Spoken language'), findsNothing);
      });

      testWidgets('where it has several, the items of those chosen show, '
          'several at once, none meaning every one', (tester) async {
        final sample = sampleCatalogue();
        library.answer = sample.copyWith(items: [...sample.items, german]);
        await start(tester, usedBefore: true);
        await goTab(tester, 'Explore');
        await scrollTo(tester, find.text('Spoken language'));
        await scrollTo(tester, find.text('Abendruhe'));
        expect(find.textContaining('· German ·'), findsOneWidget);

        await scrollTo(tester, find.widgetWithText(FilterChip, 'English'));
        await tester.tap(find.widgetWithText(FilterChip, 'English'));
        await tester.pumpAndSettle();
        expect(find.text('Abendruhe'), findsNothing);
        expect(find.text('Evening rest'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilterChip, 'German'));
        await tester.pumpAndSettle();
        await scrollTo(tester, find.text('Abendruhe'));
        expect(find.text('Abendruhe'), findsOneWidget);
      });
    });

    testWidgets("Explore shows the instance's courses and items below the "
        'practices, by category and by the search', (tester) async {
      await exploreLibrary(tester);

      await scrollTo(tester, find.text('From enhydra.example.org'));
      expect(find.text('A calm week'), findsOneWidget);
      expect(find.text('Course · 2 lessons'), findsOneWidget);
      await scrollTo(tester, find.text('Box breathing'));
      expect(find.text('Soft rain'), findsOneWidget);
      // The operator's own category, named as the manifest names it.
      expect(find.text('Breathwork'), findsWidgets);

      await scrollTo(tester, find.text('Sounds'), up: true);
      await tester.tap(find.text('Sounds'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Soft rain'));
      expect(find.text('Evening rest'), findsNothing);
      expect(find.text('A calm week'), findsNothing);

      await scrollTo(tester, find.byType(TextField), up: true);
      await tester.enterText(find.byType(TextField), 'evening');
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('All').last);
      await tester.tap(find.text('All').last);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Evening rest'));
      expect(find.text('Soft rain'), findsNothing);
    });

    testWidgets('an item plays its recording chosen; played to its end it '
        'counts as a sitting', (tester) async {
      await openItem(tester, 'Evening rest');

      expect(find.text('With Sample Speaker'), findsOneWidget);
      expect(
        find.text('Credit: Sample Speaker, for the example instance'),
        findsOneWidget,
      );
      expect(find.text('Licence: CC BY 4.0'), findsOneWidget);
      await tester.tap(find.text('Long'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play · 20 min'));
      await tester.pumpAndSettle();

      const long =
          'https://enhydra.example.org/library/'
          'bbbbbbbbbbbbbbbbbbbbbbbb.mp3?access=signed-access';
      expect(guide.calls, ['play $long']);
      expect(find.text('Pause'), findsOneWidget);
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(guide.calls.last, 'pause');
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();

      guide.finish();
      await tester.pumpAndSettle();

      expect(find.text('Well sat'), findsOneWidget);
      final kept = await sittings().all();
      expect(kept.single.sitting.practiceId, 'library/evening-rest');
      expect(kept.single.sitting.satSeconds, 1200);
    });

    testWidgets('stopped before its end, nothing is kept', (tester) async {
      await openItem(tester, 'Evening rest');
      await tester.tap(find.text('Play · 5 min'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Stop'));
      await tester.pumpAndSettle();

      expect(guide.calls.last, 'stop');
      expect(await sittings().all(), isEmpty);
    });

    testWidgets("a course's lessons, each ticked once played to its end, "
        'its done ones counted', (tester) async {
      await exploreLibrary(tester);
      await scrollTo(tester, find.text('A calm week'));
      await tester.tap(find.text('A calm week'));
      await tester.pumpAndSettle();
      expect(find.text('Meditation · 0 of 2 done'), findsOneWidget);
      expect(find.text('Evening one'), findsOneWidget);

      await tester.tap(find.text('Evening one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play · 5 min'));
      await tester.pumpAndSettle();
      guide.finish();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Meditation · 1 of 2 done'), findsOneWidget);
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
      expect(
        await LessonRepository.sealed(lessonRows, keys).done(),
        {(course: 'calm-week', item: 'evening-rest')},
      );
    });

    testWidgets('a favourite of the library shows on Today', (tester) async {
      await openItem(tester, 'Evening rest');
      await tester.tap(find.byTooltip('Add to favourites'));
      await tester.pumpAndSettle();

      expect(
        (await settings().read()).favourites,
        ['library/evening-rest'],
      );
      await goTab(tester, 'Today');
      await scrollTo(tester, find.text('Evening rest'));
      expect(find.text('Evening rest'), findsOneWidget);
    });

    testWidgets('kept on the device on asking, then played from there, and '
        'removed again', (tester) async {
      await openItem(tester, 'Soft rain');

      await tester.tap(find.text('Keep on this device'));
      await tester.pumpAndSettle();
      expect(downloads.fetched.keys, ['cccccccccccccccccccccccc.ogg']);
      expect(find.text('Remove from this device'), findsOneWidget);

      await tester.tap(find.text('Play · 30 min'));
      await tester.pumpAndSettle();
      expect(
        guide.calls.single,
        'play /device/library/cccccccccccccccccccccccc.ogg',
      );
      await tester.tap(find.byTooltip('Stop'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Remove from this device'));
      await tester.pumpAndSettle();
      expect(downloads.fetched, isEmpty);
      expect(find.text('Keep on this device'), findsOneWidget);
    });

    testWidgets("one that can't be fetched says so", (tester) async {
      await openItem(tester, 'Soft rain');
      downloads.fails = true;

      await tester.tap(find.text('Keep on this device'));
      await tester.pumpAndSettle();

      expect(
        find.text("It couldn't be fetched. Try again when you're online."),
        findsOneWidget,
      );
      expect(find.text('Keep on this device'), findsOneWidget);
    });

    testWidgets('a sound plays looped under a silent sitting', (tester) async {
      await openItem(tester, 'Soft rain');
      expect(find.text('Sit in silence with this sound'), findsOneWidget);

      await tester.tap(find.text('Sit in silence with this sound'));
      await sit(tester, const Duration(seconds: 2));

      expect(find.byType(SittingScreen), findsOneWidget);
      const rain =
          'https://enhydra.example.org/library/'
          'cccccccccccccccccccccccc.ogg?access=signed-access';
      expect(guide.calls, ['play $rain loop']);
    });

    testWidgets("Settings lists the library's credits and licences", (
      tester,
    ) async {
      library.answer = sampleCatalogue();
      await start(tester, usedBefore: true);
      await openSettings(tester);

      await tapInSettings(tester, 'Library credits');

      expect(find.textContaining('Credit: Sample Recordist'), findsOneWidget);
      expect(find.textContaining('Licence: CC0 1.0'), findsOneWidget);
    });
  });
}
