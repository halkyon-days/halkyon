import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart' show MemoryDocumentShelf;
import 'package:halkyone_taygete_flutter/src/app/taygete_app.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/data/taygete_archive_file.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/today_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/chosen_place_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_connect.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/firmware_relay_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/polar_loop.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_source_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/offline_maps.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/widget/map_tiles.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/data/moving_more.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/recorder_music.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/stored_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/widget/body_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/widget/profile_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/announce_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/device_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/record_sheet.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_bar.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/place_search_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_files.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_session_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/widget/weight_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/progress_cards.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/week_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_screen.dart';
import 'package:halkyone_taygete_flutter/src/tabs/maps_tab.dart';
import 'package:halkyone_taygete_flutter/src/tabs/record_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_firmware_relay.dart';
import '../support/fake_health_platform.dart';
import '../support/fake_loop_platform.dart';
import '../support/fake_movement_platform.dart';
import '../support/fake_place_search_gateway.dart';
import '../support/fake_recorder_platform.dart';
import '../support/fake_route_files.dart';
import '../support/fake_routing_gateway.dart';
import '../support/fake_weather_gateway.dart';
import '../support/memory_content_key_gateway.dart';
import '../support/memory_day_gateway.dart';
import '../support/memory_profile_gateway.dart';
import '../support/memory_sealed_rows.dart';
import '../support/memory_workout_gateway.dart';

void main() {
  final builtIn = Instance.parse('taygete.example.org')!;
  late MemoryInstanceStore store;

  /// The device's appearance and language, kept from start to start.
  late MemoryLookStore looks;
  late FakeAuthGateway gateway;
  late List<SignedIn> opened;
  late MemorySignInAddresses addresses;
  late MemoryFileSaver saver;
  late FakeFilePicker picker;

  /// What the next sync throws; null goes through.
  Exception? syncFailure;

  setUp(() {
    syncFailure = null;
    store = MemoryInstanceStore();
    looks = MemoryLookStore();
    gateway = FakeAuthGateway();
    addresses = MemorySignInAddresses();
    opened = [];
    saver = MemoryFileSaver();
    picker = FakeFilePicker();
  });

  /// Starts Taygete on a new install ([usedBefore] false), where nobody is
  /// signed in, or on one that chose its instance before, signed in unless
  /// [signedOut].
  /// Puts the test in a region weighing in kilograms (D64): the tests' own,
  /// en_US, weighs in pounds.
  void inKilograms(WidgetTester tester) {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }

  Future<void> start(
    WidgetTester tester, {
    bool usedBefore = false,
    bool signedOut = false,
    bool passwords = true,
    RecordingDevice? recording,
    WorkoutRepository? workouts,
    bool mapReachable = true,
    MapSource? mapSource,
    HealthConnect? health,
    ProfileRepository? profile,
    DayRepository? days,
    PolarLoop? loop,
    PlanRepository? plans,
    RouteRepository? routes,
    PlaceRepository? places,
    WeightRepository? weights,
    StrengthPlanRepository? strengthPlans,
    StrengthSessionStore? strengthSession,
    RoutingGateway? routing,
    PlaceSearchGateway? placeSearch,
    WeatherGateway? weather,
    MovingMore? movement,
    OfflineMaps? offlineMaps,
    RouteFiles? routeFiles,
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
      TaygeteApp(
        choice: choice,
        checker: FakeInstanceChecker({builtIn}),
        appBuild: 1,
        shelf: MemoryDocumentShelf(),
        look: look,
        countryNames: MemoryCountryNames(const {}),
        open: (instance) async => TaygeteDependencies(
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
          appVersion: (version: '0.1.0', build: 7),
          sourceCodeUrl: () async =>
              'https://code.halkyon.app/halkyon-days/halkyon',
          openPerson: (person) async {
            opened.add(person);
            return TaygetePerson(
              person,
              sync: SyncService(
                ({required onMerge}) async {
                  if (syncFailure case final failure?) {
                    throw failure;
                  }
                },
                debounce: const Duration(days: 1),
              ),
              workouts:
                  workouts ??
                  WorkoutRepository.sealed(
                    MemoryWorkoutGateway(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => null,
                    ),
                  ),
              profile:
                  profile ??
                  ProfileRepository.sealed(
                    MemoryProfileGateway(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => null,
                    ),
                    person: person.authUserId,
                  ),
              days:
                  days ??
                  DayRepository.sealed(
                    MemoryDayGateway(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => null,
                    ),
                  ),
              plans:
                  plans ??
                  PlanRepository.sealed(
                    MemorySealedRows(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => FakeAccountCrypto().keysNumbered(1),
                    ),
                  ),
              routes:
                  routes ??
                  RouteRepository.sealed(
                    MemorySealedRows(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => FakeAccountCrypto().keysNumbered(1),
                    ),
                  ),
              places:
                  places ??
                  PlaceRepository.sealed(
                    MemorySealedRows(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => FakeAccountCrypto().keysNumbered(1),
                    ),
                  ),
              chosenPlace: ChosenPlaceStore(),
              weights:
                  weights ??
                  WeightRepository.sealed(
                    MemorySealedRows(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => FakeAccountCrypto().keysNumbered(1),
                    ),
                  ),
              strengthPlans:
                  strengthPlans ??
                  StrengthPlanRepository.sealed(
                    MemorySealedRows(),
                    TaygeteKeys(
                      MemoryContentKeyGateway(),
                      FakeContentCipher(),
                      () async => FakeAccountCrypto().keysNumbered(1),
                    ),
                  ),
              strengthSession: strengthSession ?? StrengthSessionStore(),
              routing: routing ?? FakeRoutingGateway(),
              placeSearch:
                  placeSearch ?? FakePlaceSearchGateway(isOffered: false),
              weather: weather ?? FakeWeatherGateway(),
              movement: movement,
              recording: recording,
              health: health,
              loop: loop,
              maps: MapSourceRepository(
                _FakeMapSourceGateway(
                  mapReachable ? mapSource ?? openFreeMap : null,
                ),
              ),
              // No tiles: widget tests reach no network.
              mapTiles: (source) => const SizedBox.shrink(),
              offlineMaps: offlineMaps,
              routeFiles: routeFiles,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The route planner's help, behind its question mark rather than over
  /// the map (D63): opened, read and closed.
  Future<void> expectRouteHelp(WidgetTester tester) async {
    const help =
        'Tap the map to add a waypoint, tap one to take it off. Hold '
        'one to drag it, or hold the line to pull out another.';
    expect(find.text(help), findsNothing);
    await tester.tap(find.byTooltip("What's this?"));
    await tester.pumpAndSettle();
    expect(find.text('Planning a route'), findsOneWidget);
    expect(find.text(help), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  /// Goes to the tab [label] of the navigation bar (ADR 0030, D60).
  Future<void> goTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens Profile's Progress, behind the person's own tab, every Halkyon
  /// app's first.
  Future<void> openProgress(WidgetTester tester) async {
    await goTab(tester, 'Profile');
    await tester.tap(find.widgetWithText(Tab, 'Progress'));
    await tester.pumpAndSettle();
  }

  /// The Record tab's button, saying [label].
  Finder startFor([String activity = 'Running']) => find.descendant(
    of: find.ancestor(
      of: find.text(activity),
      matching: find.byType(ActivityCard),
    ),
    matching: find.text('Start'),
  );

  /// The Record sheet's own Start, over the cards' (D60).
  final sheetStart = find.descendant(
    of: find.byType(SheetScaffold),
    matching: find.text('Start'),
  );

  /// Opens Settings from Home's cog.
  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  /// Taps [text] in Settings, scrolled into view: the account and About
  /// are near the foot, below the device's look and Taygete's own screens.
  Future<void> tapInSettings(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  testWidgets('Settings export everything as a file named by the day, and '
      'import it back: what the account lacks, a second time nothing new, '
      'and a file that is none refused', (tester) async {
    final plans = PlanRepository.sealed(
      MemorySealedRows(),
      TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      ),
    );
    final plan = await plans.save(
      const PlanContent(name: 'Intervals', blocks: []),
    );
    await start(tester, usedBefore: true, plans: plans);
    await openSettings(tester);

    await withClock(Clock.fixed(DateTime(2026, 12, 3)), () async {
      await tapInSettings(tester, 'Export everything');
    });
    expect(saver.saved.single.name, 'Taygete 2026-12-03.zip');
    expect(saver.saved.single.mimeType, 'application/zip');
    expect(find.text('Everything exported.'), findsOneWidget);
    final file = saver.saved.single.bytes;
    expect(readTaygeteArchive(file).plans.single.id, plan);

    // the plan gone, as from an account that lacks it
    await plans.delete(plan);
    picker.next = (name: 'Taygete 2026-12-03.zip', bytes: file);
    await tapInSettings(tester, 'Import');
    expect(picker.asked.last, ['zip']);
    expect(find.text('1 entry imported.'), findsOneWidget);
    expect((await plans.all()).single.id, plan);

    await tapInSettings(tester, 'Import');
    expect(
      find.text('Nothing new: everything in this file is here already.'),
      findsOneWidget,
    );

    picker.next = (name: 'notes.zip', bytes: Uint8List.fromList([1, 2, 3]));
    await tapInSettings(tester, 'Import');
    expect(
      find.text("This file isn't an export from Taygete."),
      findsOneWidget,
    );
    expect(await plans.all(), hasLength(1));
  });

  testWidgets("Settings choose the app's appearance and language, first of "
      "Taygete's own: a choice applies at once and stays after a restart", (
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

  testWidgets("a new install chooses its instance first, in Taygete's words and "
      'look', (tester) async {
    await start(tester);

    expect(
      find.byWidgetPredicate(
        (widget) => widget is BrandWordmark && widget.product == 'Taygete',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Choose the instance to keep your workouts on. Someone runs each one; '
        'you can add others later.',
      ),
      findsOneWidget,
    );
    expect(find.text('taygete.example.org'), findsOneWidget);
    expect(find.text('Another instance'), findsOneWidget);
    expect(opened, isEmpty, reason: 'nothing made anywhere yet');
  });

  testWidgets("the build's instance in one tap, then how to start on it, "
      'making no account by itself (ADR 0020, D25)', (tester) async {
    await start(tester);

    await tester.tap(find.text('taygete.example.org'));
    await tester.pumpAndSettle();

    expect(find.text('Start on taygete.example.org:'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets("an account's home says where workouts come from while it has "
      'none', (tester) async {
    await start(tester, usedBefore: true);

    expect(opened.single, FakeAuthGateway.person);
    expect(find.text('No workouts yet'), findsOneWidget);
    expect(
      find.text('Workouts recorded on your phone show here.'),
      findsOneWidget,
    );
    // A device that doesn't record (the desktop) offers no recording.
    expect(find.text('Record'), findsNothing);
  });

  group('the tabs (ADR 0030, D60)', () {
    late Directory folder;

    setUp(() => folder = Directory.systemTemp.createTempSync('taygete-tabs'));
    tearDown(() => folder.deleteSync(recursive: true));

    /// A phone, which records.
    RecordingDevice phone() => (
      platform: FakeRecorderPlatform(),
      file: File('${folder.path}/recording.txt'),
      devices: {
        for (final kind in DeviceKind.values)
          kind: DeviceStore(File('${folder.path}/${kind.name}.json')),
      },
      announces: AnnounceStore(File('${folder.path}/announce.json')),
    );

    /// The navigation bar's tabs, in order.
    List<String> tabs(WidgetTester tester) => [
      for (final destination
          in tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .destinations)
        (destination as NavigationDestination).label,
    ];

    testWidgets('a phone that records has Home, Maps, Record, Groups and '
        'Profile', (tester) async {
      await start(tester, usedBefore: true, recording: phone());

      expect(tabs(tester), ['Home', 'Maps', 'Record', 'Groups', 'Profile']);
      await goTab(tester, 'Record');
      expect(startFor(), findsOneWidget);
    });

    testWidgets("a phone's Profile has every Halkyon app's Profile tab "
        'first, then Progress and Days (D60)', (tester) async {
      await start(tester, usedBefore: true, recording: phone());

      await goTab(tester, 'Profile');

      final profileTabs = find.descendant(
        of: find.byType(ScreenTabs),
        matching: find.byType(Tab),
      );
      expect(
        [for (final tab in tester.widgetList<Tab>(profileTabs)) tab.text],
        ['Profile', 'Progress', 'Days'],
      );
      expect(find.widgetWithText(ListTile, 'Public profile'), findsOneWidget);
      await openProgress(tester);
      expect(find.byType(WeeksCard), findsOneWidget);
    });

    testWidgets("a device that doesn't record has no Record tab, and its "
        'plans beside the days in Profile', (tester) async {
      await start(tester, usedBefore: true);

      expect(tabs(tester), ['Home', 'Maps', 'Groups', 'Profile']);
      await goTab(tester, 'Profile');
      expect(find.widgetWithText(Tab, 'Progress'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Days'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Plans'), findsOneWidget);
    });

    testWidgets('Groups says they come later', (tester) async {
      await start(tester, usedBefore: true);

      await goTab(tester, 'Groups');

      expect(find.text('Groups come later'), findsOneWidget);
    });

    testWidgets('the tab shown chosen again scrolls its first screen back to '
        "the top (the developer's, 17 Nov 2026, as Halkyon's and Myrmex's)", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      // The person's own tab is short since ADR 0067: a low window
      // scrolls it.
      tester.view.physicalSize = const Size(412, 340);
      await tester.pumpAndSettle();
      await goTab(tester, 'Profile');
      double scrolled() => [
        for (final scrollable in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        ))
          if (scrollable.position.axis == Axis.vertical)
            scrollable.position.pixels,
      ].fold(0, (a, b) => a > b ? a : b);

      await tester.dragFrom(const Offset(200, 250), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(scrolled(), greaterThan(100));
      await goTab(tester, 'Profile');
      expect(scrolled(), 0);
    });

    testWidgets('the tabs wash down from the top in carrot, the warm end of '
        "Taygete's icon", (tester) async {
      await start(tester, usedBefore: true);

      final wash = tester.element(find.byType(TopGradient).first);
      expect(ScreenColor.of(wash), PaletteColor.carrot.background);
    });

    testWidgets('an editor covers the tabs; going back, the tab is where it '
        'was', (tester) async {
      await start(tester, usedBefore: true);
      await goTab(tester, 'Maps');

      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('New route'), findsOneWidget);
    });

    testWidgets("Home's and Profile's cog leads to Settings, as Learn's", (
      tester,
    ) async {
      await start(tester, usedBefore: true);

      for (final tab in ['Home', 'Profile']) {
        await goTab(tester, tab);
        expect(find.byTooltip('Account'), findsNothing);
        await openSettings(tester);
        expect(find.text('Settings'), findsOneWidget, reason: tab);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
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

    testWidgets('Settings groups where sync stands first, with Sync now, then '
        'the training, then the account, About Taygete last and the '
        'version small at the very foot', (tester) async {
      await start(tester, usedBefore: true);
      await openSettings(tester);

      expect(find.text('Sync now'), findsOneWidget);
      final order = [
        'Sync',
        'Your body',
        'Account',
        'Sign out',
        'About Taygete',
        'Version 0.1.0 (build 7)',
      ].map((text) => tester.getTopLeft(find.text(text)).dy).toList();
      expect(order, [...order]..sort());
    });

    testWidgets("from medium windows on, a rail with Taygete's icon on top", (
      tester,
    ) async {
      await start(tester, usedBefore: true);
      tester.view.physicalSize = const Size(1000, 800);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.bySemanticsLabel('Taygete'),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('signed out, it asks how to start, with an account to create '
      'where passwords are offered (ADR 0017), no GitHub (ADR 0020, D36) and '
      "no SimpleLogin (Halkyon's ADR 0055)", (tester) async {
    await start(tester, usedBefore: true, signedOut: true);

    expect(find.text('Start on taygete.example.org:'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.textContaining('GitHub'), findsNothing);
    expect(find.textContaining('SimpleLogin'), findsNothing);
  });

  testWidgets('where no account can be made, it says so', (tester) async {
    await start(tester, usedBefore: true, signedOut: true, passwords: false);

    expect(
      find.text('taygete.example.org offers no way to create an account.'),
      findsOneWidget,
    );
  });

  testWidgets('the account says on which instance it is signed in; signing '
      'out deletes nothing and asks how to start', (tester) async {
    await start(tester, usedBefore: true);
    await openSettings(tester);

    expect(find.text('Signed in on taygete.example.org'), findsOneWidget);
    expect(find.text('Switch account'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(gateway.signOuts, 1);
    expect(gateway.accountDeletions, 0);
    expect(gateway.status, const SignedOut());
    expect(find.text('Start on taygete.example.org:'), findsOneWidget);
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
    expect(find.text('Start on taygete.example.org:'), findsOneWidget);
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

    await tapInSettings(tester, 'About Taygete');

    expect(find.text('The source of what this instance runs:'), findsOneWidget);
    expect(
      find.text('https://code.halkyon.app/halkyon-days/halkyon'),
      findsOneWidget,
    );
  });

  testWidgets('without Health Connect, the account sheet offers none', (
    tester,
  ) async {
    await start(tester, usedBefore: true);
    await openSettings(tester);

    expect(find.text('Health Connect'), findsNothing);
  });

  group('equipment (ADR 0034)', () {
    late TaygeteKeys keys;
    late PlaceRepository places;

    setUp(() async {
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      await keys.refresh();
      places = PlaceRepository.sealed(MemorySealedRows(), keys);
    });

    tearDown(() => keys.dispose());

    Future<void> openEquipment(WidgetTester tester) async {
      await start(tester, usedBefore: true, places: places);
      await openSettings(tester);
      await tester.tap(find.text('Equipment'));
      await tester.pumpAndSettle();
    }

    testWidgets('a place added from what a gym usually has lists its '
        'equipment, is kept, and is where the person trains now', (
      tester,
    ) async {
      await openEquipment(tester);
      expect(find.text('No places yet'), findsOneWidget);

      await tester.tap(find.text('Add a place'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A gym'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Gym'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Gym'), findsOneWidget);
      expect(find.text('Where you train now'), findsOneWidget);
      expect(find.text('Trap bar'), findsOneWidget);
      expect(find.text('4 × 20 kg'), findsOneWidget, reason: 'the barbells');
      final kept = await tester.runAsync(places.all);
      expect(kept!.single.content, PlaceContent.gym('Gym'));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Gym'), findsOneWidget);
      expect(
        find.text('Where you train now · 11 pieces of equipment'),
        findsOneWidget,
      );
    });

    testWidgets("an item's own weight changed is kept as it is changed", (
      tester,
    ) async {
      await tester.runAsync(() => places.save(PlaceContent.home('Home')));
      await openEquipment(tester);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Barbell'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Its own weight'),
        '15',
      );
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('15 kg'), findsOneWidget);
      final kept = await tester.runAsync(places.all);
      expect(kept!.single.content!.items.first.grams, 15000);
    });

    testWidgets('the plate calculator loads each set and says what changes '
        'between them', (tester) async {
      await tester.runAsync(() => places.save(PlaceContent.home('Home')));
      await openEquipment(tester);
      await tester.tap(find.byTooltip('Plate calculator'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Weights, kg'),
        '60, 80, 41',
      );
      await tester.pumpAndSettle();

      expect(find.text('Each side, from the inside: 20 kg'), findsOneWidget);
      expect(
        find.text('Each side, from the inside: 20 kg + 10 kg'),
        findsOneWidget,
      );
      // 41 kg: 40 kg is as close as the plates come, 10 kg a side, the
      // outer 10 kg off first.
      expect(find.text('Take off 10 kg + 20 kg'), findsOneWidget);
      expect(find.text('Put on 20 kg'), findsOneWidget);
      expect(find.text('Put on 10 kg'), findsNWidgets(2));
      expect(find.text('5 plates move on each side'), findsOneWidget);
      expect(
        find.text(
          '1 kg below what you asked for: the plates make no closer weight',
        ),
        findsOneWidget,
      );
    });
  });

  group('strength plans (ADR 0035)', () {
    late TaygeteKeys keys;
    late StrengthPlanRepository plans;
    late PlaceRepository places;
    late WorkoutRepository workouts;

    setUp(() async {
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      await keys.refresh();
      plans = StrengthPlanRepository.sealed(MemorySealedRows(), keys);
      places = PlaceRepository.sealed(MemorySealedRows(), keys);
      workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
    });

    tearDown(() async {
      await plans.dispose();
      keys.dispose();
    });

    Future<void> openPlans(WidgetTester tester) async {
      await start(
        tester,
        usedBefore: true,
        strengthPlans: plans,
        places: places,
        workouts: workouts,
      );
      // Without a Record tab, the plans are beside the days in Profile.
      await goTab(tester, 'Profile');
      final tab = find.widgetWithText(Tab, 'Plans');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
    }

    testWidgets('a plan made of a catalogued exercise is saved with its '
        'usual sets and listed', (tester) async {
      await openPlans(tester);
      await tester.tap(find.text('New strength plan'));
      await tester.pumpAndSettle();

      final save = find.widgetWithText(TextButton, 'Save');
      expect(tester.widget<TextButton>(save).onPressed, isNull);
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Day B');
      await tester.tap(find.text('Add exercise'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'push');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Push-up'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(save).onPressed, isNotNull);

      await tester.tap(save);
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('Day B'), findsOneWidget);
      expect(find.text('1 exercise · 3 sets'), findsOneWidget);
      final [kept] = (await tester.runAsync(plans.all))!;
      expect(kept.content!.exercises.single.id, 'pushUp');
    });

    testWidgets('a plan says what the place trained at lacks for it', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await places.save(PlaceContent.home('Home'));
        await plans.save(
          StrengthPlanContent(
            name: 'Day A',
            blocks: [
              StrengthBlock(
                exercises: [
                  PlannedExercise(
                    exercise: catalogued('backSquat')!,
                    sets: const [StrengthSet(reps: 5, grams: 60000)],
                  ),
                  PlannedExercise(
                    exercise: catalogued('pullUp')!,
                    sets: const [StrengthSet(reps: 8)],
                  ),
                ],
              ),
            ],
          ),
        );
      });
      await openPlans(tester);

      // Home has a pull-up bar, but no rack.
      expect(find.textContaining('Missing here: a rack'), findsOneWidget);
    });

    testWidgets('a session runs set by set with its rest, and is saved as '
        'a workout listing its sets', (tester) async {
      await tester.runAsync(
        () => plans.save(
          StrengthPlanContent(
            name: 'Push',
            blocks: [
              StrengthBlock(
                exercises: [
                  PlannedExercise(
                    exercise: catalogued('pushUp')!,
                    sets: const [
                      StrengthSet(reps: 10),
                      StrengthSet(reps: 8),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await openPlans(tester);
      await tester.tap(find.byTooltip('Start'));
      await tester.pumpAndSettle();

      expect(find.text('Set 1 of 2'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Done'));
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      expect(find.text('Skip rest'), findsOneWidget);
      await tester.tap(find.text('Skip rest'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('Set 2 of 2'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Done'));
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      expect(find.text('Every set is through.'), findsOneWidget);
      await tester.tap(find.text('Finish and save'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('2 sets'), findsOneWidget);
      expect(find.text('Push-up'), findsOneWidget);
      expect(find.text('10 reps'), findsOneWidget);
      expect(find.text('8 reps'), findsOneWidget);
      final [saved] = (await tester.runAsync(workouts.all))!;
      expect(saved.content!.activity, Activity.strength);
      expect(saved.content!.strength!.sets, hasLength(2));
    });
  });

  group('moving more (ADR 0037)', () {
    late Directory folder;
    late FakeRecorderPlatform recorder;
    late FakeMovementPlatform platform;
    late MovingMore movement;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('movement');
      recorder = FakeRecorderPlatform();
      platform = FakeMovementPlatform();
      // In memory: the file's own tests are MovingMore's.
      movement = MovingMore(platform, recorder);
    });

    tearDown(() => folder.deleteSync(recursive: true));

    Future<void> startWith(WidgetTester tester) => start(
      tester,
      usedBefore: true,
      recording: (
        platform: recorder,
        file: File('${folder.path}/recording.txt'),
        devices: {
          for (final kind in DeviceKind.values)
            kind: DeviceStore(File('${folder.path}/${kind.name}.json')),
        },
        announces: AnnounceStore(File('${folder.path}/announce.json')),
      ),
      movement: movement,
    );

    Future<void> openMovement(WidgetTester tester) async {
      await startWith(tester);
      await openSettings(tester);
      await tester.tap(find.text('Moving more'));
      await tester.pumpAndSettle();
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
    }

    testWidgets("the switches' explanations wait behind their question marks "
        '(D64)', (tester) async {
      await openMovement(tester);
      const hint =
          'When the phone counted hardly a step for a while; never while '
          'recording or in a car.';
      expect(find.text(hint), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.widgetWithText(SwitchListTile, 'Remind me to move'),
          matching: find.byType(HelpButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(hint), findsOneWidget);
      expect(platform.configured, [null], reason: 'nothing switched');
    });

    testWidgets('reminders turned on ask for the permissions, and the job '
        'gets the settings and the words, each change again', (tester) async {
      await openMovement(tester);
      expect(platform.configured, [null], reason: 'off as the app opened');

      await tester.tap(find.text('Remind me to move'));
      await settle(tester);
      expect(recorder.asked.last, {
        RecorderPermission.activity,
        RecorderPermission.notifications,
      });
      final on = platform.configured.last!;
      expect((on['settings']! as Map)['remind'], isTrue);
      expect((on['texts']! as Map)['remindTitle'], 'Time to move');
      expect(
        (on['texts']! as Map)['remindText'],
        '30 minutes with hardly a step. Up for a short walk?',
      );

      await tester.tap(find.text('30 min still'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('45 min still').last);
      await settle(tester);
      expect(movement.read().idleMinutes, 45);
      expect(
        (platform.configured.last!['texts']! as Map)['remindText'],
        '45 minutes with hardly a step. Up for a short walk?',
      );

      await tester.tap(find.text('Sat'));
      await settle(tester);
      expect(movement.read().days, {1, 2, 3, 4, 5, 6});
    });

    testWidgets('refused the permissions, it stays off and says why', (
      tester,
    ) async {
      recorder.allows = {};
      await openMovement(tester);
      await tester.tap(find.text('Suggest workouts'));
      await settle(tester);
      expect(movement.read().suggest, isFalse);
      expect(
        find.text(
          'Taygete needs the physical activity and notification permissions '
          'for this.',
        ),
        findsOneWidget,
      );
    });

    testWidgets("on a phone that doesn't count steps, neither can be turned "
        'on', (tester) async {
      platform.counts = false;
      await openMovement(tester);
      expect(
        find.text(
          "This phone doesn't count steps, so it can neither remind nor "
          'suggest.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Remind me to move'),
            )
            .onChanged,
        isNull,
      );
    });

    testWidgets('a suggested walk tapped opens the Record sheet for walking', (
      tester,
    ) async {
      await startWith(tester);
      platform.tap(Activity.walking);
      await tester.pumpAndSettle();
      expect(find.byType(SheetScaffold), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SheetScaffold),
          matching: find.text('Walking'),
        ),
        findsWidgets,
      );
    });
  });

  group('your body (ADR 0030, D33)', () {
    late TaygeteKeys keys;
    late ProfileRepository profile;

    setUp(() {
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      profile = ProfileRepository.sealed(
        MemoryProfileGateway(),
        keys,
        person: 'alice',
      );
    });

    tearDown(() => keys.dispose());

    Future<void> openBody(WidgetTester tester) async {
      await start(tester, usedBefore: true, profile: profile);
      await openSettings(tester);
      await tester.tap(find.text('Your body'));
      await tester.pumpAndSettle();
    }

    testWidgets("Your body shows the weight in the region's unit until one is "
        'picked, and one left alone stays as it was (D64)', (tester) async {
      await tester.runAsync(
        () => profile.save(const ProfileContent(weightKg: 64.5)),
      );
      await openBody(tester);
      final weight = find.widgetWithText(TextFormField, 'Weight');
      final units = find.byType(SegmentedButton<WeightUnit>);
      final form = find
          .descendant(
            of: find.byType(ProfileForm),
            matching: find.byType(Scrollable),
          )
          .first;
      Future<void> save() async {
        await tester.scrollUntilVisible(
          find.text('Save'),
          300,
          scrollable: form,
        );
        await tester.tap(find.text('Save'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
      }

      // en_US weighs in pounds; 64.5 kg is 142.2 lb, rounded.
      expect(
        find.descendant(of: weight, matching: find.text('142.2')),
        findsOneWidget,
      );
      await save();
      expect(
        await tester.runAsync(profile.read),
        const ProfileContent(weightKg: 64.5),
        reason: 'neither rounded through pounds nor a unit picked',
      );

      await tester.tap(find.text('Your body'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: units, matching: find.text('kg')),
      );
      await tester.pump();
      expect(
        find.descendant(of: weight, matching: find.text('64.5')),
        findsOneWidget,
      );
      await save();
      expect(
        await tester.runAsync(profile.read),
        const ProfileContent(weightKg: 64.5, weightUnit: WeightUnit.kilograms),
      );
    });

    testWidgets('each figure is optional; those given are kept', (
      tester,
    ) async {
      inKilograms(tester);
      await openBody(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Height'),
        '172',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Weight'),
        '63,5',
      );
      await tester.scrollUntilVisible(
        find.text('Save'),
        300,
        // The form's own list, not a text field's.
        scrollable: find
            .descendant(
              of: find.byType(ProfileForm),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Save'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('Your body'), findsOneWidget, reason: 'the sheet');
      expect(
        await tester.runAsync(profile.read),
        const ProfileContent(heightCm: 172, weightKg: 63.5),
      );
    });

    testWidgets('a figure out of range is marked, and nothing kept', (
      tester,
    ) async {
      await openBody(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Height'),
        '17',
      );
      await tester.scrollUntilVisible(
        find.text('Save'),
        300,
        // The form's own list, not a text field's.
        scrollable: find
            .descendant(
              of: find.byType(ProfileForm),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('100–250'), findsWidgets);
      expect(find.text('Check the figures marked.'), findsOneWidget);
      expect(
        await tester.runAsync(profile.read),
        const ProfileContent(),
      );
    });

    testWidgets('what was kept shows again', (tester) async {
      await tester.runAsync(
        () => profile.save(
          const ProfileContent(restingHeartRate: 52, sex: Sex.female),
        ),
      );
      await openBody(tester);

      expect(find.text('52'), findsOneWidget);
      expect(find.text('Female'), findsOneWidget);
    });

    testWidgets("Profile's card shows the figures given, opens Your body, and "
        'follows a change (D60)', (tester) async {
      inKilograms(tester);
      await tester.runAsync(
        () => profile.save(
          const ProfileContent(
            weightKg: 72.5,
            restingHeartRate: 52,
            maxHeartRate: 188,
          ),
        ),
      );
      await start(tester, usedBefore: true, profile: profile);
      await openProgress(tester);
      await tester.runAsync(pumpEventQueue);
      await tester.pump();

      final card = find.byType(BodyCard);
      expect(
        find.descendant(
          of: card,
          matching: find.text('72.5 kg · resting 52 bpm · max 188 bpm'),
        ),
        findsOneWidget,
      );

      await tester.runAsync(
        () => profile.save(const ProfileContent(restingHeartRate: 50)),
      );
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      expect(
        find.descendant(of: card, matching: find.text('resting 50 bpm')),
        findsOneWidget,
      );

      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('50'), findsOneWidget);
    });

    testWidgets('a weight entered on Progress shows on its card and in Your '
        'body, and goes again from All (D64)', (tester) async {
      inKilograms(tester);
      await start(tester, usedBefore: true, profile: profile);
      await openProgress(tester);
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      final card = find.byType(WeightCard);
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining('Add your weight'),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: card, matching: find.byTooltip('Add weight')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '1000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('A weight between 20 and 400 kg'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '71,4');
      await tester.tap(find.text('Save'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('71.4 kg')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BodyCard),
          matching: find.textContaining('71.4 kg'),
        ),
        findsOneWidget,
        reason: "the latest weight is the body's",
      );

      await tester.tap(find.descendant(of: card, matching: find.text('All')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(find.text('71.4 kg'), findsNothing);
    });

    testWidgets('a person who weighs in pounds sees and enters pounds, and '
        'kilograms are kept (D64)', (tester) async {
      await tester.runAsync(
        () => profile.save(
          const ProfileContent(weightKg: 70, weightUnit: WeightUnit.pounds),
        ),
      );
      await start(tester, usedBefore: true, profile: profile);
      await openProgress(tester);
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      final card = find.byType(WeightCard);

      await tester.tap(
        find.descendant(of: card, matching: find.byTooltip('Add weight')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '30');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('A weight between 44 and 880 lb'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '165');
      await tester.tap(find.text('Save'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('165 lb')),
        findsOneWidget,
      );
      final saved = await tester.runAsync(profile.read);
      expect(saved?.weightKg, closeTo(74.84, 0.01));
      expect(saved?.weightUnit, WeightUnit.pounds);
    });

    testWidgets("without figures, Profile's card says what they're for", (
      tester,
    ) async {
      await start(tester, usedBefore: true, profile: profile);
      await openProgress(tester);
      await tester.runAsync(pumpEventQueue);
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(BodyCard),
          matching: find.text(
            'What your band and your heart-rate zones work from',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('the Polar Loop (ADR 0030, D34, D35)', () {
    const band = FoundDevice(address: 'A1', name: 'Polar Loop A1', rssi: -50);
    final body = ProfileContent(
      sex: Sex.female,
      birthDate: DateTime.utc(1990, 11, 2),
      heightCm: 172,
      weightKg: 64.5,
      trainingBackground: TrainingBackground.frequent,
      typicalDay: TypicalDay.mostlyMoving,
      sleepGoal: const Duration(hours: 8),
    );
    late Directory folder;
    late TaygeteKeys keys;
    late ProfileRepository profile;
    late DayRepository days;
    late FakeLoopPlatform platform;
    late PolarLoop loop;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('taygete');
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      profile = ProfileRepository.sealed(
        MemoryProfileGateway(),
        keys,
        person: 'alice',
      );
      days = DayRepository.sealed(MemoryDayGateway(), keys);
      platform = FakeLoopPlatform()
        ..nearby.add(band)
        ..inReach.add('A1');
    });

    tearDown(() {
      keys.dispose();
      folder.deleteSync(recursive: true);
    });

    /// Lets the screen follow for a second: the search's bar runs on, so
    /// nothing ever settles while it shows.
    Future<void> frames(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(() async {
        await pumpEventQueue();
        await loop.idle;
        await pumpEventQueue();
      });
      await frames(tester);
    }

    /// Taygete signed in on a phone that holds a Loop, its screen open.
    Future<void> openLoop(
      WidgetTester tester, {
      FirmwareRelayGateway? relay,
    }) async {
      loop = PolarLoop(
        platform,
        LoopStore(File('${folder.path}/loop.json')),
        profile,
        days: days,
        workouts: WorkoutRepository.sealed(MemoryWorkoutGateway(), keys),
        backgroundLines: File('${folder.path}/loop_days.txt'),
        relay: relay,
      );
      await start(
        tester,
        usedBefore: true,
        profile: profile,
        days: days,
        loop: loop,
      );
      await tester.runAsync(() async => loop.start());
      await openSettings(tester);
      await tester.tap(find.text('Polar Loop'));
      await frames(tester);
    }

    Future<void> chooseBand(WidgetTester tester) async {
      await tester.tap(find.text('Set up a Loop'));
      await settle(tester);
      await tester.tap(find.text('Polar Loop A1'));
      await settle(tester);
    }

    testWidgets('a phone that holds no Loop offers none', (tester) async {
      await start(tester, usedBefore: true);
      await openSettings(tester);

      expect(find.text('Polar Loop'), findsNothing);
    });

    testWidgets('with the profile complete, the band chosen is set up at '
        'once', (tester) async {
      await tester.runAsync(() => profile.save(body));
      await openLoop(tester);

      await chooseBand(tester);

      expect(find.text('For your band'), findsNothing);
      expect(platform.setUpWith['A1'], isNotNull);
      expect(find.text('Polar Loop A1'), findsOneWidget);
      expect(find.text('Connected'), findsOneWidget);
    });

    testWidgets("the band's own detection of training is switched on and "
        'its shortest session chosen on its screen (ADR 0037, D2)', (
      tester,
    ) async {
      await tester.runAsync(() => profile.save(body));
      await openLoop(tester);
      await chooseBand(tester);

      final detect = find.widgetWithText(
        SwitchListTile,
        'Detect training by itself',
      );
      await tester.scrollUntilVisible(
        detect,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.widget<SwitchListTile>(detect).value, isFalse);
      await tester.tap(detect);
      await settle(tester);
      expect(platform.detectionSet, [(on: true, minimumSeconds: 600)]);
      expect(tester.widget<SwitchListTile>(detect).value, isTrue);

      await tester.tap(find.text('10 min'));
      await frames(tester);
      await tester.tap(find.text('20 min').last);
      await settle(tester);
      expect(platform.detectionSet.last, (on: true, minimumSeconds: 1200));
    });

    testWidgets('what the profile lacks is asked alone and needed; then '
        'kept, and the band set up', (tester) async {
      inKilograms(tester);
      await tester.runAsync(
        () => profile.save(
          ProfileContent(
            sex: body.sex,
            birthDate: body.birthDate,
            heightCm: body.heightCm,
            weightKg: body.weightKg,
            trainingBackground: body.trainingBackground,
            sleepGoal: body.sleepGoal,
          ),
        ),
      );
      await openLoop(tester);

      await chooseBand(tester);

      expect(find.text('For your band'), findsOneWidget);
      expect(find.text('Typical day'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Height'), findsNothing);

      await tester.tap(find.text('Set up the band'));
      await frames(tester);
      expect(find.text('Needed for your band'), findsOneWidget);
      expect(platform.setUpWith, isEmpty);

      await tester.tap(find.text('Typical day'));
      await frames(tester);
      await tester.tap(find.text('Mostly moving').last);
      await frames(tester);
      await tester.tap(find.text('Set up the band'));
      await settle(tester);

      expect(platform.setUpWith['A1'], loopFiguresOf(body, DateTime.now()));
      expect(
        (await tester.runAsync(profile.read))!.typicalDay,
        TypicalDay.mostlyMoving,
      );
      expect(find.text('Connected'), findsOneWidget);
    });

    testWidgets('without nearby devices, nothing is looked for', (
      tester,
    ) async {
      platform = FakeLoopPlatform(bluetooth: false)..nearby.add(band);
      await openLoop(tester);

      await tester.tap(find.text('Set up a Loop'));
      await settle(tester);

      expect(
        find.text(
          "Taygete can't look for your band without nearby devices. Allow "
          "them in Android's settings.",
        ),
        findsOneWidget,
      );
      expect(find.text('Polar Loop A1'), findsNothing);
    });

    testWidgets('a changed profile is offered to the band, and sent only '
        'when asked', (tester) async {
      await tester.runAsync(() => profile.save(body));
      await openLoop(tester);
      await chooseBand(tester);
      platform.setUpWith.clear();

      await tester.runAsync(
        () => profile.save(
          ProfileContent(
            sex: body.sex,
            birthDate: body.birthDate,
            heightCm: body.heightCm,
            weightKg: 66,
            trainingBackground: body.trainingBackground,
            typicalDay: body.typicalDay,
            sleepGoal: body.sleepGoal,
          ),
        ),
      );
      await settle(tester);

      expect(
        find.text('Your body changed since the band was set up'),
        findsOneWidget,
      );
      expect(platform.setUpWith, isEmpty);

      await tester.tap(find.text('Send to the band'));
      await settle(tester);

      expect(platform.setUpWith['A1']!.weightKg, 66);
      expect(find.text('Sent to the band.'), findsOneWidget);
      expect(
        find.text('Your body changed since the band was set up'),
        findsNothing,
      );
    });

    testWidgets('letting the band go asks first; cancelled, it stays', (
      tester,
    ) async {
      await tester.runAsync(() => profile.save(body));
      await openLoop(tester);
      await chooseBand(tester);

      await tester.tap(find.text('Let the band go'));
      await frames(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);

      expect(platform.calls, isNot(contains('reset A1')));
      expect(find.text('Polar Loop A1'), findsOneWidget);

      await tester.tap(find.text('Let the band go'));
      await frames(tester);
      await tester.tap(find.text('Reset the band'));
      await settle(tester);

      expect(platform.calls, contains('reset A1'));
      expect(find.text('Set up a Loop'), findsOneWidget);
    });

    testWidgets('a firmware update found says what Polar learns, and is '
        'made only after asking (D40)', (tester) async {
      platform.firmwareOffered = '2.1.0';
      await tester.runAsync(() => profile.save(body));
      await openLoop(tester);
      await chooseBand(tester);

      expect(find.text('Firmware 2.1.0 available'), findsOneWidget);
      expect(
        find.textContaining("Polar learns this phone's address"),
        findsWidgets,
      );
      // No relay on this instance: the direct way alone.
      expect(find.text('Firmware through your instance'), findsNothing);

      await tester.tap(find.text('Update'));
      await frames(tester);
      expect(find.text("Update the band's firmware?"), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(platform.calls, isNot(contains('updateFirmware A1')));

      platform.setUpWith.clear();
      await tester.tap(find.text('Update'));
      await frames(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Update').last);
      await frames(tester);
      await settle(tester);

      expect(platform.calls, contains('updateFirmware A1'));
      expect(platform.setUpWith['A1'], isNotNull);
      expect(
        find.text('Firmware updated; the band is set up again.'),
        findsOneWidget,
      );
      expect(find.text('Firmware 2.1.0'), findsOneWidget);
      expect(find.text('Firmware 2.1.0 available'), findsNothing);
    });

    testWidgets('an instance relaying firmware offers it; chosen, the update '
        'is asked for there (D40)', (tester) async {
      final relay = FakeFirmwareRelay()..version = '2.1.0';
      await tester.runAsync(() => profile.save(body));
      await openLoop(tester, relay: relay);
      await chooseBand(tester);

      await tester.tap(find.text('Firmware through your instance'));
      await settle(tester);
      await tester.tap(find.text('Check for a firmware update'));
      await settle(tester);

      expect(relay.checked, hasLength(1));
      expect(find.text('Firmware 2.1.0 available'), findsOneWidget);
      expect(
        find.textContaining("Polar learns the instance's address"),
        findsWidgets,
      );
    });
  });

  group('Health Connect (ADR 0030, D31)', () {
    final at = DateTime.utc(2026, 10, 28, 7, 30);
    late Directory folder;
    late FakeHealthPlatform platform;
    late WorkoutRepository workouts;
    late TaygeteKeys keys;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('taygete');
      platform = FakeHealthPlatform();
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
    });

    tearDown(() {
      keys.dispose();
      folder.deleteSync(recursive: true);
    });

    /// Taygete signed in on a phone with [platform], its screen open.
    Future<void> openHealth(WidgetTester tester) async {
      await start(
        tester,
        usedBefore: true,
        workouts: workouts,
        health: HealthConnect(
          platform,
          HealthStore(File('${folder.path}/health_connect.json')),
          workouts,
        )..start(),
      );
      await openSettings(tester);
      await tester.tap(find.text('Health Connect'));
      await tester.pumpAndSettle();
    }

    Finder writeSwitch() =>
        find.widgetWithText(SwitchListTile, 'Write my workouts');

    testWidgets('writing is off until turned on; then Health Connect asks, '
        'and every workout is written', (tester) async {
      final id = await tester.runAsync(
        () => workouts.save(
          WorkoutContent(
            activity: Activity.cycling,
            startedAt: at,
            endedAt: at.add(const Duration(hours: 1)),
            distanceMetres: 24000,
          ),
          const [],
        ),
      );
      await openHealth(tester);

      expect(tester.widget<SwitchListTile>(writeSwitch()).value, isFalse);
      expect(platform.written, isEmpty);

      await tester.tap(writeSwitch());
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(platform.asked, [
        {HealthAccess.write},
      ]);
      expect(tester.widget<SwitchListTile>(writeSwitch()).value, isTrue);
      expect(platform.written, contains(id));
    });

    testWidgets('refused, the switch stays off and says where to allow it', (
      tester,
    ) async {
      platform = FakeHealthPlatform(grants: {});
      await openHealth(tester);

      await tester.tap(writeSwitch());
      await tester.pumpAndSettle();

      expect(tester.widget<SwitchListTile>(writeSwitch()).value, isFalse);
      expect(
        find.text(
          "Health Connect didn't allow it. You can allow it in its settings.",
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Open Health Connect').last);
      expect(platform.settingsOpened, 1);
    });

    testWidgets('a phone without it says what it needs', (tester) async {
      platform = FakeHealthPlatform(available: HealthAvailability.unavailable);
      await openHealth(tester);

      expect(
        find.textContaining("Health Connect isn't on this phone"),
        findsOneWidget,
      );
      expect(writeSwitch(), findsNothing);
    });

    /// A run and a row Gadgetbridge and Christopeit Connect wrote, a day ago.
    void othersWrote() {
      final day = DateTime.now().toUtc().subtract(const Duration(days: 1));
      final from = DateTime.utc(day.year, day.month, day.day, 7);
      platform
        ..others.addAll([
          OtherSession(
            id: 'run',
            app: 'nodomain.freeyourgadget.gadgetbridge',
            appName: 'Gadgetbridge',
            start: from,
            end: from.add(const Duration(minutes: 30)),
            activity: Activity.running,
            route: RouteAvailability.asksConsent,
          ),
          OtherSession(
            id: 'row',
            app: 'com.vescape.christopeit',
            appName: 'Christopeit Connect',
            start: from.add(const Duration(hours: 5)),
            end: from.add(const Duration(hours: 5, minutes: 20)),
            activity: Activity.indoorRowing,
          ),
        ])
        ..samplesOf['run'] = OtherSamples(
          heartRates: [
            for (var m = 0; m < 30; m++)
              HeartRate(time: from.add(Duration(minutes: m)), bpm: 150),
          ],
          metres: 5000,
        )
        ..samplesOf['row'] = OtherSamples(
          power: [
            for (var s = 0; s < 1200; s += 10)
              (from.add(Duration(hours: 5, seconds: s)), 140.0),
          ],
          metres: 4000,
        )
        ..routes['run'] = [
          for (var s = 0; s <= 1800; s += 10)
            Fix(
              time: from.add(Duration(seconds: s)),
              latE7: s * 250,
              lonE7: 0,
              accuracyCm: 0,
            ),
        ];
    }

    Finder readSwitch() =>
        find.widgetWithText(SwitchListTile, 'Read from other apps');

    testWidgets('reading lists the apps that wrote workouts; one turned on '
        'brings them home, named by it', (tester) async {
      othersWrote();
      await openHealth(tester);

      await tester.tap(readSwitch());
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(platform.asked, [
        {HealthAccess.read, HealthAccess.history},
      ]);
      expect(find.text('Gadgetbridge'), findsOneWidget);
      expect(find.text('Christopeit Connect'), findsOneWidget);

      await tester.tap(find.text('Gadgetbridge'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Settings, left.
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Home, where the workouts are.
      await goTab(tester, 'Home');

      expect(find.textContaining('from Gadgetbridge'), findsOneWidget);
      expect(find.textContaining('Christopeit'), findsNothing);
    });

    testWidgets("an imported run's page says where it came from, and brings "
        'in its track when asked', (tester) async {
      othersWrote();
      await openHealth(tester);
      await tester.tap(readSwitch());
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gadgetbridge'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Home, where the workouts are.
      await goTab(tester, 'Home');

      await tester.tap(find.textContaining('from Gadgetbridge'));
      await tester.pumpAndSettle();

      expect(
        find.text('From Gadgetbridge, through Health Connect'),
        findsOneWidget,
      );
      expect(find.byType(FlutterMap), findsNothing);

      await tester.tap(find.text('Bring in the track'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('Bring in the track'), findsNothing);
    });

    testWidgets("an imported row's page shows its power, and offers no "
        'track', (tester) async {
      othersWrote();
      await openHealth(tester);
      await tester.tap(readSwitch());
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Christopeit Connect'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Home, where the workouts are.
      await goTab(tester, 'Home');

      await tester.tap(find.textContaining('from Christopeit Connect'));
      await tester.pumpAndSettle();

      expect(find.text('140 W'), findsWidgets);
      expect(find.text('Bring in the track'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('what other apps wrote is read as Taygete comes to the front', (
      tester,
    ) async {
      await openHealth(tester);
      await tester.tap(readSwitch());
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      othersWrote();

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('Gadgetbridge'), findsOneWidget);
    });

    testWidgets("Health Connect's link to Taygete's rationale opens it", (
      tester,
    ) async {
      await openHealth(tester);

      platform.askForRationale();
      await tester.pumpAndSettle();

      expect(find.text('Taygete and Health Connect'), findsOneWidget);
      expect(
        find.textContaining('Taygete writes your workouts to Health Connect'),
        findsOneWidget,
      );
    });
  });

  group('recording (ADR 0030, D21)', () {
    final at = DateTime.utc(2026, 10, 28, 7, 30);
    late Directory folder;
    late FakeRecorderPlatform platform;
    late WorkoutRepository workouts;
    late TaygeteKeys keys;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('taygete');
      platform = FakeRecorderPlatform()..now = at;
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
    });

    tearDown(() {
      keys.dispose();
      folder.deleteSync(recursive: true);
    });

    File file() => File('${folder.path}/recording.txt');

    /// Taygete on a device that records, signed in, its clock at [now]'s, on
    /// the Record tab unless a recording cut off is offered first.
    Future<void> startRecording(
      WidgetTester tester, {
      PolarLoop? loop,
      PlanRepository? plans,
      RouteRepository? routes,
    }) async {
      await start(
        tester,
        usedBefore: true,
        recording: (
          platform: platform,
          file: file(),
          devices: {
            for (final kind in DeviceKind.values)
              kind: DeviceStore(File('${folder.path}/${kind.name}.json')),
          },
          announces: AnnounceStore(File('${folder.path}/announce.json')),
        ),
        workouts: workouts,
        loop: loop,
        plans: plans,
        routes: routes,
      );
      if (find.byType(AlertDialog).evaluate().isEmpty) {
        await goTab(tester, 'Record');
      }
    }

    /// Leaves the Record sheet without starting.
    Future<void> closeSheet(WidgetTester tester) async {
      Navigator.of(tester.element(find.byType(SheetScaffold).last)).pop();
      await tester.pumpAndSettle();
    }

    /// Lets [seconds] pass, the screen following.
    Future<void> pass(WidgetTester tester, [int seconds = 1]) async {
      for (var i = 0; i < seconds; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    testWidgets('the Record tab has a card for each activity, its Start '
        "opening the sheet for it, the plans below; while a recording's under "
        'way, they wait (D60)', (tester) async {
      await withClock(Clock(() => at), () async {
        await startRecording(tester);

        final cards = find.byType(ActivityCard);
        expect(
          [
            for (final card in tester.widgetList<ActivityCard>(cards))
              card.activity,
          ],
          recordedActivities,
        );
        expect(
          tester.getTopLeft(find.text('Interval plans')).dy,
          greaterThan(tester.getBottomLeft(cards.last).dy),
        );

        await tester.tap(startFor('Walking'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(SheetScaffold),
            matching: find.text('Walking'),
          ),
          findsOneWidget,
        );
        await tester.tap(sheetStart);
        await pass(tester, 2);
        expect(platform.started.single.activity, Activity.walking);

        await tester.pageBack();
        await tester.pumpAndSettle();
        for (final card in tester.widgetList<ActivityCard>(cards)) {
          expect(card.startable, isFalse, reason: '${card.activity}');
        }
        expect(find.byType(RecordingBar), findsOneWidget);
      });
    });

    testWidgets('a ride indoors offers the sensors and the strap, but neither '
        'auto-pause nor a route, and starts without GPS (D66)', (tester) async {
      await withClock(Clock(() => at), () async {
        await startRecording(tester);
        await tester.scrollUntilVisible(startFor('Cycling indoors'), 100);
        await tester.tap(startFor('Cycling indoors'));
        await tester.pumpAndSettle();

        expect(find.text('Speed and cadence sensor'), findsOneWidget);
        expect(find.text('Heart rate'), findsOneWidget);
        expect(find.text('Pause by itself'), findsNothing);
        expect(find.text('Route'), findsNothing);

        await tester.tap(sheetStart);
        await pass(tester, 2);
        expect(platform.started.single.activity, Activity.indoorCycling);
        expect(find.text('Waiting for GPS'), findsNothing);
      });
    });

    testWidgets('a recording started opens its screen once; its '
        'notification tapped opens it again from any tab', (tester) async {
      await withClock(Clock(() => at), () async {
        await startRecording(tester);
        await tester.tap(startFor('Walking'));
        await tester.pumpAndSettle();
        await tester.tap(sheetStart);
        await pass(tester, 2);
        expect(find.byType(RecordingScreen), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await goTab(tester, 'Home');
        expect(find.byType(RecordingScreen), findsNothing);

        platform.openNotification();
        await pass(tester);
        await tester.pumpAndSettle();
        expect(find.byType(RecordingScreen), findsOneWidget);

        platform.openNotification();
        await pass(tester);
        await tester.pumpAndSettle();
        expect(
          find.byType(RecordingScreen),
          findsOneWidget,
          reason: 'not a second one over the first',
        );
      });
    });

    testWidgets('a run plays the metronome chosen, Music not offered '
        'without kept tracks, a ride neither (D48)', (tester) async {
      await withClock(Clock(() => at), () async {
        await startRecording(tester);
        await tester.tap(startFor('Cycling'));
        await tester.pumpAndSettle();
        expect(find.text('Metronome'), findsNothing);

        await closeSheet(tester);
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        final music = find.widgetWithText(
          SegmentedButton<MusicChoice>,
          'Music',
        );
        await tester.ensureVisible(music);
        await tester.pump();
        final segments = tester.widget<SegmentedButton<MusicChoice>>(music);
        expect(segments.selected, {MusicChoice.off});
        expect(
          segments.segments
              .where((segment) => segment.enabled)
              .map(
                (segment) => segment.value,
              ),
          [MusicChoice.metronome, MusicChoice.off],
        );
        await tester.tap(find.text('Metronome'));
        await tester.pump();
        await tester.tap(sheetStart);
        await tester.runAsync(pumpEventQueue);
        await pass(tester, 2);

        expect(platform.started.single.music, {
          'tracks': <Object?>[],
          'cadence': 165,
        });
      });
    });

    testWidgets("the music's choice keeps each label on one line on a phone, "
        'its text larger (D65)', (tester) async {
      await withClock(Clock(() => at), () async {
        await startRecording(tester);
        tester.view.physicalSize = const Size(360, 800);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Metronome'));
        await tester.pumpAndSettle();

        for (final label in ['Music', 'Metronome', 'Off']) {
          final text = find.descendant(
            of: find.byType(SegmentedButton<MusicChoice>),
            matching: find.text(label),
          );
          final paragraph = tester.renderObject<RenderParagraph>(text);
          final tops = paragraph
              .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: label.length),
              )
              .map((box) => box.top)
              .toSet();
          expect(tops, hasLength(1), reason: '$label on one line');
        }
        // On a row of its own, as wide as the sheet's list less its margins.
        final segments = tester.getRect(
          find.byType(SegmentedButton<MusicChoice>),
        );
        final icon = tester.getRect(find.byIcon(LucideIcons.music));
        expect(segments.left, lessThanOrEqualTo(icon.left));
        expect(segments.top, greaterThan(icon.bottom));
      });
    });

    testWidgets("a ride offers the bike's sensors, found nearby and chosen; "
        "a run doesn't (D49)", (tester) async {
      platform.nearbyBike = [
        const FoundDevice(address: 'AA:02', name: 'Assioma', rssi: -50),
      ];
      await withClock(Clock(() => at), () async {
        await startRecording(tester);
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        expect(find.text('Power meter'), findsNothing);
        await closeSheet(tester);

        await tester.tap(startFor('Cycling'));
        await tester.pumpAndSettle();
        expect(find.text('Speed and cadence sensor'), findsOneWidget);
        await tester.ensureVisible(find.text('Power meter'));
        await tester.pump();
        await tester.tap(find.text('Power meter'));
        await pass(tester, 2);
        await tester.tap(find.text('Assioma'));
        await pass(tester, 2);
        expect(find.text('Assioma'), findsOneWidget);
        await tester.tap(sheetStart);
        await tester.runAsync(pumpEventQueue);
        await pass(tester, 2);

        expect(platform.started.single.powerMeter, 'AA:02');
        expect(platform.started.single.speedSensor, isNull);
        expect(platform.scanned, [DeviceKind.powerMeter]);
      });
    });

    testWidgets('announcements are switched for each activity and '
        'remembered, a row offered none (D49)', (tester) async {
      await withClock(Clock(() => at), () async {
        await startRecording(tester);
        await tester.tap(startFor('Cycling'));
        await tester.pumpAndSettle();
        expect(
          find.text('Every 5 km: time, speed and heart rate'),
          findsOneWidget,
        );
        await tester.tap(find.text('Announcements'));
        await tester.pump();
        await closeSheet(tester);
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        expect(
          find.text('Every kilometre: time, pace and heart rate'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<SwitchListTile>(
                find.widgetWithText(SwitchListTile, 'Announcements'),
              )
              .value,
          isFalse,
        );
        await closeSheet(tester);
        await tester.ensureVisible(startFor('Rowing indoors'));
        await tester.tap(startFor('Rowing indoors'));
        await tester.pumpAndSettle();
        expect(find.text('Announcements'), findsNothing);

        // Back on the ride's sheet, its switch as it was left.
        await closeSheet(tester);
        await Scrollable.ensureVisible(
          tester.element(startFor('Cycling')),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(startFor('Cycling'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<SwitchListTile>(
                find.widgetWithText(SwitchListTile, 'Announcements'),
              )
              .value,
          isTrue,
        );
        await tester.tap(sheetStart);
        await tester.runAsync(pumpEventQueue);
        await pass(tester, 2);

        expect(platform.started.single.announce?['every'], 5000);
        expect(
          AnnounceStore(File('${folder.path}/announce.json')).read(),
          {Activity.cycling},
        );
      });
    });

    testWidgets('a ride is chosen, waits for GPS, shows its distance, stops '
        'only held down and is saved', (tester) async {
      var now = at;
      await withClock(Clock(() => now), () async {
        await startRecording(tester);

        await tester.tap(startFor('Cycling'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(SheetScaffold),
            matching: find.text('Cycling'),
          ),
          findsOneWidget,
        );
        await tester.tap(sheetStart);
        await pass(tester, 2);

        expect(platform.started.single.activity, Activity.cycling);
        expect(find.text('Waiting for GPS'), findsOneWidget);
        expect(find.text('speed'), findsOneWidget);

        platform
          ..write('p @ 0 0 500 -')
          ..now = at.add(const Duration(seconds: 30))
          ..write('p @ ${(100 * 89.932).round()} 0 500 -');
        now = at.add(const Duration(seconds: 30));
        await pass(tester);
        expect(find.text('GPS ±5 m'), findsOneWidget);
        expect(find.text('0.10'), findsOneWidget);
        expect(find.text('0:30'), findsOneWidget);
        expect(find.text('12.0 km/h'), findsOneWidget);

        await tester.tap(find.text('Stop'));
        await pass(tester);
        expect(find.text('Hold Stop to end the workout'), findsOneWidget);
        expect(platform.started, hasLength(1));
        expect(await platform.isRecording(), isTrue);

        await tester.longPress(find.text('Stop'));
        await pass(tester);
        expect(find.text('Save this workout?'), findsOneWidget);

        // Saved, its page opens, over the tabs (D63).
        await tester.tap(find.text('Save'));
        await pass(tester, 2);
        final ride = find.textContaining(RegExp('ride', caseSensitive: false));
        final page = find.byType(WorkoutScreen);
        expect(find.descendant(of: page, matching: ride), findsWidgets);
        expect(find.byType(FlushNavigationBar), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(page, findsNothing);
        expect(ride, findsWidgets);
        expect(startFor(), findsNothing);
        final saved = (await workouts.all()).single.content!;
        expect(saved.activity, Activity.cycling);
        expect(saved.distanceMetres, 100);
        expect(file().existsSync(), isFalse);
      });
    });

    testWidgets('pausing by hand shows paused, and Resume goes on', (
      tester,
    ) async {
      await withClock(Clock.fixed(at), () async {
        await startRecording(tester);
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        await tester.tap(sheetStart);
        await pass(tester, 2);

        await tester.tap(find.text('Pause'));
        await pass(tester);
        expect(find.text('Paused'), findsOneWidget);
        await tester.tap(find.text('Resume'));
        await pass(tester);

        expect(platform.byHand, [true, false]);
        expect(find.text('Paused'), findsNothing);
        expect(find.text('Pause'), findsOneWidget);
      });
    });

    testWidgets('left, the recording stands above the bar on every tab, and '
        'leads back to it (D60)', (tester) async {
      var now = at;
      await withClock(Clock(() => now), () async {
        await startRecording(tester);
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        await tester.tap(sheetStart);
        await pass(tester, 2);
        platform
          ..write('p @ 0 0 500 -')
          ..now = at.add(const Duration(seconds: 30))
          ..write('p @ ${(100 * 89.932).round()} 0 500 -');
        now = at.add(const Duration(seconds: 30));
        await pass(tester);

        await tester.pageBack();
        await tester.pumpAndSettle();
        final bar = find.byType(RecordingBar);
        expect(bar, findsOneWidget);
        expect(
          find.descendant(of: bar, matching: find.text('0:30 · 0.10 km')),
          findsOneWidget,
        );
        for (final tab in ['Home', 'Maps', 'Groups', 'Profile']) {
          await goTab(tester, tab);
          expect(bar, findsOneWidget, reason: tab);
        }

        await tester.tap(bar);
        await pass(tester, 2);
        expect(find.text('Stop'), findsOneWidget);
        expect(platform.started, hasLength(1));

        // Paused, it says so.
        await tester.tap(find.text('Pause'));
        await pass(tester);
        await tester.pageBack();
        await pass(tester);
        expect(
          find.descendant(of: bar, matching: find.text('Paused')),
          findsOneWidget,
        );
      });
    });

    testWidgets('without location it records nothing, and says why', (
      tester,
    ) async {
      platform.allows = {RecorderPermission.notifications};
      await startRecording(tester);

      await tester.tap(startFor());
      await tester.pumpAndSettle();
      await tester.tap(sheetStart);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Taygete needs your location to record this. You can allow it in '
          "the system's settings.",
        ),
        findsOneWidget,
      );
      expect(platform.started, isEmpty);
      expect(find.text('Waiting for GPS'), findsNothing);
    });

    testWidgets('a recording cut off is offered as Taygete opens; discarding '
        'it asks first', (tester) async {
      file().writeAsStringSync(
        'taygete-recording 1 running ${at.millisecondsSinceEpoch}\n'
        'h ${at.add(const Duration(minutes: 32)).millisecondsSinceEpoch} 120\n'
        'p 17',
      );
      await startRecording(tester);

      expect(find.text('A recording was cut off'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this workout?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      // Kept: offered again.
      expect(find.text('A recording was cut off'), findsOneWidget);
      expect(file().existsSync(), isTrue);

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard').last);
      await tester.pumpAndSettle();

      expect(file().existsSync(), isFalse);
      expect(await workouts.all(), isEmpty);
    });

    testWidgets('a recording cut off is saved up to its last sample', (
      tester,
    ) async {
      file().writeAsStringSync(
        'taygete-recording 1 running ${at.millisecondsSinceEpoch}\n'
        'h ${at.add(const Duration(minutes: 32)).millisecondsSinceEpoch} 120\n',
      );
      await startRecording(tester);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved = (await workouts.all()).single.content!;
      expect(saved.endedAt, at.add(const Duration(minutes: 32)));
      expect(file().existsSync(), isFalse);
    });

    testWidgets('a recording still running as Taygete opens is gone back to '
        'from home', (tester) async {
      await withClock(Clock.fixed(at), () async {
        file().writeAsStringSync(
          'taygete-recording 1 walking ${at.millisecondsSinceEpoch}\n',
        );
        platform.runOn(file().path);
        await startRecording(tester);

        await tester.tap(find.byType(RecordingBar));
        await pass(tester, 2);

        expect(find.text('Walking'), findsOneWidget);
        expect(find.text('Waiting for GPS'), findsOneWidget);
        expect(platform.started, isEmpty);
      });
    });

    testWidgets("a plan offered on its activity's Record sheet alone (D60), "
        'chosen there, goes to the recorder spoken, its step shows with Lap (D42), and the '
        'workout keeps its steps (D43)', (
      tester,
    ) async {
      final plans = PlanRepository.sealed(MemorySealedRows(), keys);
      addTearDown(plans.dispose);
      await tester.runAsync(
        () => plans.save(
          const PlanContent(
            name: 'Sprints',
            activity: Activity.cycling,
            blocks: [
              PlanBlock(
                repeat: 2,
                steps: [
                  PlanStep(
                    kind: StepKind.work,
                    end: EndAfterTime(Duration(seconds: 30)),
                    target: Target(TargetKind.speed, 30, 35),
                  ),
                  PlanStep(kind: StepKind.recovery, end: EndWithLap()),
                ],
              ),
            ],
          ),
        ),
      );
      await withClock(Clock(() => at), () async {
        await startRecording(tester, plans: plans);
        await tester.runAsync(pumpEventQueue);

        // A ride's plan isn't offered for a run.
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Plan'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(RadioListTile<PlanContent?>, 'Sprints'),
          findsNothing,
        );
        await closeSheet(tester);
        await closeSheet(tester);

        await tester.tap(startFor('Cycling'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Plan'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        // The picker's, over the Record tab's list of plans.
        await tester.tap(find.text('Sprints').last);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(SheetScaffold),
            matching: find.text('Sprints'),
          ),
          findsOneWidget,
        );
        await tester.tap(sheetStart);
        await tester.runAsync(pumpEventQueue);
        await pass(tester, 2);

        final started = platform.started.single;
        expect(started.activity, Activity.cycling);
        final steps = started.plan!['steps']! as List<Object?>;
        expect(steps, hasLength(4));
        expect(
          (steps.first! as Map<String, Object?>)['say'],
          'Work, 1 of 2, 30 seconds, 30 to 35 kilometres an hour',
        );

        platform
          ..write('plan @ ${jsonEncode(started.plan!['plan'])}')
          ..write('step @ 0');
        await pass(tester);
        expect(find.text('Sprints · Step 1 of 4'), findsOneWidget);
        expect(find.text('Work · 1 of 2'), findsOneWidget);
        expect(find.text('30–35 km/h'), findsOneWidget);
        expect(
          find.text('Next: Recovery · 1 of 2, until a lap tap'),
          findsOneWidget,
        );

        await tester.tap(find.text('Lap'));
        await pass(tester);
        expect(platform.laps, 1);

        // The service ends the step; saved, the workout keeps it (D43).
        platform
          ..now = at.add(const Duration(seconds: 30))
          ..write('step @ 1')
          ..now = at.add(const Duration(seconds: 50));
        await tester.longPress(find.text('Stop'));
        await pass(tester);
        await tester.tap(find.text('Save'));
        await tester.runAsync(pumpEventQueue);
        await pass(tester, 2);
        final saved = (await tester.runAsync(workouts.all))!.single.content!;
        expect(saved.plan?.name, 'Sprints');
        expect(saved.plan?.laps.map((l) => l.step.kind), [
          StepKind.work,
          StepKind.recovery,
        ]);

        // The workout, over the tabs (D63), and again from Home.
        await tester.pageBack();
        await tester.pumpAndSettle();
        await goTab(tester, 'Home');
        await tester.tap(find.text('0:50'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        expect(find.text('Steps of Sprints'), findsOneWidget);
        expect(find.text('Work · 1 of 2'), findsOneWidget);
        expect(find.text('30–35 km/h'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets("a route offered on its activity's Record sheet alone (D60) "
        'goes to the recorder with its turns spoken; the next turn shows, '
        'then the way back off it, and the map is swiped to (D45)', (
      tester,
    ) async {
      final routes = RouteRepository.sealed(MemorySealedRows(), keys);
      addTearDown(routes.dispose);
      await tester.runAsync(
        () => routes.save(
          const RouteContent(
            name: 'River',
            activity: Activity.cycling,
            profile: RouteProfile.trekkingBike,
            waypoints: [LatLng(50, 10), LatLng(50.005, 10.01)],
            planned: RouteGeometry(
              points: [
                LatLng(50, 10),
                LatLng(50.005, 10),
                LatLng(50.005, 10.01),
              ],
              distanceMetres: 1271,
              hints: [TurnHint(index: 1, kind: TurnKind.right, metres: 715)],
            ),
          ),
        ),
      );
      await withClock(Clock(() => at), () async {
        await startRecording(tester, routes: routes);
        await tester.runAsync(pumpEventQueue);

        // A ride's route isn't offered for a run.
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Route'));
        await tester.pump();
        await tester.tap(find.text('Route'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        expect(find.text('River'), findsNothing);
        await closeSheet(tester);
        await closeSheet(tester);

        await tester.tap(startFor('Cycling'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Route'));
        await tester.pump();
        await tester.tap(find.text('Route'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        await tester.tap(find.text('River'));
        await tester.pumpAndSettle();
        expect(find.text('River'), findsOneWidget);
        await tester.tap(sheetStart);
        await tester.runAsync(pumpEventQueue);
        await pass(tester, 2);

        final started = platform.started.single;
        expect(started.activity, Activity.cycling);
        expect(started.route!['lead'], 100);
        expect(started.route!['turns'], [
          {'index': 1, 'say': 'In 100 metres: Turn right'},
        ]);

        platform
          ..write('route @ ${started.route!['route']}')
          ..write('p @ 500000000 100000000 500 -');
        await pass(tester);
        expect(find.text('Following River'), findsOneWidget);
        platform.write('guide @ next 0');
        await pass(tester);
        expect(find.text('Turn right'), findsOneWidget);
        expect(find.text('In 560 m'), findsOneWidget);
        platform.write('guide @ off 80 45');
        await pass(tester);
        expect(
          find.text('Off the route: 80 m to the north-east'),
          findsOneWidget,
        );

        await tester.drag(find.byType(PageView), const Offset(-500, 0));
        await tester.pumpAndSettle();
        expect(find.byType(FlutterMap), findsOneWidget);
        expect(
          find.text('Off the route: 80 m to the north-east'),
          findsWidgets,
        );
        await tester.tap(find.text('North up'));
        await tester.pump();
        expect(find.text('Heading up'), findsOneWidget);
        platform.write('guide @ on');
        await pass(tester);
        expect(find.text('Turn right'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    });

    group('with a strap (D27)', () {
      const polar = FoundDevice(
        address: 'A0:9E:1A:00:00:01',
        name: 'Polar H10 1234',
        rssi: -50,
      );

      DeviceStore straps() => DeviceStore(File('${folder.path}/strap.json'));

      testWidgets('one is chosen from the Record sheet, nearby devices asked '
          'first, and used from then on', (tester) async {
        platform.nearby = [
          const FoundDevice(address: 'B', name: 'HRM-Dual', rssi: -80),
          polar,
        ];
        await withClock(Clock.fixed(at), () async {
          await startRecording(tester);
          await tester.tap(startFor());
          await tester.pumpAndSettle();
          expect(find.text('No strap'), findsOneWidget);

          await tester.tap(find.text('Heart rate'));
          await pass(tester, 2);
          expect(platform.asked.last, {RecorderPermission.bluetooth});
          expect(find.text('Heart-rate strap'), findsOneWidget);
          expect(
            tester.getTopLeft(find.text('Polar H10 1234')).dy,
            lessThan(tester.getTopLeft(find.text('HRM-Dual')).dy),
          );
          await tester.tap(find.text('Polar H10 1234'));
          await pass(tester, 2);

          expect(find.text('Heart-rate strap'), findsNothing);
          expect(find.text('Polar H10 1234'), findsOneWidget);
          expect(straps().read()?.address, polar.address);
          await tester.tap(sheetStart);
          await pass(tester, 2);
          expect(platform.started.single.strap, polar.address);
        });
      });

      testWidgets('switched off on the sheet, a workout records without it', (
        tester,
      ) async {
        straps().save(KnownDevice(address: polar.address, name: polar.name));
        await withClock(Clock.fixed(at), () async {
          await startRecording(tester);
          await tester.tap(startFor());
          await tester.pumpAndSettle();

          await tester.tap(
            find.descendant(
              of: find.widgetWithText(ListTile, 'Heart rate'),
              matching: find.byType(Switch),
            ),
          );
          await tester.pump();
          await tester.tap(sheetStart);
          await pass(tester, 2);

          expect(platform.started.single.strap, isNull);
          expect(find.text('heart rate'), findsNothing);
        });
      });

      testWidgets('forgotten on its sheet, none is used', (tester) async {
        straps().save(KnownDevice(address: polar.address, name: polar.name));
        await withClock(Clock.fixed(at), () async {
          await startRecording(tester);
          await tester.tap(startFor());
          await tester.pumpAndSettle();
          await tester.tap(find.text('Heart rate'));
          await pass(tester, 2);
          await tester.tap(find.text('Forget strap'));
          await pass(tester, 2);

          expect(find.text('No strap'), findsOneWidget);
          expect(straps().read(), isNull);
        });
      });

      testWidgets('refused nearby devices, the sheet says why', (tester) async {
        platform.allows = {RecorderPermission.location};
        await startRecording(tester);
        await tester.tap(startFor());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Heart rate'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Taygete needs nearby devices to find your strap. You can allow it '
            "in the system's settings.",
          ),
          findsOneWidget,
        );
      });

      testWidgets('the recording shows the heart rate, and says when the '
          'strap is lost', (tester) async {
        straps().save(KnownDevice(address: polar.address, name: polar.name));
        var now = at;
        await withClock(Clock(() => now), () async {
          await startRecording(tester);
          await tester.tap(startFor());
          await tester.pumpAndSettle();
          await tester.tap(sheetStart);
          await pass(tester, 2);

          platform.write('strap @ connecting');
          await pass(tester);
          expect(find.text('heart rate'), findsOneWidget);

          platform
            ..now = at.add(const Duration(seconds: 3))
            ..write('strap @ connected')
            ..write('h @ 142');
          now = at.add(const Duration(seconds: 3));
          await pass(tester);
          expect(find.text('142'), findsOneWidget);

          platform
            ..now = at.add(const Duration(seconds: 4))
            ..write('strap @ lost');
          now = at.add(const Duration(seconds: 4));
          await pass(tester);
          expect(find.text('142'), findsNothing);
          expect(find.text('Strap lost'), findsOneWidget);
        });
      });

      testWidgets("with a Loop and no strap, the Loop's heart rate is "
          'recorded and shown (D41)', (tester) async {
        // A band set up before, not started: nothing is asked of it here.
        LoopStore(
          File('${folder.path}/loop.json'),
        ).save(const KnownLoop(id: 'A1', name: 'Polar Loop A1'));
        final loop = PolarLoop(
          FakeLoopPlatform(),
          LoopStore(File('${folder.path}/loop.json')),
          ProfileRepository.sealed(
            MemoryProfileGateway(),
            keys,
            person: 'alice',
          ),
          days: DayRepository.sealed(MemoryDayGateway(), keys),
          workouts: workouts,
          backgroundLines: File('${folder.path}/loop_days.txt'),
        );
        await withClock(Clock.fixed(at), () async {
          await startRecording(tester, loop: loop);
          await tester.tap(startFor());
          await tester.pumpAndSettle();
          expect(find.text('From the Polar Loop'), findsOneWidget);

          await tester.tap(sheetStart);
          await pass(tester, 2);
          expect(platform.started.single.loop, 'A1');
          expect(platform.started.single.strap, isNull);

          platform
            ..write('loop @ connected')
            ..write('h @ 118');
          await pass(tester);
          expect(find.text('118'), findsOneWidget);
        });
      });
    });
    group('on the rower (D28)', () {
      const rower = FoundDevice(
        address: 'C4:00:00:00:00:01',
        name: 'MRK-950R-8021',
        rssi: -60,
      );

      testWidgets('a row needs its rower, chosen on the Record sheet, and '
          'records with it, pausing by its strokes', (tester) async {
        platform.nearbyRowers = [rower];
        await withClock(Clock.fixed(at), () async {
          await startRecording(tester);
          await tester.ensureVisible(startFor('Rowing indoors'));
          await tester.tap(startFor('Rowing indoors'));
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Rowing machine'));
          await tester.pump();
          expect(find.text('Choose your rowing machine'), findsOneWidget);
          expect(
            tester
                .widget<FilledButton>(
                  find.ancestor(
                    of: sheetStart,
                    matching: find.byType(FilledButton),
                  ),
                )
                .onPressed,
            isNull,
          );
          await tester.tap(find.text('Rowing machine'));
          await pass(tester, 2);
          await tester.tap(find.text('MRK-950R-8021'));
          await pass(tester, 2);
          expect(find.text('MRK-950R-8021'), findsOneWidget);

          await tester.tap(sheetStart);
          await pass(tester, 2);
          expect(platform.started.single.rower, rower.address);
          expect(platform.started.single.autoPause, AutoPauseBy.strokes);
          expect(platform.scanned, [DeviceKind.rower]);
          expect(
            find.byType(RecordingScreen),
            findsOneWidget,
            reason: 'the recording on screen, not in the notification alone',
          );
        });
      });

      testWidgets('the recording shows the metres, the split, the stroke rate '
          'and the watts', (tester) async {
        DeviceStore(
          File('${folder.path}/rower.json'),
        ).save(KnownDevice(address: rower.address, name: rower.name));
        var now = at;
        await withClock(Clock(() => now), () async {
          await startRecording(tester);
          await tester.ensureVisible(startFor('Rowing indoors'));
          await tester.tap(startFor('Rowing indoors'));
          await tester.pumpAndSettle();
          await tester.tap(sheetStart);
          await pass(tester, 2);

          platform.write('rower @ connecting');
          await pass(tester);
          expect(find.text('Looking for the rowing machine'), findsOneWidget);

          platform
            ..write('rower @ connected')
            ..write('r @ 24.0 0 0 0')
            ..now = at.add(const Duration(seconds: 24))
            ..write('r @ 25.5 10 100 182');
          now = at.add(const Duration(seconds: 24));
          await pass(tester);

          expect(find.text('Looking for the rowing machine'), findsNothing);
          expect(find.text('100'), findsOneWidget);
          expect(find.text('2:00'), findsOneWidget);
          expect(find.text('25.5'), findsOneWidget);
          expect(find.text('182'), findsOneWidget);
        });
      });
    });
  });

  group('days (ADR 0030, D37)', () {
    late TaygeteKeys keys;
    late DayRepository days;

    setUp(() {
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      days = DayRepository.sealed(MemoryDayGateway(), keys);
    });

    tearDown(() => keys.dispose());

    Future<void> keepTuesday(WidgetTester tester) => tester.runAsync(
      () => days.take(
        LoopLines()
          ..add({
            'kind': 'summary',
            'date': '2026-10-27',
            'steps': 9876,
            'times': {'light': 5400, 'continuousModerate': 1200},
          })
          ..add({
            'kind': 'heart',
            'date': '2026-10-27',
            'runs': [
              {
                'at': 600,
                'trigger': 'timed',
                'bpm': [58, 60],
              },
              {
                'at': 40000,
                'trigger': 'timed',
                'bpm': [92],
              },
            ],
          })
          ..add({
            'kind': 'sleep',
            'date': '2026-10-27',
            'start': '2026-10-26T22:00:00Z',
            'end': '2026-10-27T06:00:00Z',
            'phases': [
              [0, 'wake'],
              [600, 'nonrem12'],
              [7200, 'nonrem3'],
              [10800, 'rem'],
            ],
            'rating': 'well',
          })
          ..add({
            'kind': 'recharge',
            'date': '2026-10-27',
            'recovery': 4,
            'rmssd': 48,
            'baselineRmssd': 45,
            // Polar's mark for a status it has none of.
            'ansStatus': -100.0,
          }),
      ),
    );

    /// Profile's Days tab.
    Future<void> openDays(WidgetTester tester) async {
      await goTab(tester, 'Profile');
      await tester.tap(find.widgetWithText(Tab, 'Days'));
      await tester.pumpAndSettle();
    }

    testWidgets('without a band, the days tab says where days come from', (
      tester,
    ) async {
      await start(tester, usedBefore: true, days: days);

      await openDays(tester);

      expect(find.text('No days yet'), findsOneWidget);
    });

    testWidgets('a day kept lists its figures and opens its page: heart '
        'rate, the night and its Nightly Recharge', (tester) async {
      await keepTuesday(tester);
      await start(tester, usedBefore: true, days: days);

      await openDays(tester);

      expect(find.text('Tuesday, October 27'), findsOneWidget);
      expect(find.text('9876 steps'), findsOneWidget);
      expect(find.text('1 h 50 min active'), findsOneWidget);
      expect(find.text('7 h 50 min asleep'), findsOneWidget);
      expect(find.text('Recharge 4 of 6'), findsOneWidget);

      await tester.tap(find.text('Tuesday, October 27'));
      await tester.pumpAndSettle();

      // A screen of its own over the tabs, the way back at its top left
      // (the developer's review of 3 Nov 2026).
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.text('Heart rate'), findsOneWidget);
      expect(find.text('The night'), findsOneWidget);
      expect(find.text('You slept well'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Nightly Recharge'), 200);
      // The person's figures in rows, each with their usual; Polar's mark
      // for no value shown nowhere, the explanation behind the question
      // mark.
      expect(find.text('Recovery'), findsOneWidget);
      expect(find.text('4 of 6'), findsOneWidget);
      expect(find.text('Heart rate variability'), findsOneWidget);
      expect(find.text('48 ms'), findsOneWidget);
      expect(find.text('usually 45 ms'), findsOneWidget);
      expect(find.textContaining('100'), findsNothing);
      expect(find.text('Autonomic nervous system'), findsNothing);
      expect(find.textContaining('from −10 to +10'), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Nightly Recharge'),
            matching: find.byType(Row),
          ),
          matching: find.byType(HelpButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('from −10 to +10'), findsOneWidget);
    });

    testWidgets("Home shows today's figures from the band, even before a "
        "workout, opening the day's page (D60)", (tester) async {
      await keepTuesday(tester);
      await withClock(Clock.fixed(DateTime(2026, 10, 27, 18)), () async {
        await start(tester, usedBefore: true, days: days);

        final today = find.byType(TodayCard);
        Finder inToday(String text) =>
            find.descendant(of: today, matching: find.text(text));
        expect(inToday('Today'), findsOneWidget);
        expect(inToday('9876 steps'), findsOneWidget);
        expect(inToday('1 h 50 min active'), findsOneWidget);
        expect(inToday('7 h 50 min asleep'), findsOneWidget);
        expect(inToday('Recharge 4 of 6'), findsOneWidget);
        expect(find.text('No workouts yet'), findsOneWidget);
        expect(
          tester.getBottomLeft(today).dy,
          lessThanOrEqualTo(tester.getTopLeft(find.text('No workouts yet')).dy),
        );

        await tester.tap(today);
        await tester.pumpAndSettle();
        expect(find.text('Heart rate'), findsOneWidget);
      });
    });

    testWidgets('a day without figures for today shows no Today on Home', (
      tester,
    ) async {
      await keepTuesday(tester);
      await withClock(Clock.fixed(DateTime(2026, 10, 28, 9)), () async {
        await start(tester, usedBefore: true, days: days);

        expect(find.text('Today'), findsNothing);
      });
    });
  });

  group('plans (ADR 0030, D42)', () {
    late TaygeteKeys keys;
    late PlanRepository plans;

    setUp(() {
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      plans = PlanRepository.sealed(MemorySealedRows(), keys);
    });

    tearDown(() async {
      await plans.dispose();
      keys.dispose();
    });

    Future<void> openPlans(WidgetTester tester) async {
      await start(tester, usedBefore: true, plans: plans);
      // Without a Record tab, the plans are beside the days in Profile.
      await goTab(tester, 'Profile');
      final tab = find.widgetWithText(Tab, 'Plans');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
    }

    testWidgets('a plan made from a template is saved and listed with its '
        'steps and time', (tester) async {
      await openPlans(tester);
      expect(find.text('No plans yet'), findsOneWidget);

      await tester.tap(find.text('New plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4×4 minutes'));
      await tester.pumpAndSettle();

      expect(find.text('4×'), findsOneWidget);
      expect(find.text('4 min · Zone 4'), findsNWidgets(1));
      await tester.tap(find.text('Save'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('4×4 minutes'), findsOneWidget);
      expect(find.text('10 steps · 43 min'), findsOneWidget);
      final [plan] = await tester.runAsync(plans.all) ?? const <StoredPlan>[];
      expect(plan.content?.blocks, hasLength(3));
    });

    testWidgets('a plan from nothing saves only with a name and a step; a '
        'step is changed on its sheet', (tester) async {
      await openPlans(tester);
      await tester.tap(find.text('New plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('From nothing'));
      await tester.pumpAndSettle();

      final save = find.widgetWithText(TextButton, 'Save');
      expect(tester.widget<TextButton>(save).onPressed, isNull);
      await tester.enterText(find.byType(TextFormField), 'Hills');
      await tester.tap(find.text('Add a step'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(save).onPressed, isNotNull);

      await tester.tap(find.text('1 min'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, '1:00'), '0:45');
      await tester.tap(find.text('None'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Heart-rate zone').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('45 s · Zone 3'), findsOneWidget);

      await tester.tap(save);
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('Hills'), findsOneWidget);
      expect(find.text('1 step · 45 s'), findsOneWidget);
    });

    testWidgets('deleting a plan asks first, and can be undone', (
      tester,
    ) async {
      await tester.runAsync(
        () => plans.save(
          const PlanContent(
            name: 'Strides',
            blocks: [
              PlanBlock(
                repeat: 6,
                steps: [
                  PlanStep(kind: StepKind.work, end: EndAfterDistance(100)),
                ],
              ),
            ],
          ),
        ),
      );
      await openPlans(tester);
      expect(find.text('6 steps · 600 m'), findsOneWidget);

      await tester.tap(find.text('Strides'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Strides'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Strides'), findsOneWidget);
    });
  });

  group('routes (ADR 0030, D44)', () {
    late TaygeteKeys keys;
    late RouteRepository routes;
    late FakeRoutingGateway routing;
    late Directory folder;

    setUp(() {
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      routes = RouteRepository.sealed(MemorySealedRows(), keys);
      routing = FakeRoutingGateway();
      folder = Directory.systemTemp.createTempSync('taygete');
    });

    tearDown(() async {
      await routes.dispose();
      keys.dispose();
      folder.deleteSync(recursive: true);
    });

    /// Maps, on a phone at [at] (null: a device that can't tell), last known
    /// at [last], with [workouts].
    Future<void> openRoutes(
      WidgetTester tester, {
      ({double lat, double lon})? at,
      ({double lat, double lon})? last,
      OfflineMaps? offlineMaps,
      RouteFiles? routeFiles,
      PlaceSearchGateway? placeSearch,
      WorkoutRepository? workouts,
    }) async {
      await start(
        tester,
        usedBefore: true,
        routes: routes,
        routing: routing,
        placeSearch: placeSearch,
        offlineMaps: offlineMaps,
        routeFiles: routeFiles,
        workouts: workouts,
        recording: at == null && last == null
            ? null
            : (
                platform: FakeRecorderPlatform()
                  ..at = at
                  ..lastAt = last,
                file: File('${folder.path}/recording.txt'),
                devices: {
                  for (final kind in DeviceKind.values)
                    kind: DeviceStore(File('${folder.path}/${kind.name}.json')),
                },
                announces: AnnounceStore(
                  File('${folder.path}/announce.json'),
                ),
              ),
      );
      await goTab(tester, 'Maps');
    }

    /// Taps the map [offset] from its centre.
    Future<void> tapMap(WidgetTester tester, Offset offset) async {
      await tester.tapAt(tester.getCenter(find.byType(FlutterMap)) + offset);
      // Past the wait for a second tap, which would zoom.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    }

    testWidgets('a place searched for and chosen is the next waypoint, '
        "the map's centre asked, in the app's language (D50)", (tester) async {
      final search = FakePlaceSearchGateway(
        found: const [
          FoundPlace(
            name: 'Tempelhofer Feld',
            detail: 'Berlin, Germany',
            kind: 'other',
            point: LatLng(52.47, 13.4),
          ),
        ],
      );
      await openRoutes(
        tester,
        at: (lat: 52.52, lon: 13.405),
        placeSearch: search,
      );
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();
      await expectRouteHelp(tester);

      await tester.enterText(find.byType(TextField).first, 'Tempelhof');
      // Past the pause after typing.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(search.asked.single.query, 'Tempelhof');
      expect(search.asked.single.language, 'en');
      expect(search.asked.single.near, isNotNull);
      expect(find.text('Berlin, Germany'), findsOneWidget);

      await tester.tap(find.text('Tempelhofer Feld'));
      await tester.pumpAndSettle();
      expect(routing.asked.single.waypoints, const [
        LatLng(52.52, 13.405),
        LatLng(52.47, 13.4),
      ]);
      expect(find.text('Berlin, Germany'), findsNothing);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('where the instance searches nothing, the planner has no '
        'search field', (tester) async {
      await openRoutes(tester, at: (lat: 52.52, lon: 13.405));
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();
      expect(find.text('Search for a place'), findsNothing);
    });

    testWidgets('a route starts where the phone is, is planned by tapping the '
        'map, saved once named and listed with its distance and climb', (
      tester,
    ) async {
      await openRoutes(tester, at: (lat: 48.137, lon: 11.575));
      expect(find.text('No routes yet'), findsOneWidget);

      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      await expectRouteHelp(tester);

      await tapMap(tester, const Offset(60, 40));
      expect(
        routing.asked.single.waypoints.first,
        const LatLng(48.137, 11.575),
      );
      expect(routing.asked.single.profile, RouteProfile.run);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('100 m up'), findsOneWidget);
      expect(find.text('0 m down'), findsOneWidget);
      expect(find.text('Elevation'), findsOneWidget);

      final save = find.widgetWithText(TextButton, 'Save');
      expect(tester.widget<TextButton>(save).onPressed, isNull);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'),
        'To the park',
      );
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Paved'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Surfaces'), findsOneWidget);
      await tester.tap(save);
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('To the park'), findsOneWidget);
      expect(find.textContaining(' km · 100 m up'), findsOneWidget);
      final [route] =
          await tester.runAsync(routes.all) ?? const <StoredRoute>[];
      expect(route.content?.waypoints, hasLength(2));
      expect(route.content?.planned, isNotNull);
    });

    group("a new route's map opens near the person (D63)", () {
      /// The planner's camera.
      MapCamera camera(WidgetTester tester) => MapCamera.of(
        tester.element(
          find.descendant(
            of: find.byType(FlutterMap),
            matching: find.byType(MarkerLayer),
          ),
        ),
      );

      testWidgets('where the phone was last known, closer, before any fix', (
        tester,
      ) async {
        await openRoutes(tester, last: (lat: 52.52, lon: 13.405));
        await tester.tap(find.text('New route'));
        await tester.pumpAndSettle();

        expect(camera(tester).zoom, 14);
        expect(camera(tester).center.latitude, closeTo(52.52, 1e-6));
        expect(find.text('1'), findsNothing, reason: 'no waypoint set');
      });

      testWidgets('else where the newest workout with a track started', (
        tester,
      ) async {
        final workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
        final start = DateTime.utc(2026, 10, 20, 7);
        await workouts.save(
          WorkoutContent(
            activity: Activity.running,
            startedAt: start,
            endedAt: start.add(const Duration(minutes: 20)),
          ),
          chunksOf(
            SeriesKind.position,
            start: start,
            times: const [0],
            columns: {
              'lat': [475500000],
              'lon': [96800000],
            },
          ),
        );
        await openRoutes(tester, workouts: workouts);
        await tester.tap(find.text('New route'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();

        expect(camera(tester).zoom, 14);
        expect(camera(tester).center.latitude, closeTo(47.55, 1e-6));
        expect(camera(tester).center.longitude, closeTo(9.68, 1e-6));
      });

      testWidgets('else the region, as before', (tester) async {
        await openRoutes(tester);
        await tester.tap(find.text('New route'));
        await tester.pumpAndSettle();

        expect(camera(tester).zoom, lessThan(10));
      });
    });

    testWidgets("from expanded windows on, the planner's details beside its "
        'map (D63)', (tester) async {
      await openRoutes(tester);
      tester.view.physicalSize = const Size(1280, 800);
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();

      expect(
        tester.getTopRight(find.byType(FlutterMap)).dx,
        lessThanOrEqualTo(tester.getTopLeft(find.text('Name')).dx),
      );
    });

    testWidgets('the activity picks the profile, which plans the way again', (
      tester,
    ) async {
      await openRoutes(tester);
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();
      await tapMap(tester, Offset.zero);
      await tapMap(tester, const Offset(60, 40));
      expect(routing.asked.last.profile, RouteProfile.run);

      await tester.tap(find.text('Any activity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cycling').last);
      await tester.pumpAndSettle();

      expect(routing.asked.last.profile, RouteProfile.trekkingBike);
      expect(find.text('Trekking bike'), findsOneWidget);
    });

    testWidgets('a refusal says why; undo takes the last waypoint off', (
      tester,
    ) async {
      routing.refusal = RoutingRefusal.noRoute;
      await openRoutes(tester);
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();
      // A device that can't tell where it is starts with none.
      expect(find.text('1'), findsNothing);

      await tapMap(tester, Offset.zero);
      await tapMap(tester, const Offset(60, 40));
      expect(find.textContaining('No way found there'), findsOneWidget);

      await tester.tap(find.byTooltip('Take the last waypoint off'));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsNothing);
      expect(find.textContaining('No way found there'), findsNothing);
    });

    testWidgets('the line held and dragged pulls out a waypoint between the '
        'two around it, and a waypoint tapped is taken off (D59)', (
      tester,
    ) async {
      await openRoutes(tester, at: (lat: 48.137, lon: 11.575));
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();
      await tapMap(tester, const Offset(120, 80));
      final [start, end] = routing.asked.last.waypoints;

      final centre = tester.getCenter(find.byType(FlutterMap));
      final gesture = await tester.startGesture(
        centre + const Offset(60, 40),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await gesture.moveTo(centre + const Offset(60, -60));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      final [first, pulled, last] = routing.asked.last.waypoints;
      expect((first, last), (start, end));
      expect(pulled.latitude, greaterThan(start.latitude));
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take this waypoint off'));
      await tester.pumpAndSettle();
      expect(routing.asked.last.waypoints, [pulled, end]);
      expect(find.text('3'), findsNothing);
    });

    testWidgets('the maps stop where their tiles stop being drawn', (
      tester,
    ) async {
      await openRoutes(tester);
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<FlutterMap>(find.byType(FlutterMap)).options.maxZoom,
        mapMaxZoom,
      );
    });

    testWidgets('an instance that plans no routes says so', (tester) async {
      routing.isOffered = false;
      await openRoutes(tester);
      await tester.tap(find.text('New route'));
      await tester.pumpAndSettle();

      expect(find.text("Your instance doesn't plan routes."), findsOneWidget);
    });

    group('on the Maps tab (D60)', () {
      Future<void> saveTwo() async {
        for (final (name, end) in [
          ('Isar', const LatLng(48.12, 11.58)),
          ('Englischer Garten', const LatLng(48.16, 11.6)),
        ]) {
          await routes.save(
            RouteContent(
              name: name,
              profile: RouteProfile.run,
              waypoints: [const LatLng(48.137, 11.575), end],
              planned: straightRoute([const LatLng(48.137, 11.575), end]),
            ),
          );
        }
      }

      List<Polyline<Object>> lines(WidgetTester tester) => [
        for (final layer in tester.widgetList<PolylineLayer<Object>>(
          find.descendant(
            of: find.byType(MapsTab),
            matching: find.byType(PolylineLayer<Object>),
          ),
        ))
          ...layer.polylines,
      ];

      testWidgets('on a phone, every route on a map above the list', (
        tester,
      ) async {
        await saveTwo();
        await openRoutes(tester);

        expect(lines(tester), hasLength(2));
        final map = find.descendant(
          of: find.byType(MapsTab),
          matching: find.byType(FlutterMap),
        );
        expect(
          tester.getBottomLeft(map).dy,
          lessThanOrEqualTo(tester.getTopLeft(find.text('Isar')).dy),
        );
      });

      testWidgets('a route tapped on the map opens', (tester) async {
        await routes.save(
          RouteContent(
            name: 'Isar',
            profile: RouteProfile.run,
            waypoints: const [LatLng(48.137, 11.575), LatLng(48.12, 11.58)],
            planned: straightRoute(const [
              LatLng(48.137, 11.575),
              LatLng(48.12, 11.58),
            ]),
          ),
        );
        await openRoutes(tester);

        // The camera fits the one route, whose middle is the map's.
        await tapMap(tester, Offset.zero);
        expect(find.text('Route'), findsOneWidget);
        expect(find.text('Isar'), findsWidgets);
      });

      testWidgets('from expanded windows on, the list and the map side by '
          'side', (tester) async {
        await saveTwo();
        await openRoutes(tester);
        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpAndSettle();

        final map = find.descendant(
          of: find.byType(MapsTab),
          matching: find.byType(FlutterMap),
        );
        expect(
          tester.getTopLeft(map).dx,
          greaterThanOrEqualTo(tester.getTopRight(find.text('Isar')).dx),
        );
        expect(lines(tester), hasLength(2));
      });

      testWidgets('without routes, no map', (tester) async {
        await openRoutes(tester);

        expect(
          find.descendant(
            of: find.byType(MapsTab),
            matching: find.byType(FlutterMap),
          ),
          findsNothing,
        );
        expect(find.text('No routes yet'), findsOneWidget);
      });
    });

    testWidgets('a route is opened, deleted after asking and brought back', (
      tester,
    ) async {
      final id = await routes.save(
        RouteContent(
          name: 'Isar',
          profile: RouteProfile.run,
          waypoints: const [LatLng(48.137, 11.575), LatLng(48.12, 11.58)],
          planned: straightRoute(const [
            LatLng(48.137, 11.575),
            LatLng(48.12, 11.58),
          ]),
        ),
      );
      await openRoutes(tester);
      await tester.tap(find.text('Isar'));
      await tester.pumpAndSettle();
      expect(find.text('Route'), findsOneWidget);
      expect(routing.asked, isEmpty);

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this route?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Isar'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Isar'), findsOneWidget);
      expect((await tester.runAsync(routes.all))!.single.id, id);
    });

    group('as GPX (D45)', () {
      const gpx = '''
<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1">
  <trk><name>Along the Isar</name><trkseg>
    <trkpt lat="48.137" lon="11.575"><ele>519</ele></trkpt>
    <trkpt lat="48.130" lon="11.578"><ele>530</ele></trkpt>
    <trkpt lat="48.120" lon="11.583"><ele>512</ele></trkpt>
  </trkseg></trk>
</gpx>''';
      final file = (name: 'isar.gpx', bytes: utf8.encode(gpx));

      testWidgets('a file picked is kept as drawn: its way, distance and '
          "climb the file's, nothing planned, saved under its name", (
        tester,
      ) async {
        final files = FakeRouteFiles()..picked = file;
        await openRoutes(tester, routeFiles: files);
        await tester.tap(find.text('Bring in a GPX file'));
        await tester.pumpAndSettle();
        expect(find.text('Bring in Along the Isar'), findsOneWidget);
        await tester.tap(find.text('Keep it as drawn'));
        await tester.pumpAndSettle();

        expect(find.text('New route'), findsOneWidget);
        expect(find.text('11 m up'), findsOneWidget);
        expect(routing.asked, isEmpty);
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();

        expect(find.text('Along the Isar'), findsOneWidget);
        final [route] =
            await tester.runAsync(routes.all) ?? const <StoredRoute>[];
        expect(route.content?.planned?.points, hasLength(3));
        expect(route.content?.planned?.elevations, [519, 530, 512]);
      });

      testWidgets('a file Android hands Taygete is planned along the paths '
          'through its points', (tester) async {
        final files = FakeRouteFiles();
        await openRoutes(tester, routeFiles: files);
        files.open(file);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Plan it along the paths'));
        await tester.pumpAndSettle();

        expect(routing.asked.single.waypoints, const [
          LatLng(48.137, 11.575),
          LatLng(48.120, 11.583),
        ]);
        expect(find.text('New route'), findsOneWidget);
      });

      testWidgets('a file without a route says so, and opens nothing', (
        tester,
      ) async {
        final files = FakeRouteFiles()
          ..picked = (name: 'notes.txt', bytes: utf8.encode('Buy milk'));
        await openRoutes(tester, routeFiles: files);
        await tester.tap(find.text('Bring in a GPX file'));
        await tester.pumpAndSettle();

        expect(
          find.text('This file holds no route Taygete can read'),
          findsOneWidget,
        );
        expect(find.text('New route'), findsOneWidget, reason: 'the tile');
        expect(find.text('Keep it as drawn'), findsNothing);
      });

      testWidgets('a route is shared as GPX under its name, or saved where '
          'the device has no share sheet', (tester) async {
        await routes.save(
          RouteContent(
            name: 'Isar: loop',
            profile: RouteProfile.run,
            waypoints: const [LatLng(48.137, 11.575), LatLng(48.12, 11.58)],
            planned: straightRoute(const [
              LatLng(48.137, 11.575),
              LatLng(48.12, 11.58),
            ]),
          ),
        );
        final files = FakeRouteFiles();
        await openRoutes(tester, routeFiles: files);
        await tester.tap(find.text('Isar: loop'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Share as GPX'));
        await tester.pumpAndSettle();

        final shared = files.shared.single;
        expect(shared.name, 'Isar  loop.gpx');
        final text = utf8.decode(shared.bytes);
        expect(text, contains('<name>Isar: loop</name>'));
        expect('<trkpt'.allMatches(text), hasLength(2));
      });

      testWidgets('without a share sheet it says Save', (tester) async {
        await openRoutes(tester, routeFiles: FakeRouteFiles(shares: false));
        await tester.tap(find.text('New route'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Save as GPX'), findsOneWidget);
        expect(find.byTooltip('Share as GPX'), findsNothing);
      });
    });

    testWidgets("a saved route's map is kept offline on request, its tiles "
        'counted, marked in the list, and let go again (D45)', (tester) async {
      final id = await routes.save(
        RouteContent(
          name: 'Isar',
          profile: RouteProfile.run,
          waypoints: const [LatLng(48.137, 11.575), LatLng(48.13, 11.575)],
          planned: straightRoute(const [
            LatLng(48.137, 11.575),
            LatLng(48.13, 11.575),
          ]),
        ),
      );
      final asked = <String>[];
      final offline = OfflineMaps(
        Directory('${folder.path}/offline_maps'),
        client: MockClient((request) async {
          asked.add(request.url.path);
          return request.url.path.startsWith('/styles/')
              ? http.Response(
                  jsonEncode({
                    'version': 8,
                    'sources': {
                      'planet': {
                        'type': 'vector',
                        'tiles': ['https://tiles.example/{z}/{x}/{y}.pbf'],
                        'maxzoom': 14,
                      },
                    },
                    'layers': <Object?>[],
                  }),
                  200,
                )
              : http.Response.bytes(List.filled(1000, 1), 200);
        }),
      );
      addTearDown(offline.dispose);
      // The files and the fake server in turn with the test's own time, until
      // [done]. Every tile is flushed to the disk, so a busy machine needs far
      // more turns than the 150 or so of a quiet one.
      Future<void> until(bool Function() done) async {
        for (var i = 0; i < 3000 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
        }
      }

      final keptMark = find.byWidgetPredicate(
        (widget) =>
            widget is Icon && widget.semanticLabel == 'Map kept offline',
      );
      await openRoutes(tester, offlineMaps: offline);
      expect(keptMark, findsNothing);
      await tester.tap(find.text('Isar'));
      await tester.pumpAndSettle();
      final keep = find.widgetWithText(SwitchListTile, 'Keep the map offline');
      await tester.scrollUntilVisible(
        keep,
        100,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.text(
          'Its map along the way, 2 km either side, on this device for '
          "when there's no network",
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(keep);
      await tester.pumpAndSettle();
      await tester.tap(keep);
      await until(() => !(offline.kept.value[id]?.loading ?? true));
      await tester.pumpAndSettle();
      final tiles = asked.where((path) => !path.startsWith('/styles/'));
      expect(tiles, isNotEmpty);
      expect(tiles.any((path) => path.startsWith('/15/')), isFalse);
      expect(
        find.text(
          'Kept on this device: '
          '${(tiles.length * 1000 / 1000000).toStringAsFixed(1)} MB',
        ),
        findsOneWidget,
      );
      expect(tester.widget<SwitchListTile>(keep).value, isTrue);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(keptMark, findsOneWidget);

      await tester.tap(find.text('Isar'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        keep,
        100,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(keep);
      await tester.pumpAndSettle();
      await tester.tap(keep);
      await until(() => !offline.kept.value.containsKey(id));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(keep).value, isFalse);
      expect(
        Directory('${folder.path}/offline_maps/tiles')
            .listSync(recursive: true)
            .whereType<File>(),
        isEmpty,
      );
    });
  });

  group('workouts (ADR 0030, D24)', () {
    late MemoryWorkoutGateway rows;
    late TaygeteKeys keys;
    late WorkoutRepository workouts;

    setUp(() {
      rows = MemoryWorkoutGateway();
      keys = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => FakeAccountCrypto().keysNumbered(1),
      );
      workouts = WorkoutRepository.sealed(rows, keys);
    });

    tearDown(() => keys.dispose());

    /// A run of [km] at 5:00/km from [startedAt] (the device's time), a fix
    /// every 10 s, 20 m higher in its second half.
    Future<String> saveRun(
      DateTime startedAt, {
      double km = 2.5,
      String? name,
      bool strap = false,
    }) {
      final start = startedAt.toUtc();
      final seconds = (km * 300).round();
      final (content, series) = recordedWorkout(
        Recording(
          activity: Activity.running,
          startedAt: start,
          fixes: [
            for (var s = 0; s <= seconds; s += 10)
              Fix(
                time: start.add(Duration(seconds: s)),
                latE7: (s * 10 / 3 * 89.932).round(),
                lonE7: 0,
                accuracyCm: 500,
                altitudeCm: s < seconds / 2 ? 10000 : 12000,
              ),
          ],
          heartRates: [
            if (strap)
              for (var s = 0; s <= seconds; s += 5)
                HeartRate(
                  time: start.add(Duration(seconds: s)),
                  bpm: s < seconds / 2 ? 140 : 160,
                ),
          ],
          endedAt: start.add(Duration(seconds: seconds)),
        ),
      );
      return workouts.save(content.withText(name: name), series);
    }

    /// An evening's row on the machine, without GPS.
    Future<String> saveRow() {
      final start = DateTime(2026, 10, 28, 21).toUtc();
      return workouts.save(
        WorkoutContent(
          activity: Activity.indoorRowing,
          startedAt: start,
          endedAt: start.add(const Duration(minutes: 31)),
          movingTime: const Duration(minutes: 30),
        ),
        const [],
      );
    }

    Future<void> startWith(WidgetTester tester) =>
        start(tester, usedBefore: true, workouts: workouts);

    testWidgets('home lists them newest first under their months, named by '
        'the time of day where the person named none', (tester) async {
      final run = await saveRun(DateTime(2026, 10, 27, 7, 30));
      await saveRun(DateTime(2026, 9, 3, 18), name: 'Lakeside');
      await saveRow();
      rows.workoutRows['locked'] = (
        keyId: 'train1.1.elsewhere',
        nonce: null,
        payload: rows.workoutRows[run]!.payload,
      );
      await startWith(tester);

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(find.text('No workouts yet'), findsNothing);
      expect(top('October 2026'), lessThan(top('Evening row')));
      expect(top('Evening row'), lessThan(top('Morning run')));
      expect(top('Morning run'), lessThan(top('September 2026')));
      expect(top('September 2026'), lessThan(top('Lakeside')));
      expect(top('Lakeside'), lessThan(top('Locked workout')));
      // In the list, not in the week above it.
      Finder listed(String text) =>
          find.descendant(of: find.byType(ListTile), matching: find.text(text));
      expect(listed('2.50 km'), findsNWidgets(2));
      expect(find.text('12:30'), findsNWidgets(2));
      expect(find.text('5:00 /km'), findsNWidgets(2));
      expect(find.text('30:00'), findsOneWidget);
      expect(
        find.text("This device doesn't hold the key it's sealed with."),
        findsOneWidget,
      );
    });

    testWidgets('home runs on beneath the bar and its fade, its list ending '
        "clear of both; a workout's page covers the bar, its sheet ending clear "
        "of the screen's foot (D63)", (tester) async {
      for (var day = 1; day <= 12; day++) {
        await saveRun(DateTime(2026, 10, day, 7, 30));
      }
      await startWith(tester);
      tester.view.padding = const FakeViewPadding(bottom: 48);
      await tester.pumpAndSettle();
      // The fade's top: what ends above it is wholly in view.
      final bar = find.byKey(FlushNavigationBar.fadeKey);
      final screen = tester.view.physicalSize.height;

      Future<void> endsClearOfTheBar(Finder list) async {
        expect(
          tester.getBottomLeft(list).dy,
          screen,
          reason: 'the list runs on beneath the bar',
        );
        await tester.drag(list, const Offset(0, -5000));
        await tester.pumpAndSettle();
        final items = find.descendant(of: list, matching: find.byType(Text));
        expect(
          tester.getBottomLeft(items.last).dy,
          lessThan(tester.getTopLeft(bar).dy),
          reason: 'its end scrolls out from under the bar',
        );
      }

      await endsClearOfTheBar(find.byType(Scrollable).first);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Morning run').first);
      await tester.pumpAndSettle();

      expect(bar, findsNothing);
      final sheet = find.descendant(
        of: find.byType(DraggableScrollableSheet),
        matching: find.byType(Scrollable),
      );
      for (var i = 0; i < 3; i++) {
        await tester.drag(sheet, const Offset(0, -5000));
        await tester.pumpAndSettle();
      }
      final items = find.descendant(of: sheet, matching: find.byType(Text));
      expect(
        tester.getBottomLeft(items.last).dy,
        lessThanOrEqualTo(screen - 48),
      );
    });

    testWidgets('above them, this week: its time, distance and workouts, and '
        'its days from Monday in British English (D60)', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      // Saturday, 31 October 2026.
      await withClock(Clock.fixed(DateTime(2026, 10, 31, 15)), () async {
        await saveRun(DateTime(2026, 10, 27, 7, 30));
        await saveRow();
        // Sunday before: last week's.
        await saveRun(DateTime(2026, 10, 25, 9));
        await startWith(tester);

        final week = find.byType(WeekCard);
        Finder inWeek(String text) =>
            find.descendant(of: week, matching: find.text(text));
        expect(inWeek('This week'), findsOneWidget);
        // 12:30 running and 30:00 rowing.
        expect(inWeek('42 min'), findsOneWidget);
        expect(inWeek('2.50 km'), findsOneWidget);
        expect(inWeek('2'), findsOneWidget);
        final letters = tester
            .widgetList<Text>(
              find.descendant(of: week, matching: find.byType(Text)),
            )
            .map((text) => text.data)
            .toList();
        expect(letters.sublist(letters.length - 7), [
          'M', 'T', 'W', 'T', 'F', 'S', 'S', //
        ]);
        expect(
          tester.getTopLeft(week).dy,
          lessThan(tester.getTopLeft(find.text('October 2026')).dy),
        );
      });
    });

    testWidgets('Profile charts the last 12 weeks, this week chosen, a week '
        'tapped showing its own, and sums up the year by activity (D60)', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      // Saturday, 31 October 2026.
      await withClock(Clock.fixed(DateTime(2026, 10, 31, 15)), () async {
        await saveRun(DateTime(2026, 10, 27, 7, 30));
        await saveRow();
        await saveRun(DateTime(2026, 9, 3, 18));
        await startWith(tester);
        await openProgress(tester);

        final weeks = find.byType(WeeksCard);
        Finder inWeeks(String text) =>
            find.descendant(of: weeks, matching: find.text(text));
        expect(inWeeks('Last 12 weeks'), findsOneWidget);
        expect(inWeeks('This week'), findsOneWidget);
        // 12:30 running and 30:00 rowing.
        expect(inWeeks('42 min · 2.50 km · 2 workouts'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Week of 31 Aug'));
        await tester.pump();
        expect(inWeeks('Week of 31 Aug'), findsOneWidget);
        expect(inWeeks('12 min · 2.50 km · 1 workout'), findsOneWidget);

        final year = find.byType(YearCard);
        expect(
          find.descendant(of: year, matching: find.text('2026')),
          findsOneWidget,
        );
        double top(String text) => tester
            .getTopLeft(find.descendant(of: year, matching: find.text(text)))
            .dy;
        expect(top('Rowing indoors'), lessThan(top('Running')));
        expect(
          find.descendant(
            of: year,
            matching: find.text('2 workouts · 25 min · 5.00 km'),
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets("a workout's page shows its map, totals, splits and charts, "
        'and where the map comes from', (tester) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30));
      await startWith(tester);

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(
        tester.widget<FlutterMap>(find.byType(FlutterMap)).options.maxZoom,
        mapMaxZoom,
      );
      expect(find.text('2.50 km'), findsOneWidget);
      expect(find.text('20 m'), findsOneWidget);
      expect(find.text('whole time'), findsOneWidget);
      // What the map's source sees, one tap away (D63).
      const sees =
          "Map by OpenFreeMap: it sees your device's address and the area "
          'shown, not your track.';
      expect(find.text(sees), findsNothing);
      await tester.tap(find.byTooltip("What's this?"));
      await tester.pumpAndSettle();
      expect(find.text('About the map'), findsOneWidget);
      expect(find.text(sees), findsOneWidget);
      expect(find.text('What OpenFreeMap keeps'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('km 3'), 200);
      expect(find.text('Splits'), findsOneWidget);
      expect(find.text('km 1'), findsOneWidget);
      expect(find.text('km 2'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Elevation'), 200);
      expect(find.text('Pace'), findsOneWidget);
    });

    testWidgets("drawn from the instance's own tiles, the page says the "
        'instance keeps nothing of the area shown (D50)', (tester) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30));
      await start(
        tester,
        usedBefore: true,
        workouts: workouts,
        mapSource: const MapSource(
          name: 'taygete.example.org',
          styleUrl: 'https://taygete.example.org/map/style/light.json',
          darkStyleUrl: 'https://taygete.example.org/map/style/dark.json',
          attribution: '© OpenStreetMap contributors · Protomaps',
          tileKey: 'm1.20000.mac',
        ),
      );

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip("What's this?"));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Map by your instance, taygete.example.org, from OpenStreetMap: it '
          'keeps nothing of the area shown.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('sees your device'), findsNothing);
    });

    group("a workout's page as Strava's (D63)", () {
      MapCamera camera(WidgetTester tester) =>
          MapCamera.of(tester.element(find.byType(PolylineLayer)));

      Future<void> openRun(WidgetTester tester) async {
        await saveRun(DateTime(2026, 10, 27, 7, 30));
        await startWith(tester);
        await tester.tap(find.text('Morning run'));
        await tester.pumpAndSettle();
      }

      testWidgets('its map to the foot of the screen, under a sheet with its '
          'name; pulled down, the map fits the track anew, closer', (
        tester,
      ) async {
        await openRun(tester);
        expect(
          tester.getBottomLeft(find.byType(FlutterMap)).dy,
          tester.view.physicalSize.height,
        );
        final sheet = find.byType(DraggableScrollableSheet);
        expect(
          find.descendant(of: sheet, matching: find.text('Morning run')),
          findsOneWidget,
        );
        final before = camera(tester);

        await tester.drag(find.text('2.50 km'), const Offset(0, 400));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(camera(tester).zoom, greaterThan(before.zoom));
        expect(
          camera(tester).center.latitude,
          greaterThan(before.center.latitude),
          reason:
              'the track lower on the larger map: the map looks south of it',
        );
      });

      testWidgets("pulled up, the round back button turns into a bar's "
          'chevron that lowers the sheet again', (tester) async {
        await openRun(tester);
        expect(find.byTooltip('Back'), findsOneWidget);
        expect(find.byTooltip('Show the map'), findsNothing);

        final sheet = find
            .descendant(
              of: find.byType(DraggableScrollableSheet),
              matching: find.byType(Material),
            )
            .first;
        BorderRadiusGeometry corners() =>
            (tester.widget<Material>(sheet).shape! as RoundedRectangleBorder)
                .borderRadius;
        double nameBelowTop() =>
            tester
                .getTopLeft(
                  find.descendant(
                    of: sheet,
                    matching: find.text('Morning run'),
                  ),
                )
                .dy -
            tester.getTopLeft(sheet).dy;
        expect(
          corners(),
          const BorderRadius.vertical(top: Radius.circular(28)),
        );
        expect(nameBelowTop(), greaterThanOrEqualTo(28), reason: 'the handle');

        await tester.drag(find.text('2.50 km'), const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Show the map'), findsOneWidget);
        expect(find.byTooltip('Back'), findsNothing);
        // As Strava's (D65): square corners, no handle, the bar naming the
        // activity, the workout's name only once, on the sheet.
        expect(corners(), BorderRadius.zero);
        tester
            .state<ScrollableState>(
              find.descendant(of: sheet, matching: find.byType(Scrollable)),
            )
            .position
            .jumpTo(0);
        await tester.pump();
        expect(nameBelowTop(), closeTo(0, 1));
        expect(find.text('Running'), findsOneWidget);
        expect(find.text('Morning run'), findsOneWidget);

        await tester.tap(find.byTooltip('Show the map'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Back'), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(WorkoutScreen), findsNothing);
      });

      testWidgets('from expanded windows on, the map beside the rest', (
        tester,
      ) async {
        await saveRun(DateTime(2026, 10, 27, 7, 30));
        await startWith(tester);
        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Morning run').last);
        await tester.pumpAndSettle();

        expect(find.byType(DraggableScrollableSheet), findsNothing);
        expect(
          tester.getTopRight(find.byType(FlutterMap)).dx,
          lessThanOrEqualTo(tester.getTopLeft(find.text('2.50 km')).dx),
        );
      });

      testWidgets("the map's credit opens on the theme's surface, in its "
          'colours', (tester) async {
        await openRun(tester);
        final credit = tester.widget<RichAttributionWidget>(
          find.byType(RichAttributionWidget),
        );
        final scheme = Theme.of(
          tester.element(find.byType(RichAttributionWidget)),
        ).colorScheme;
        expect(credit.popupBackgroundColor, scheme.surfaceContainerHigh);

        await tester.tap(find.byTooltip('Map credits'));
        await tester.pumpAndSettle();
        final text = find.textContaining('OpenFreeMap © OpenMapTiles');
        expect(text, findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find
                    .descendant(
                      of: find.byType(TextSourceAttribution),
                      matching: find.byType(Text),
                    )
                    .first,
              )
              .style
              ?.color,
          scheme.onSurface,
        );
      });
    });

    testWidgets("a workout with a strap shows the heart's average and highest "
        'rate, by split too, and its chart', (tester) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30), strap: true);
      await startWith(tester);

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('highest heart rate'), 100);
      expect(find.text('average heart rate'), findsOneWidget);
      expect(find.text('highest heart rate'), findsOneWidget);
      expect(find.text('160 bpm'), findsWidgets);
      await tester.scrollUntilVisible(find.text('Heart rate'), 200);
      expect(find.text('Heart rate'), findsOneWidget);
    });

    testWidgets('a workout without a strap shows no heart rate', (
      tester,
    ) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30));
      await startWith(tester);

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();

      expect(find.text('average heart rate'), findsNothing);
      await tester.scrollUntilVisible(find.text('Elevation'), 200);
      expect(find.text('Heart rate'), findsNothing);
    });

    testWidgets("a row's page shows its split, stroke rate and power, its "
        'splits by 500 m and no map', (tester) async {
      final start = DateTime(2026, 10, 28, 18).toUtc();
      final (content, series) = recordedWorkout(
        Recording(
          activity: Activity.indoorRowing,
          startedAt: start,
          rowing: [
            for (var s = 0; s <= 300; s += 2)
              RowingSample(
                time: start.add(Duration(seconds: s)),
                strokeRate: 24,
                strokes: s * 24 ~/ 60,
                metres: (s * 500 / 120).round(),
                watts: 160,
              ),
          ],
          endedAt: start.add(const Duration(seconds: 300)),
        ),
      );
      await workouts.save(content, series);
      await startWith(tester);

      expect(find.text('2:00 /500 m'), findsOneWidget);
      await tester.tap(find.text('Evening row'));
      await tester.pumpAndSettle();

      expect(find.byType(FlutterMap), findsNothing);
      expect(find.text('average split'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('strokes'), 100);
      expect(find.text('120'), findsOneWidget);
      expect(find.text('average power'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('1000–1250 m'), 100);
      expect(find.text('0–500 m'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Power'), 200);
      expect(find.text('Stroke rate'), findsOneWidget);
    });

    testWidgets('a workout without GPS has no map, splits nor charts', (
      tester,
    ) async {
      await saveRow();
      await startWith(tester);

      await tester.tap(find.text('Evening row'));
      await tester.pumpAndSettle();

      expect(find.text('30:00'), findsOneWidget);
      expect(find.byType(FlutterMap), findsNothing);
      expect(find.text('Splits'), findsNothing);
      expect(find.text('Pace'), findsNothing);
    });

    testWidgets('a run goes out as GPX, TCX or FIT, a row as TCX or FIT '
        'alone (D49)', (tester) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30), strap: true);
      await saveRow();
      final files = FakeRouteFiles();
      await start(
        tester,
        usedBefore: true,
        workouts: workouts,
        routeFiles: files,
      );

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Export'));
      await tester.pumpAndSettle();
      expect(find.text('GPX'), findsOneWidget);
      expect(find.text('TCX'), findsOneWidget);
      await tester.tap(find.text('FIT'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      final fit = files.shared.single;
      expect(fit.name, endsWith('.fit'));
      expect(String.fromCharCodes(fit.bytes, 8, 12), '.FIT');
      expect(files.sharedTypes.single, 'application/vnd.ant.fit');

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Evening row'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Export'));
      await tester.pumpAndSettle();
      expect(find.text('GPX'), findsNothing);
      await tester.tap(find.text('TCX'));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(utf8.decode(files.shared.last.bytes), contains('Sport="Other"'));
    });

    testWidgets("where the instance can't be asked for its map source, the "
        'page says so and shows the rest', (tester) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30));
      await start(
        tester,
        usedBefore: true,
        workouts: workouts,
        mapReachable: false,
      );

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();

      expect(find.byType(FlutterMap), findsNothing);
      expect(find.text("The map can't be loaded now."), findsOneWidget);
      expect(find.text('2.50 km'), findsOneWidget);
    });

    testWidgets('a workout renamed on its page is renamed in the list', (
      tester,
    ) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30));
      await startWith(tester);

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Name'),
        'Before work',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Notes'),
        'Legs heavy.',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Before work'), findsWidgets);
      expect(find.text('Legs heavy.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Before work'), findsOneWidget);
      expect(find.text('Morning run'), findsNothing);
      final saved = (await workouts.all()).single.content!;
      expect(saved.name, 'Before work');
      expect(saved.notes, 'Legs heavy.');
    });

    testWidgets("a workout's activity is changed on its page, as the Loop's "
        'come as Other (D39)', (tester) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30));
      await startWith(tester);

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Running').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Walking').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Morning walk'), findsWidgets);
      expect((await workouts.all()).single.content?.activity, Activity.walking);
    });

    testWidgets('deleting asks first, leaves the list at once and can be '
        'undone for a moment', (tester) async {
      await saveRun(DateTime(2026, 10, 27, 7, 30));
      await startWith(tester);

      Future<void> delete() async {
        await tester.tap(find.text('Morning run'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Delete this workout?'), findsOneWidget);
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Morning run'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('2.50 km'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await delete();
      expect(find.text('Morning run'), findsNothing);
      expect(find.text('Workout deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Morning run'), findsOneWidget);

      await delete();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Morning run'), findsNothing);
      expect(await workouts.all(), isEmpty);
    });

    group('their weather (ADR 0036)', () {
      late FakeWeatherGateway weather;
      final morning = DateTime(2026, 10, 27, 7, 30).toUtc();

      setUp(() {
        final hour = DateTime.utc(
          morning.year,
          morning.month,
          morning.day,
          morning.hour,
        );
        weather = FakeWeatherGateway(
          answer: [
            WeatherHour(
              time: hour,
              temperature: 11.6,
              feelsLike: 9.8,
              precipitation: 0.6,
              code: 61,
              wind: 4.2,
              gusts: 9.7,
              windFrom: 220,
            ),
            WeatherHour(
              time: hour.add(const Duration(hours: 1)),
              temperature: 13.8,
              precipitation: 0.6,
              code: 61,
              wind: 3,
            ),
          ],
        );
      });

      Future<void> openPage(WidgetTester tester, String name) async {
        await tester.tap(find.text(name));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
      }

      testWidgets("a run's page asks once for the weather where it started, "
          'keeps it, and shows it with Open-Meteo named', (tester) async {
        final id = await saveRun(DateTime(2026, 10, 27, 7, 30));
        await start(
          tester,
          usedBefore: true,
          workouts: workouts,
          weather: weather,
        );
        await openPage(tester, 'Morning run');

        final [asked] = weather.asked;
        expect((asked.lat, asked.lon), (0.0, 0.0));
        expect(asked.from, morning);
        await tester.scrollUntilVisible(
          find.text('Weather data by Open-Meteo.com'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Rain · 12–14 °C'), findsOneWidget);
        expect(find.text('Felt like 10 °C'), findsOneWidget);
        expect(
          find.text('Wind 15 km/h from the south-west, gusts up to 35 km/h'),
          findsOneWidget,
        );
        expect(find.text('1.2 mm fell'), findsOneWidget);
        final kept = (await tester.runAsync(workouts.all))!
            .singleWhere((workout) => workout.id == id);
        expect(kept.content!.weather?.hours, weather.answer);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await openPage(tester, 'Morning run');
        expect(weather.asked, hasLength(1), reason: 'kept, not asked again');
      });

      testWidgets('a workout without a track asks for none', (tester) async {
        await saveRow();
        await start(
          tester,
          usedBefore: true,
          workouts: workouts,
          weather: weather,
        );
        await openPage(tester, 'Evening row');
        expect(weather.asked, isEmpty);
        expect(find.text('Weather data by Open-Meteo.com'), findsNothing);
      });

      testWidgets('where none came, the page shows none, and asks again as '
          'it opens next', (tester) async {
        weather.failing = true;
        await saveRun(DateTime(2026, 10, 27, 7, 30));
        await start(
          tester,
          usedBefore: true,
          workouts: workouts,
          weather: weather,
        );
        await openPage(tester, 'Morning run');
        expect(
          find.text('Weather data by Open-Meteo.com', skipOffstage: false),
          findsNothing,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        await openPage(tester, 'Morning run');
        expect(weather.asked, hasLength(2));
      });
    });
  });
}

/// The instance's map source, or none where it can't be asked.
class _FakeMapSourceGateway(final MapSource? _source)
    implements MapSourceGateway {
  @override
  Future<MapSource> source() async => _source ?? (throw StateError('offline'));
}

const openFreeMap = MapSource(
  name: 'OpenFreeMap',
  styleUrl: 'https://tiles.openfreemap.org/styles/liberty',
  attribution: 'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
  aboutUrl: 'https://openfreemap.org',
);
