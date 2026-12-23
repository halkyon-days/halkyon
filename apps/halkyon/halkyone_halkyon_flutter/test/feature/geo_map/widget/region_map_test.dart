import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_map.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late Atlas atlas;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    atlas = await GeoMapRepository().atlas();
  });

  /// Shows the maps at a phone's size, anew unless [key] is the one shown;
  /// what is picked lands in the list, and shows as picked.
  Future<List<String>> show(
    WidgetTester tester, {
    Key? key,
    CountryTaps countryTaps = CountryTaps.pickOrOpen,
    Set<String> around = const {},
    String? right,
    String? wrong,
    bool readOnly = false,
    bool namesCountryParts = true,
  }) async {
    tester.view
      ..physicalSize = const Size(400, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final picked = <String>[];
    final shown = key ?? UniqueKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: halkyonTheme(Brightness.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => RegionMap(
                key: shown,
                atlas: atlas,
                countryTaps: countryTaps,
                around: around,
                selected: picked.lastOrNull,
                right: right,
                wrong: wrong,
                namesCountryParts: namesCountryParts,
                onRegionTapped: readOnly
                    ? null
                    : (code) => setState(() => picked.add(code)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return picked;
  }

  RegionMapState state(WidgetTester tester) =>
      tester.state<RegionMapState>(find.byType(RegionMap));

  Future<void> tapAt(WidgetTester tester, GeoPoint point) async {
    await tester.tapAt(state(tester).globalOffsetOf(point));
    await tester.pumpAndSettle();
  }

  /// The chip [label], also where the row's end hides it.
  Finder chip(String label) =>
      find.widgetWithText(ActionChip, label, skipOffstage: false);

  Finder back(String label) => find.widgetWithText(TextButton, label);

  /// Taps the chip [label], scrolling the row of chips to it first.
  Future<void> choose(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(
      chip(label),
      100,
      scrollable: find.descendant(
        of: find.byType(RegionMap),
        matching: find.byType(Scrollable),
      ),
    );
    // Until the row stops: a tap on a moving list only stops it.
    await tester.pumpAndSettle();
    await tester.tap(chip(label));
    await tester.pumpAndSettle();
  }

  /// How far apart [a] and [b] show, in pixels.
  double apart(WidgetTester tester, GeoPoint a, GeoPoint b) =>
      (state(tester).globalOffsetOf(a) - state(tester).globalOffsetOf(b))
          .distance;

  const tokyo = (139.69, 35.69);

  testWidgets("while answering, Japan's parts have no chips, which would "
      'name the answer or where it lies; the map opens them at a tap, and the '
      "world's continents keep theirs", (tester) async {
    final picked = await show(
      tester,
      countryTaps: CountryTaps.open,
      // The questions studied, all prefectures: on the whole of Japan.
      around: {'JP-13', 'JP-27'},
      namesCountryParts: false,
    );

    expect(back('East Asia'), findsOneWidget);
    expect(chip('Hokkaidō'), findsNothing);
    expect(chip('Kantō'), findsNothing);
    await tapAt(tester, tokyo);
    expect(find.text('Kantō'), findsOneWidget);
    await tapAt(tester, tokyo);
    expect(picked, ['JP-13']);

    await tester.tap(back('Japan'));
    await tester.pumpAndSettle();
    expect(chip('Okinawa'), findsNothing);
    await tester.tap(back('East Asia'));
    await tester.pumpAndSettle();
    await tester.tap(back('World'));
    await tester.pumpAndSettle();
    expect(chip('Europe'), findsOneWidget);
  });

  testWidgets('Japan is picked in East Asia, and once it is, a chip opens '
      'its prefectures in layers; Back goes up one', (tester) async {
    final picked = await show(tester);

    await choose(tester, 'East Asia');
    expect(chip('Prefectures'), findsNothing);
    await tapAt(tester, tokyo);
    expect(picked, ['JP']);

    await tester.tap(chip('Prefectures'));
    await tester.pumpAndSettle();
    expect(chip('Kantō'), findsOneWidget);
    expect(back('East Asia'), findsOneWidget);

    // Tokyo, on the whole of Japan: Kantō opens, nothing is picked yet.
    await tapAt(tester, tokyo);
    expect(chip('Kantō'), findsNothing);
    expect(find.text('Kantō'), findsOneWidget);
    expect(picked, ['JP']);

    await tapAt(tester, tokyo);
    expect(picked, ['JP', 'JP-13']);

    await tester.tap(back('Japan'));
    await tester.pumpAndSettle();
    await choose(tester, 'Kansai');
    // Osaka Castle.
    await tapAt(tester, (135.53, 34.69));
    expect(picked, ['JP', 'JP-13', 'JP-27']);

    await tester.tap(back('Japan'));
    await tester.pumpAndSettle();
    await tester.tap(back('East Asia'));
    await tester.pumpAndSettle();
    expect(find.text('East Asia'), findsOneWidget);
    // Osaka is within Japan; Seoul isn't.
    expect(chip('Prefectures'), findsOneWidget);
    await tapAt(tester, (126.98, 37.57));
    expect(picked.last, 'KR');
    expect(chip('Prefectures'), findsNothing);
    await tester.tap(back('World'));
    await tester.pumpAndSettle();
    expect(chip('Europe'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('studying a prefecture, a tap on Japan opens it; studying a '
      'country, it picks Japan and no chip offers the prefectures', (
    tester,
  ) async {
    var picked = await show(tester, countryTaps: CountryTaps.open);
    await choose(tester, 'East Asia');
    expect(chip('Prefectures'), findsNothing);
    await tapAt(tester, tokyo);
    expect(picked, isEmpty);
    expect(chip('Kantō'), findsOneWidget);

    picked = await show(tester, countryTaps: CountryTaps.pick);
    await choose(tester, 'East Asia');
    expect(chip('Prefectures'), findsNothing);
    await tapAt(tester, tokyo);
    expect(picked, ['JP']);
  });

  testWidgets('a region picked comes to the middle of the map, at the zoom '
      'it had, as far as the layer still fills it: shown whole, it stays '
      'put', (tester) async {
    final picked = await show(tester, around: {'JP-13', 'JP-27'});
    await choose(tester, 'Kantō');
    final canvas = tester.getRect(
      find.descendant(
        of: find.byType(RegionMap),
        matching: find.byType(ClipRRect),
      ),
    );
    final chiba = atlas.region('JP-12')!.marker;
    final whole = state(tester).globalOffsetOf(chiba);
    await tapAt(tester, chiba);
    expect(picked, ['JP-12']);
    expect(state(tester).globalOffsetOf(chiba), whole);

    // Zoomed in around Chiba, it stays where it was, off the middle, and
    // comes to it.
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(
      mouse.hover(state(tester).globalOffsetOf(chiba)),
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final zoom = apart(tester, tokyo, chiba);
    expect(
      (state(tester).globalOffsetOf(chiba) - canvas.center).distance,
      greaterThan(20),
    );

    await tapAt(tester, chiba);

    expect(picked, ['JP-12', 'JP-12']);
    expect(
      (state(tester).globalOffsetOf(chiba) - canvas.center).distance,
      lessThan(2),
    );
    expect(apart(tester, tokyo, chiba), closeTo(zoom, 0.5));
  });

  testWidgets('a region beyond the group shown, panned to and picked, comes '
      "to the middle too, never pulled back into the group's frame (the "
      "developer's review, 16 Nov 2026: Hokkaidō from Tōhoku)", (
    tester,
  ) async {
    final picked = await show(tester, around: {'JP-13', 'JP-27'});
    await choose(tester, 'Tōhoku');
    final canvas = tester.getRect(
      find.descendant(
        of: find.byType(RegionMap),
        matching: find.byType(ClipRRect),
      ),
    );
    final aomori = atlas.region('JP-02')!.marker;
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(
      mouse.hover(state(tester).globalOffsetOf(aomori)),
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    // Northwards, as far as the middle of the map from Aomori's mark.
    await tester.dragFrom(
      canvas.center,
      canvas.center - state(tester).globalOffsetOf(aomori) + canvas.center,
    );
    await tester.pumpAndSettle();
    // Hokkaidō's southern tip, Hakodate, now in view.
    const hakodate = (140.73, 41.77);
    expect(canvas.contains(state(tester).globalOffsetOf(hakodate)), isTrue);

    await tapAt(tester, hakodate);

    expect(picked, ['JP-01']);
    final hokkaido = atlas.region('JP-01')!.marker;
    expect(
      (state(tester).globalOffsetOf(hokkaido) - canvas.center).distance,
      lessThan(2),
    );
  });

  testWidgets('a map that grows or shrinks keeps where it shows and its zoom, '
      'never shown whole again', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var height = 500.0;
    late StateSetter resize;
    await tester.pumpWidget(
      MaterialApp(
        theme: halkyonTheme(Brightness.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              resize = setState;
              return SizedBox(
                height: height,
                child: RegionMap(atlas: atlas, around: const {'JP-13'}),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(
      mouse.hover(state(tester).globalOffsetOf(tokyo)),
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    const kyoto = (135.77, 35.01);
    final zoomed = apart(tester, tokyo, kyoto);

    // As a caption below it grows by a line.
    resize(() => height = 470);
    await tester.pumpAndSettle();

    expect(apart(tester, tokyo, kyoto), closeTo(zoomed, 0.5));
  });

  testWidgets('a group of one region picks it at once', (tester) async {
    final picked = await show(tester, around: {'JP-13', 'JP-27'});

    await choose(tester, 'Hokkaidō');
    // Naha, on Okinawa's main island.
    await tapAt(tester, (127.68, 26.21));

    expect(picked, ['JP-01', 'JP-47']);
    expect(chip('Kantō'), findsOneWidget);
  });

  testWidgets('a country in two groups opens the one nearer the tap: '
      'Moscow Europe, Siberia East Asia', (tester) async {
    await show(tester);

    await tapAt(tester, (37.6, 55.75));
    expect(find.text('Europe'), findsOneWidget);
    await tester.tap(back('World'));
    await tester.pumpAndSettle();

    await tapAt(tester, (100, 62));
    expect(find.text('East Asia'), findsOneWidget);
  });

  testWidgets('Antarctica, in no group, is picked on the whole world', (
    tester,
  ) async {
    final picked = await show(tester);

    await tapAt(tester, (0, -80));

    expect(picked, ['AQ']);
  });

  testWidgets('a tiny country is picked on its ring and a tap beside it '
      'picks the land there, without zooming; Ctrl and scroll zoom', (
    tester,
  ) async {
    final picked = await show(tester);
    await choose(tester, 'Europe');
    final liechtenstein = atlas.region('LI')!.marker;
    const zurich = (8.54, 47.37);
    final before = apart(tester, liechtenstein, zurich);

    await tapAt(tester, liechtenstein);
    expect(picked, ['LI']);

    // In Switzerland, just off Liechtenstein's ring.
    await tester.tapAt(
      state(tester).globalOffsetOf(liechtenstein) - const Offset(12, 0),
    );
    await tester.pumpAndSettle();
    expect(picked, ['LI', 'CH']);
    expect(apart(tester, liechtenstein, zurich), before);

    // Scrolling alone leaves the map, and says how to zoom.
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(
      mouse.hover(state(tester).globalOffsetOf(liechtenstein)),
    );
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
    await tester.pump();
    expect(apart(tester, liechtenstein, zurich), before);
    final note = find.ancestor(
      of: find.text('Ctrl + scroll to zoom'),
      matching: find.byType(AnimatedOpacity),
    );
    expect(tester.widget<AnimatedOpacity>(note).opacity, 1);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(tester.widget<AnimatedOpacity>(note).opacity, 0);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(apart(tester, liechtenstein, zurich), greaterThan(before * 2));
    expect(tester.widget<AnimatedOpacity>(note).opacity, 0);
  });

  testWidgets('across the antimeridian, Samoa is picked on its ring though '
      "American Samoa's is near", (tester) async {
    final picked = await show(tester);
    await choose(tester, 'Oceania');

    await tapAt(tester, atlas.region('WS')!.marker);

    expect(picked, ['WS']);
  });

  testWidgets('read-only, the layers still open, but nothing is picked', (
    tester,
  ) async {
    final picked = await show(tester, readOnly: true);

    await choose(tester, 'Europe');
    await tapAt(tester, atlas.region('LI')!.marker);

    expect(find.text('Europe'), findsOneWidget);
    expect(picked, isEmpty);
  });

  testWidgets('it opens on the deepest layer showing what it is around', (
    tester,
  ) async {
    await show(tester, around: {'FR', 'DE'});
    expect(find.text('Europe'), findsOneWidget);
    expect(back('World'), findsOneWidget);

    await show(tester, around: {'JP-13', 'JP-27'});
    expect(chip('Kantō'), findsOneWidget);
    expect(back('East Asia'), findsOneWidget);

    await show(tester, around: {'JP-13', 'JP-14'});
    expect(find.text('Kantō'), findsOneWidget);
    expect(back('Japan'), findsOneWidget);

    await show(tester, around: {'FR', 'JP-13'});
    expect(chip('Europe'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('checked, it opens on the layer of the right and the wrong '
      'region, or on the whole world when they share none', (tester) async {
    await show(tester, right: 'JP-13', wrong: 'JP-14');
    expect(find.text('Kantō'), findsOneWidget);
    expect(chip('Kantō'), findsNothing);

    await show(tester, right: 'JP-13', wrong: 'KR');
    expect(find.text('East Asia'), findsOneWidget);

    await show(tester, right: 'CY', wrong: 'JP');
    expect(chip('Europe'), findsOneWidget);
  });

  testWidgets('once checked, it flies to a layer showing the right and the '
      'wrong region, unless it shows them already', (tester) async {
    const key = ValueKey('map');
    await show(tester, key: key, around: {'JP-13', 'JP-14'});
    expect(find.text('Kantō'), findsOneWidget);

    await show(tester, key: key, right: 'JP-13', wrong: 'JP-14');
    expect(find.text('Kantō'), findsOneWidget);

    await show(tester, key: key, right: 'JP-13', wrong: 'KR');
    expect(find.text('East Asia'), findsOneWidget);
  });

  testWidgets('every layer zooms, the whole world and Japan too', (
    tester,
  ) async {
    await show(tester);
    const kyoto = (135.77, 35.01);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    Future<void> zoomIn() async {
      await tester.sendEventToBinding(
        mouse.hover(state(tester).globalOffsetOf(tokyo)),
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
    }

    var before = apart(tester, tokyo, kyoto);
    await zoomIn();
    expect(apart(tester, tokyo, kyoto), greaterThan(before * 2));

    await show(tester, around: {'JP-13', 'JP-27'});
    expect(back('East Asia'), findsOneWidget);
    before = apart(tester, tokyo, kyoto);
    await zoomIn();
    expect(apart(tester, tokyo, kyoto), greaterThan(before * 2));
  });

  testWidgets('in a page that scrolls, the map is never taller than its '
      'share of the screen, so all of it shows while zooming', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1600, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: halkyonTheme(Brightness.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RegionMap(atlas: atlas, onRegionTapped: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final map = tester.getSize(
      find.descendant(
        of: find.byType(RegionMap),
        matching: find.byType(ClipRRect),
      ),
    );
    expect(map.width, 1600);
    expect(map.height, 900 * RegionMapState.screenShare);
  });
}
