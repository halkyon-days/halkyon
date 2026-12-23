import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_extras.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_composer_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_map.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/data/stroke_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/stroke_order_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/writing_canvas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/rating_row.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_card_body.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_settings_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Card;

import '../../../support/fake_pomodoro_platform.dart';
import '../../../support/fake_review_gateway.dart';
import '../../../support/fake_settings_gateway.dart';
import '../../../support/loaded_maps.dart';
import '../../../support/loaded_strokes.dart';
import '../../../support/memory_device_settings_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// Rich content with one paragraph of [text].
RichContent paragraph(String text) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {'insert': text},
          ],
        },
      },
    ],
  },
});

void main() {
  late FakeCardGateway gateway;
  late CardRepository cards;
  late FakeTagGateway tagGateway;
  late TagRepository tags;
  late FakeSettingsGateway settingsGateway;

  setUp(() {
    gateway = FakeCardGateway();
    cards = CardRepository(gateway);
    tagGateway = FakeTagGateway();
    tags = TagRepository(tagGateway);
    settingsGateway = FakeSettingsGateway();
  });
  tearDown(() async {
    await cards.dispose();
    await tags.dispose();
  });

  /// Studies the studyset `japanese`, with the cards the test gave [cards]:
  /// the app reads them from the same [gateway]. Its fronts are in
  /// [frontLanguage], none unless given.
  Future<void> study(
    WidgetTester tester, {
    GeoMapRepository? maps,
    FakeReviewGateway? reviews,
    StrokeRepository? strokes,
    String? frontLanguage,
    double width = 1200,
    MemoryDeviceSettingsStore? deviceSettings,
    FakePdfSourceGateway? pdfGateway,
    FakePomodoroPlatform? pomodoro,
    DeviceSettings device = const DeviceSettings(),
    String title = 'Japanese',
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(
              StudysetContent(
                title: title,
                description: RichContent.empty(),
                frontLanguage: frontLanguage,
              ),
            ),
          ),
        cardGateway: gateway,
        tagGateway: tagGateway,
        settingsGateway: settingsGateway,
        reviewGateway: reviews,
        maps: maps,
        strokes: strokes,
        deviceSettingsStore: deviceSettings,
        pdfGateway: pdfGateway,
        pomodoro: pomodoro,
        deviceSettings: device,
      ),
      location: RoutePaths.study('japanese'),
    );
  }

  testWidgets('shows the front with the ratings, each with a face and when '
      'the card comes back; the back once shown', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );

    await study(tester);
    expect(find.textContaining('猫', findRichText: true), findsOneWidget);
    expect(find.textContaining('cat', findRichText: true), findsNothing);
    for (final label in ['Bad', 'OK', 'Good', 'Perfect']) {
      expect(find.text(label), findsOneWidget);
    }
    for (final face in [
      LucideIcons.frown,
      LucideIcons.meh,
      LucideIcons.smile,
      LucideIcons.laugh,
    ]) {
      expect(find.byIcon(face), findsOneWidget);
    }
    // The only card of the round: Bad, OK and Good bring it again at
    // once; Perfect has it due in days.
    expect(find.text('now'), findsNWidgets(3));

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(find.textContaining('cat', findRichText: true), findsOneWidget);
  });

  testWidgets("the web search's button stays where it is while a long card "
      "scrolls, which ends with room for it (the developer's, 19 Dec 2026)", (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(
        front: RichContent({
          'document': {
            'type': 'page',
            'children': [
              for (var line = 1; line <= 60; line++)
                {
                  'type': 'paragraph',
                  'data': {
                    'delta': [
                      {'insert': 'Line $line'},
                    ],
                  },
                },
            ],
          },
        }),
        back: paragraph('cat'),
      ),
    );
    await study(tester, device: const DeviceSettings(assistant: true));
    final button = find.byType(AssistantButton);
    final at = tester.getTopLeft(button);

    for (var i = 0; i < 10; i++) {
      await tester.drag(
        find.textContaining('Line 20', findRichText: true),
        const Offset(0, -600),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
    }
    expect(tester.getTopLeft(button), at);
    expect(
      tester
          .getBottomLeft(find.textContaining('Line 60', findRichText: true))
          .dy,
      lessThanOrEqualTo(tester.getTopLeft(button).dy),
    );
  });

  testWidgets('a card made beside a web page names its web source; a tap '
      "opens the page at the passage (Halkyon's ADR 0047, D3)", (tester) async {
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'launch') {
          opened.add((call.arguments as Map)['url'] as String);
        }
        return true;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        null,
      ),
    );
    final pdfGateway = FakePdfSourceGateway();
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final pdfs = fakePdfSources(pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await assets.dispose();
    });
    final webId = await pdfs.add(
      'japanese',
      PdfSourceContent.web(
        title: 'Learning Go',
        address: 'https://example.org/go/',
      ),
    );
    await cards.create(
      'japanese',
      CardContent(
        front: paragraph('goroutine'),
        back: paragraph('a function run concurrently'),
        web: (
          webId: webId,
          address: 'https://example.org/go/ch10',
          quote: 'A goroutine is a lightweight thread',
        ),
      ),
    );

    await study(tester, pdfGateway: pdfGateway);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learning Go'));
    await tester.pumpAndSettle();

    const link =
        'https://example.org/go/ch10#:~:text=A%20goroutine%20is%20a%20'
        'lightweight%20thread';
    expect(opened, [link]);
  });

  testWidgets('a card an assistant made is marked while studied', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
      origin: agentCardOrigin,
    );

    await study(tester);
    await tester.pumpAndSettle();

    expect(
      find.byTooltip(
        'Made by an assistant. The mark goes once the card is edited.',
      ),
      findsOneWidget,
    );
  });

  testWidgets("the studyset's name, cut short on a phone, shows whole on a "
      'long press', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );

    const long = 'Japanese from the first kana to reading a newspaper';
    await study(tester, width: 360, title: long);
    await tester.longPress(find.text(long));
    await tester.pumpAndSettle();

    // Its tooltip, which screen readers skip, as they read the whole name.
    expect(find.text(long), findsNWidgets(2));
  });

  testWidgets('the switch to the back first turns the card on screen at '
      'once, without a spinner, its icon turning from a question on its '
      'cards to a check, never highlighted (17 Nov 2026)', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await cards.create(
      'japanese',
      CardContent(front: paragraph('犬'), back: paragraph('dog')),
    );
    await study(tester, width: 412);
    final toggle = find.ancestor(
      of: find.byType(FlashcardSidesIcon),
      matching: find.byType(IconButton),
    );
    bool backFirst() => tester
        .widget<FlashcardSidesIcon>(find.byType(FlashcardSidesIcon))
        .backFirst;

    expect(find.byTooltip('Show the back of cards first'), findsOneWidget);
    expect(backFirst(), isFalse);
    expect(find.textContaining('猫', findRichText: true), findsOneWidget);
    await tester.tap(toggle);
    for (var frame = 0; frame < 15; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(AppLoadingIndicator), findsNothing);
    }

    // The same card, its back asked.
    expect(find.textContaining('cat', findRichText: true), findsOneWidget);
    expect(find.textContaining('猫', findRichText: true), findsNothing);
    expect(find.textContaining('dog', findRichText: true), findsNothing);
    expect(backFirst(), isTrue);
    expect(
      find.byTooltip('Showing the back of cards first: tap to revert'),
      findsOneWidget,
    );
    final button = tester.widget<IconButton>(toggle);
    expect(button.isSelected, isNull);
    expect(button.style, isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('a tap on the card shows the answer, and another hides it', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);

    await tester.tap(find.byType(StudyCardSurface));
    await tester.pumpAndSettle();
    expect(find.textContaining('cat', findRichText: true), findsOneWidget);

    await tester.tap(find.byType(StudyCardSurface));
    await tester.pumpAndSettle();
    expect(find.textContaining('cat', findRichText: true), findsNothing);
  });

  testWidgets('on a keyboard Space turns the card and 1 to 4 rate it, Bad to '
      "Perfect, as Anki's keys do (the developer's, 27 Nov 2026)", (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await cards.create(
      'japanese',
      CardContent(front: paragraph('犬'), back: paragraph('dog')),
    );
    await study(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.textContaining('cat', findRichText: true), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.textContaining('cat', findRichText: true), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pumpAndSettle();
    expect(find.textContaining('犬', findRichText: true), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad4);
    await tester.pumpAndSettle();
    expect(find.text('Session complete'), findsOneWidget);
  });

  testWidgets('under the pointer a rating and Show answer name their keys, '
      "as Vaia's do (the developer's, 1 Dec 2026)", (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);

    await mouse.moveTo(tester.getCenter(find.text('Bad')));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Shortcut: [1]'), findsOneWidget);

    await mouse.moveTo(tester.getCenter(find.text('Perfect')));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Shortcut: [4]'), findsOneWidget);

    await mouse.moveTo(tester.getCenter(find.text('Show answer')));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Shortcut: [Space]'), findsOneWidget);
  });

  testWidgets("a key's name shows half a second after the pointer comes and "
      "stays half a second after it goes, as Vaia's (the developer's, 3 Dec "
      '2026)', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);

    for (final (button, key) in [
      ('Show answer', 'Shortcut: [Space]'),
      ('Bad', 'Shortcut: [1]'),
    ]) {
      if (button == 'Bad') {
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
      }
      await mouse.moveTo(tester.getCenter(find.text(button)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(key), findsNothing, reason: button);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text(key), findsOneWidget, reason: button);

      await mouse.moveTo(Offset.zero);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(key), findsOneWidget, reason: button);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text(key), findsNothing, reason: button);
    }
  });

  testWidgets('the keys rate nothing while a sheet lies over the session', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);
    await tester.tap(find.byTooltip('Session settings'));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Session complete'), findsNothing);
    expect(find.textContaining('猫', findRichText: true), findsOneWidget);
  });

  testWidgets('the faces are centred in the card, and a tap on their text '
      'shows and hides the answer too', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester, width: 400);
    final card = tester.getRect(find.byType(StudyCardSurface));
    double centreOf(String text) =>
        tester.getCenter(find.text(text, findRichText: true)).dx;

    expect(centreOf('猫'), moreOrLessEquals(card.center.dx, epsilon: 1));

    await tester.tap(find.text('猫', findRichText: true));
    await tester.pumpAndSettle();
    expect(centreOf('cat'), moreOrLessEquals(card.center.dx, epsilon: 1));

    await tester.tap(find.text('cat', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('cat', findRichText: true), findsNothing);
  });

  testWidgets('on a phone, a card swiped right is rated Good, one let go '
      'early springs back', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester, width: 400);
    Rating? rated() => tester
        .widget<PillProgress>(find.byType(PillProgress))
        .pills
        .single
        .rating;
    // Slowly, so that neither is a fling.
    const slowly = Duration(milliseconds: 500);

    await tester.timedDrag(
      find.byType(StudyCardSurface),
      const Offset(40, 0),
      slowly,
    );
    await tester.pumpAndSettle();
    expect(rated(), isNull);

    await tester.timedDrag(
      find.byType(StudyCardSurface),
      const Offset(200, 0),
      slowly,
    );
    await tester.pumpAndSettle();
    expect(rated(), Rating.good);
  });

  testWidgets('locked, the screen takes no taps until unlocked', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);

    await tester.tap(find.byTooltip('Lock screen'));
    await tester.pumpAndSettle();
    expect(find.text('Tap to unlock'), findsNothing);

    // A tap on a rating lands on the lock, which shows the way out for a
    // while.
    await tester.tap(find.text('Perfect'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Tap to unlock'), findsOneWidget);
    expect(find.textContaining('猫', findRichText: true), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Tap to unlock'), findsNothing);

    await tester.tapAt(const Offset(600, 800));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byTooltip('Unlock'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Perfect'));
    await tester.pumpAndSettle();
    expect(find.text('Session complete'), findsOneWidget);
  });

  testWidgets('leaving in the middle of a round asks first', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);

    await tester.tap(find.byTooltip('Close session'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this study session?'), findsOneWidget);

    await tester.tap(find.text('Keep studying'));
    await tester.pumpAndSettle();
    expect(find.textContaining('猫', findRichText: true), findsOneWidget);
  });

  testWidgets('above the card its tags, or a way to add some', (tester) async {
    final verb = await tags.create('verb');
    final id = await cards.create(
      'japanese',
      CardContent(front: paragraph('食べる'), back: paragraph('to eat')),
    );
    await tags.setTagsOf(id, {verb});
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);

    expect(find.widgetWithText(ActionChip, 'verb'), findsOneWidget);
    expect(find.text('Add tags'), findsNothing);

    await tester.tap(find.text('Perfect'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'Add tags'), findsOneWidget);
  });

  testWidgets('the tags made for Jellyfin show above the card unless the '
      'settings hide them, also once a sync brings that', (tester) async {
    final verb = await tags.create('verb');
    final show = await tags.create('あかね噺', fromJellyfin: true);
    final episode = await tags.create('あかね噺 S1 E1', fromJellyfin: true);
    final id = await cards.create(
      'japanese',
      CardContent(front: paragraph('食べる'), back: paragraph('to eat')),
    );
    await tags.setTagsOf(id, {verb, show, episode});
    await study(tester);

    expect(find.widgetWithText(ActionChip, 'verb'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'あかね噺'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'あかね噺 S1 E1'), findsOneWidget);

    // Switched on on another device.
    settingsGateway.receiveRemoteRow(
      'settings-remote',
      encodeSettingsPayload(const PersonSettings(hideJellyfinTags: true)),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ActionChip, 'verb'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'あかね噺'), findsNothing);
    expect(find.widgetWithText(ActionChip, 'あかね噺 S1 E1'), findsNothing);
  });

  testWidgets('deleting a card from its menu asks, then goes on with the '
      'next; the card waits for the session to end, and Undo above brings '
      'it back', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await cards.create(
      'japanese',
      CardContent(front: paragraph('犬'), back: paragraph('dog')),
    );
    await study(tester);

    await tester.tap(find.byTooltip('Card options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Flashcard deleted'), findsOneWidget);
    expect(find.textContaining('犬', findRichText: true), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Flashcard deleted'), findsNothing);
    expect(await cards.cardsOf('japanese'), hasLength(2));

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('猫', findRichText: true), findsOneWidget);
  });

  testWidgets('hints open from under the question, one at a time; the '
      "explanation comes with the answer, an open book to the hints' light "
      'bulb', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        front: paragraph('食べる'),
        back: paragraph('to eat'),
        hints: [paragraph('a verb'), paragraph('ichidan')],
        explanation: paragraph('食 is food'),
      ),
    );
    await study(tester);
    expect(find.text('Explanation'), findsNothing);

    await tester.tap(find.text('Hints'));
    await tester.pumpAndSettle();
    // The count in a grey badge of its own, not read as the hint's place.
    expect(find.text('Hints'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(hintsCountKey),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.textContaining('a verb', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip('Next hint'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ichidan', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithIcon(OutlinedButton, LucideIcons.lightbulb),
      findsOneWidget,
    );
    expect(
      find.widgetWithIcon(OutlinedButton, LucideIcons.bookOpen),
      findsOneWidget,
    );
    await tester.tap(find.text('Explanation'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('食 is food', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets("a hint's readings show over its sentence until the "
      "sheet's toggle hides them, which the device keeps; those no one "
      'reviewed say so, and hints without readings have no toggle; each '
      "hint copies its text, without its readings (the developer's, 16 Nov "
      '2026)', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final word = DictionaryWord.fromEntry(
      ref: (source: 'jmdict', id: '1358280'),
      headword: '食べる',
      reading: 'たべる',
      labels: const [],
      entry:
          '{"senses":[{"glosses":["to eat"],"examples":['
          '{"text":"食べ","ja":"果物を食べた。","en":"I ate fruit.",'
          '"ruby":[[0,2,"くだもの"],[3,4,"た"]],"rubyUnreviewed":true}]}]}',
    );
    await cards.create(
      'japanese',
      CardContent(
        front: paragraph('食べる'),
        back: paragraph('to eat'),
        hints: [...word.card.hints, paragraph('a verb')],
      ),
    );
    final store = MemoryDeviceSettingsStore();
    await study(tester, deviceSettings: store);

    await tester.tap(find.text('Hints'));
    await tester.pumpAndSettle();
    RubyText ruby(String reading) => tester.widget<RubyText>(
      find.byWidgetPredicate(
        (widget) => widget is RubyText && widget.reading == reading,
      ),
    );
    expect(ruby('くだもの').hidden, isFalse);
    expect(ruby('た').hidden, isFalse);
    expect(
      find.text('Some readings were made automatically and not reviewed.'),
      findsOneWidget,
    );

    // Japanese readings: furigana's own icon (17 Nov 2026).
    final toggle = find.ancestor(
      of: find.byWidgetPredicate(
        (widget) =>
            widget is HalkyonIcon && widget.icon == HalkyonIcons.furigana,
      ),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
    expect(find.byTooltip('Furigana'), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(toggle).isSelected, isFalse);
    expect(ruby('くだもの').hidden, isTrue);
    expect(
      find.text('Some readings were made automatically and not reviewed.'),
      findsNothing,
    );
    expect(store.writes.last.hintReadings, isFalse);

    await tester.tap(find.byTooltip('Copy hint'));
    await tester.pump();
    expect(copied, '果物を食べた。\nI ate fruit.', reason: 'its lines, no readings');
    expect(find.text('Hint copied.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.tap(find.byTooltip('Next hint'));
    await tester.pumpAndSettle();
    expect(toggle, findsNothing);
    await tester.tap(find.byTooltip('Copy hint'));
    await tester.pump();
    expect(copied, 'a verb');
  });

  testWidgets('with tags chosen and reviews due beyond them, asks before '
      'learning new cards; reviewing first studies those', (tester) async {
    final verb = await tags.create('verb');
    final taberu = await cards.create(
      'japanese',
      CardContent(front: paragraph('食べる'), back: paragraph('to eat')),
    );
    await tags.setTagsOf(taberu, {verb});
    final neko = await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    final reviewGateway = FakeReviewGateway();
    final reviews = ReviewRepository(reviewGateway);
    addTearDown(reviews.dispose);
    await reviews.record(
      cardId: neko,
      rating: Rating.good,
      reviewedAt: DateTime.now().toUtc().subtract(const Duration(days: 60)),
      duration: Duration.zero,
    );
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudyTags('japanese', [(id: verb, name: 'verb')]),
    );
    await study(tester, reviews: reviewGateway);
    await tester.pumpAndSettle();

    expect(find.text('You have reviews due'), findsOneWidget);
    await tester.tap(find.text('Review first'));
    await tester.pumpAndSettle();

    expect(find.textContaining('猫', findRichText: true), findsOneWidget);
  });

  testWidgets("past the day's new cards, the round's end offers more of "
      "them (the developer's list of 17 Dec 2026)", (tester) async {
    for (final front in ['猫', '犬']) {
      await cards.create(
        'japanese',
        CardContent(front: paragraph(front), back: paragraph('$front back')),
      );
    }
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudy(each.study.copyWith(newPerDay: 1)),
    );
    await study(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pumpAndSettle();
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text("That's today's limit. Keep going?"), findsOneWidget);

    await tester.tap(find.text('One more round: 1 new card'));
    await tester.pumpAndSettle();
    expect(find.textContaining('犬', findRichText: true), findsOneWidget);
  });

  // The developer's list of 17 Dec 2026: Do Not Disturb while studying.
  group('Quiet while studying', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Session settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('turned on in the session settings, asks for leave, and '
        'keeps the device quiet until turned off', (
      tester,
    ) async {
      await cards.create(
        'japanese',
        CardContent(front: paragraph('猫'), back: paragraph('cat')),
      );
      final pomodoro = FakePomodoroPlatform();
      final store = MemoryDeviceSettingsStore();
      await study(tester, pomodoro: pomodoro, deviceSettings: store);
      await openSettings(tester);

      await tester.tap(find.text('Quiet while studying'));
      await tester.pumpAndSettle();
      expect(pomodoro.askedForQuiet, 1);
      expect(
        find.text(
          "The app may not keep this device quiet. Allow it in the system's "
          'settings.',
        ),
        findsOneWidget,
      );
      expect(pomodoro.quietWhileStudying, isFalse);

      pomodoro.allowsQuiet = true;
      await tester.tap(find.text('Quiet while studying'));
      await tester.pumpAndSettle();
      expect((await store.read()).quietWhileStudying, isTrue);
      expect(pomodoro.quietWhileStudying, isTrue);

      await tester.tap(find.text('Quiet while studying'));
      await tester.pumpAndSettle();
      expect((await store.read()).quietWhileStudying, isFalse);
      expect(pomodoro.quietWhileStudying, isFalse);
    });

    testWidgets('kept on, a session keeps the device quiet from its start '
        'until it is gone', (
      tester,
    ) async {
      final pomodoro = FakePomodoroPlatform()..allowsQuiet = true;
      await study(
        tester,
        pomodoro: pomodoro,
        device: const DeviceSettings(quietWhileStudying: true),
      );
      await tester.pump();
      expect(pomodoro.quietWhileStudying, isTrue);

      // The session gone, what was before comes back.
      await tester.pumpWidget(const SizedBox());
      expect(pomodoro.quietWhileStudying, isFalse);
    });

    testWidgets('where no app may turn Focus on, it says so instead', (
      tester,
    ) async {
      final pomodoro = FakePomodoroPlatform()..canKeepQuiet = false;
      await study(tester, pomodoro: pomodoro);
      await openSettings(tester);

      expect(
        find.text(
          "Apps can't turn on Do Not Disturb or Focus here: turn it on "
          'yourself before you start.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Quiet while studying'));
      await tester.pumpAndSettle();
      expect(pomodoro.askedForQuiet, 0);
    });
  });

  testWidgets('says when there is nothing to study', (tester) async {
    await study(tester);

    expect(find.text('Nothing to study right now'), findsOneWidget);
    expect(find.byType(FlashcardSidesIcon), findsNothing);
  });

  testWidgets('rating the last card ends the round, with how it went', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: paragraph('cat')),
    );
    await study(tester);

    // Rated straight away: whoever knows it needn't look.
    await tester.tap(find.text('Perfect'));
    await tester.pumpAndSettle();

    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('1 / 1 reviewed'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Continue learning'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Done'), findsOneWidget);
    expect(
      find.byType(FlashcardSidesIcon),
      findsNothing,
      reason: 'no card left to turn (27 Nov 2026)',
    );
  });

  testWidgets('a multiple-choice card is checked, then rated', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.multipleChoice,
        front: paragraph('Capital of Japan?'),
        back: RichContent.empty(),
        answers: [
          CardAnswer(content: paragraph('Tokyo'), correct: true),
          CardAnswer(content: paragraph('Kyoto')),
        ],
      ),
    );
    await study(tester);
    Finder check() => find.widgetWithText(FilledButton, 'Check');
    expect(tester.widget<FilledButton>(check()).onPressed, isNull);

    // The option takes the tap: its text ignores pointers.
    await tester.tap(
      find.ancestor(
        of: find.textContaining('Kyoto', findRichText: true),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pump();
    await tester.tap(check());
    await tester.pumpAndSettle();

    expect(find.byIcon(LucideIcons.circleX), findsOneWidget);
    expect(find.byIcon(LucideIcons.circleCheck), findsOneWidget);
    expect(find.text('Bad'), findsOneWidget);
  });

  testWidgets('a matching card places its items by tapping, then is checked', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.matching,
        front: RichContent.empty(),
        back: RichContent.empty(),
        matching: const Matching(
          targets: ['mammal', 'bird'],
          items: [
            MatchingItem(text: 'cat', target: 0),
            MatchingItem(text: 'crow', target: 1),
          ],
        ),
      ),
    );
    await study(tester);

    await tester.tap(find.text('cat'));
    await tester.pump();
    await tester.tap(find.text('mammal'));
    await tester.pump();
    await tester.tap(find.text('crow'));
    await tester.pump();
    await tester.tap(find.text('mammal'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Check'));
    await tester.pumpAndSettle();

    // The crow is no mammal.
    expect(find.text('Perfect'), findsOneWidget);
    final crow = tester.widget<Container>(
      find
          .ancestor(of: find.text('crow'), matching: find.byType(Container))
          .first,
    );
    final colors = Theme.of(tester.element(find.text('crow'))).colorScheme;
    expect(
      ((crow.decoration! as BoxDecoration).border! as Border).top.color,
      colors.error,
    );
  });

  group("the session's settings (the developer's, 27 Nov 2026)", () {
    Future<void> openSettings(WidgetTester tester) async {
      await study(tester);
      await tester.tap(find.byTooltip('Session settings'));
      await tester.pumpAndSettle();
    }

    Finder group<T>() => find.byType(SegmentedButton<T>);

    Future<void> word(String front, String reading) => cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph(front),
        back: RichContent.empty(),
        reading: reading,
        meanings: const ['meaning'],
      ),
    );

    testWidgets('choose the learn mode in a group of two under one (?), and '
        'leave out what this session holds nothing for: no words, no '
        'characters; no learning paths or new cards a day, which are '
        "Settings' and the studyset's", (tester) async {
      await cards.create(
        'japanese',
        CardContent(front: paragraph('猫'), back: paragraph('cat')),
      );
      await openSettings(tester);

      final mode = group<LearnMode>();
      expect(mode, findsOneWidget);
      expect(
        find.descendant(of: mode, matching: find.text('Spaced repetition')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: mode, matching: find.text('Cram')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SheetScaffold),
          matching: find.byType(HelpButton),
        ),
        findsOneWidget,
        reason: 'the one beside Learn mode',
      );
      await tester.tap(find.descendant(of: mode, matching: find.text('Cram')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SegmentedButton<LearnMode>>(mode).selected,
        {LearnMode.cram},
      );

      for (final gone in [
        'Vocabulary',
        'Characters',
        'Limit new cards per day',
        'Learning paths',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
    });

    testWidgets("a session with words asks how they're quizzed in a group of "
        'two, either or neither; words of kanji have Characters too', (
      tester,
    ) async {
      await word('食べる', 'たべる');
      await openSettings(tester);

      final quiz = group<VocabularyQuiz>();
      await tester.ensureVisible(quiz);
      await tester.pumpAndSettle();
      Set<VocabularyQuiz> chosen() =>
          tester.widget<SegmentedButton<VocabularyQuiz>>(quiz).selected;
      expect(chosen(), isEmpty);
      await tester.tap(
        find.descendant(of: quiz, matching: find.text('Multiple choice')),
      );
      await tester.pumpAndSettle();
      expect(chosen(), {VocabularyQuiz.multipleChoice});
      await tester.tap(
        find.descendant(of: quiz, matching: find.text('Type the reading')),
      );
      await tester.pumpAndSettle();
      expect(chosen(), {VocabularyQuiz.typeReading});
      await tester.tap(
        find.descendant(of: quiz, matching: find.text('Type the reading')),
      );
      await tester.pumpAndSettle();
      expect(chosen(), isEmpty);

      expect(find.text('Characters'), findsOneWidget);
    });

    testWidgets('words of an alphabet have no Characters', (tester) async {
      await word('Haus', 'haus');
      await openSettings(tester);

      expect(find.text('Vocabulary'), findsOneWidget);
      expect(find.text('Characters'), findsNothing);
    });
  });

  testWidgets('a word shows its reading and meanings with the answer', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('食べる'),
        back: RichContent.empty(),
        reading: 'たべる',
        meanings: const ['to eat'],
      ),
    );
    await study(tester);
    expect(find.text('たべる'), findsNothing);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(find.text('たべる'), findsOneWidget);
    expect(find.text('to eat'), findsOneWidget);
  });

  testWidgets('a character shows large, and with the answer its meanings '
      'and its on and kun readings', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.character,
        front: paragraph('食'),
        back: RichContent.empty(),
        meanings: const ['eat', 'food'],
        onReadings: const ['ショク', 'ジキ'],
        kunReadings: const ['た.べる'],
      ),
    );
    await study(tester);
    expect(find.text('食'), findsOneWidget);
    expect(find.text('eat, food'), findsNothing);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(find.text('eat, food'), findsOneWidget);
    expect(find.textContaining('ショク、ジキ', findRichText: true), findsOneWidget);
    expect(find.textContaining('た.べる', findRichText: true), findsOneWidget);
  });

  testWidgets('with the answer, a character shows how it is written: its '
      'strokes played in order', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.character,
        front: paragraph('食'),
        back: RichContent.empty(),
        meanings: const ['eat'],
      ),
    );
    await study(tester, strokes: await loadedStrokes(tester, ['食']));
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stroke order'));
    await tester.pumpAndSettle();

    expect(find.byType(StrokeOrderView), findsOneWidget);
    expect(find.text('9 strokes'), findsOneWidget);
    await tester.tap(find.text('Play again'));
    await tester.pumpAndSettle();
  });

  testWidgets("with the answer, a character shows the studyset's words "
      'written with it, each opening its card', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.character,
        front: paragraph('食'),
        back: RichContent.empty(),
        meanings: const ['eat'],
      ),
    );
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('食べる'),
        back: RichContent.empty(),
        reading: 'たべる',
        meanings: const ['to eat'],
      ),
    );
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('猫'),
        back: RichContent.empty(),
        reading: 'ねこ',
        meanings: const ['cat'],
      ),
    );
    await study(tester);
    expect(find.text('Words with it'), findsNothing);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(find.text('Words with it'), findsOneWidget);
    final word = find.textContaining('食べる  たべる', findRichText: true);
    expect(word, findsOneWidget);
    expect(find.textContaining('猫', findRichText: true), findsNothing);

    await tester.tap(word);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(CardComposerScreen), findsOneWidget);
    expect(find.text('たべる'), findsOneWidget);
  });

  group('Writing by hand', () {
    late FakeReviewGateway reviews;

    /// Studies 十 by hand, its strokes read.
    Future<CharacterStrokes> writeJuu(WidgetTester tester) async {
      reviews = FakeReviewGateway();
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.character,
          front: paragraph('十'),
          back: RichContent.empty(),
          meanings: const ['ten'],
          onReadings: const ['ジュウ'],
        ),
      );
      final settings = SettingsRepository(settingsGateway);
      addTearDown(settings.dispose);
      await settings.update(
        (each) => each.withStudy(const StudyOptions(writeByHand: true)),
      );
      final strokes = await loadedStrokes(tester, ['十']);
      await study(tester, strokes: strokes, reviews: reviews);
      await tester.pumpAndSettle();
      return strokes.read('十')!;
    }

    /// Writes [points], in KanjiVG's square, on the square to write in.
    Future<void> write(WidgetTester tester, List<StrokePoint> points) async {
      final square = tester.getRect(find.byType(WritingCanvas));
      Offset on(StrokePoint point) =>
          square.topLeft +
          Offset(point.x, point.y) * (square.width / CharacterStrokes.box);
      final gesture = await tester.startGesture(on(points.first));
      for (final point in points.skip(1)) {
        await gesture.moveTo(on(point));
      }
      await gesture.up();
      await tester.pump();
    }

    testWidgets('a character is written stroke by stroke from its meaning '
        'and readings; written without a mistake, Good is suggested', (
      tester,
    ) async {
      final strokes = (await writeJuu(tester)).polylines();
      expect(find.text('ten'), findsOneWidget);
      expect(find.text('On  ジュウ'), findsOneWidget);
      expect(find.byType(RatingRow), findsNothing);

      await write(tester, strokes[0]);
      await write(tester, strokes[1]);
      await tester.pumpAndSettle();

      expect(find.text('No mistakes'), findsOneWidget);
      expect(find.text('Good suggested'), findsOneWidget);
      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();
      expect(reviews.rows.single.mode, 'write');
    });

    testWidgets('a stroke out of order is a mistake, and says so; with one, '
        'OK is suggested', (tester) async {
      final strokes = (await writeJuu(tester)).polylines();

      await write(tester, strokes[1]);
      expect(find.text('Not yet: that stroke comes later.'), findsOneWidget);
      await write(tester, strokes[0]);
      await write(tester, strokes[1]);
      await tester.pumpAndSettle();

      expect(find.text('1 mistake'), findsOneWidget);
      expect(find.text('OK suggested'), findsOneWidget);
    });

    testWidgets("a word is written character by character; one there's no "
        'stroke order for is written for the person', (tester) async {
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.vocabulary,
          front: paragraph('十😀十'),
          back: RichContent.empty(),
          reading: 'じゅう',
          meanings: const ['tens'],
        ),
      );
      final settings = SettingsRepository(settingsGateway);
      addTearDown(settings.dispose);
      await settings.update(
        (each) => each.withStudy(const StudyOptions(writeByHand: true)),
      );
      final strokes = await loadedStrokes(tester, ['十', '😀']);
      await study(tester, strokes: strokes);
      await tester.pumpAndSettle();
      final lines = strokes.read('十')!.polylines();

      expect(find.text('じゅう'), findsOneWidget);
      await write(tester, lines[0]);
      await write(tester, lines[1]);
      // The first written, the second filled in, the third to write.
      expect(find.text('十'), findsOneWidget);
      expect(find.text('😀'), findsOneWidget);
      expect(find.byType(RatingRow), findsNothing);
      await write(tester, lines[0]);
      await write(tester, lines[1]);
      await tester.pumpAndSettle();

      expect(find.text('Good suggested'), findsOneWidget);
    });

    testWidgets('Show it gives the character away, and suggests Bad', (
      tester,
    ) async {
      await writeJuu(tester);

      await tester.tap(find.text('Show it'));
      await tester.pumpAndSettle();

      expect(find.text('Bad suggested'), findsOneWidget);
      expect(find.byType(RatingRow), findsOneWidget);
    });
  });

  testWidgets("a character KanjiVG doesn't draw says it has no stroke "
      'order', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.character,
        // A Han character of Unicode's Extension B, which KanjiVG lacks.
        front: paragraph('𠀀'),
        back: RichContent.empty(),
        meanings: const ['breath'],
      ),
    );
    await study(tester, strokes: await loadedStrokes(tester, ['𠀀']));
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stroke order'));
    await tester.pumpAndSettle();

    expect(
      find.text("There's no stroke order for this character."),
      findsOneWidget,
    );
  });

  testWidgets('a word with senses shows them numbered with their grammar; '
      'one usually written in kana shows its reading from the start', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('蛙'),
        back: RichContent.empty(),
        reading: 'かえる',
        senses: const [
          VocabularySense(glosses: ['frog'], pos: ['n'], misc: ['uk']),
          VocabularySense(glosses: ['rain frog'], label: 'zoology'),
        ],
      ),
    );
    await study(tester);
    expect(find.text('かえる'), findsOneWidget);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('1.'), findsOneWidget);
    expect(find.textContaining('frog', findRichText: true), findsWidgets);
    expect(
      find.textContaining('(zoology) rain frog', findRichText: true),
      findsOneWidget,
    );
    expect(find.byTooltip('usually written using kana alone'), findsOneWidget);
  });

  testWidgets('with vocabulary quizzed, a word asks its meaning among '
      'others to choose', (tester) async {
    for (final (expression, meaning) in [
      ('食べる', 'to eat'),
      ('飲む', 'to drink'),
      ('見る', 'to see'),
    ]) {
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.vocabulary,
          front: paragraph(expression),
          back: RichContent.empty(),
          meanings: [meaning],
        ),
      );
    }
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudy(const StudyOptions(quizVocabulary: true)),
    );
    await study(tester);

    expect(find.text('Select the correct answer'), findsOneWidget);
    expect(find.textContaining('to drink', findRichText: true), findsOneWidget);
  });

  testWidgets('typing the reading: romaji turn into kana, Check says whether '
      'it was right, then the meanings and the ratings; a word in kana '
      'flips', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('食べる'),
        back: RichContent.empty(),
        reading: 'たべる',
        meanings: const ['to eat'],
      ),
    );
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudy(const StudyOptions(typeReadings: true)),
    );
    await study(tester);

    expect(find.text('Show answer'), findsNothing);
    await tester.enterText(find.byType(TextField), 'tabemasu');
    await tester.pump();
    expect(find.text('たべます'), findsOneWidget);
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();

    expect(find.text('You typed たべます'), findsOneWidget);
    // The reading above the word, and the meaning, once checked.
    expect(find.text('たべる'), findsOneWidget);
    expect(find.text('to eat'), findsOneWidget);
    expect(find.byType(RatingRow), findsOneWidget);
  });

  testWidgets("a Chinese word's pinyin is typed: tone numbers turn into "
      'marks, and the tones count', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('学习'),
        back: RichContent.empty(),
        reading: 'xué xí',
        meanings: const ['to learn'],
      ),
    );
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudy(const StudyOptions(typeReadings: true)),
    );
    await study(tester, frontLanguage: 'zh-Hans');

    expect(find.text('The pinyin, with tone numbers or marks'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'xue2xi2');
    await tester.pump();
    expect(find.text('xuéxí'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Right'), findsOneWidget);
  });

  testWidgets('typing readings, a Japanese word read in romaji flips as '
      "before: they aren't pinyin", (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('東京'),
        back: RichContent.empty(),
        reading: 'Tōkyō',
        meanings: const ['Tokyo'],
      ),
    );
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudy(const StudyOptions(typeReadings: true)),
    );
    await study(tester, frontLanguage: 'ja');

    expect(find.byType(TextField), findsNothing);
    expect(find.text('Show answer'), findsOneWidget);
  });

  testWidgets('a reading typed right says so', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('東京'),
        back: RichContent.empty(),
        reading: 'とうきょう',
        meanings: const ['Tokyo'],
      ),
    );
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudy(const StudyOptions(typeReadings: true)),
    );
    await study(tester);

    await tester.enterText(find.byType(TextField), 'トウキョウ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Right'), findsOneWidget);
  });

  testWidgets('typing readings, a word written in kana flips as before', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('テレビ'),
        back: RichContent.empty(),
        meanings: const ['television'],
      ),
    );
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    await settings.update(
      (each) => each.withStudy(const StudyOptions(typeReadings: true)),
    );
    await study(tester);

    expect(find.byType(TextField), findsNothing);
    expect(find.text('Show answer'), findsOneWidget);
  });

  testWidgets('the session settings narrow the cards studied to the tags '
      'chosen', (tester) async {
    final verb = await tags.create('verb');
    for (final (front, tagged) in [('食べる', true), ('猫', false)]) {
      final id = await cards.create(
        'japanese',
        CardContent(front: paragraph(front), back: paragraph('')),
      );
      if (tagged) {
        await tags.setTagsOf(id, {verb});
      }
    }
    await study(tester);
    int pills() =>
        tester.widget<PillProgress>(find.byType(PillProgress)).pills.length;
    expect(pills(), 2);

    await tester.tap(find.byTooltip('Session settings'));
    await tester.pumpAndSettle();
    final filter = find.widgetWithText(ActionChip, 'Filter by tags');
    await tester.ensureVisible(filter);
    await tester.pumpAndSettle();
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'verb'));
    await tester.pump();
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();
    // Chosen, it shows in the settings, to unchoose.
    expect(find.widgetWithText(FilterChip, 'verb'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // A round is under way: saving starts it anew.
    expect(find.text('Heads up!'), findsOneWidget);
    await tester.tap(find.text('Apply changes'));
    await tester.pumpAndSettle();

    expect(pills(), 1);
    expect(find.textContaining('食べる', findRichText: true), findsOneWidget);
  });

  testWidgets('a map question is answered by tapping a region, then '
      'checked', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.multipleChoice,
        front: paragraph('Where is Tokyo?'),
        back: RichContent.empty(),
        answers: [
          CardAnswer(
            content: RichContent.plain('Tokyo'),
            correct: true,
            region: 'JP-13',
          ),
        ],
        map: 'japan',
      ),
    );
    await study(tester, maps: await loadedMaps(tester));
    await tester.pumpAndSettle();
    Finder check() => find.widgetWithText(FilledButton, 'Check');
    expect(tester.widget<FilledButton>(check()).onPressed, isNull);

    expect(find.text('Tap a region to answer'), findsOneWidget);
    tester.widget<RegionMap>(find.byType(RegionMap)).onRegionTapped!('JP-27');
    await tester.pump();
    expect(find.text('Selected: Ōsaka (大阪府)'), findsOneWidget);
    await tester.tap(check());
    await tester.pumpAndSettle();

    expect(
      find.text('You picked Ōsaka (大阪府) · Answer: Tokyo (東京都)'),
      findsOneWidget,
    );
    expect(find.text('Perfect'), findsOneWidget);
  });

  testWidgets("a map opens on the layer the session's map questions share, "
      "and a prefecture's question opens Japan at a tap", (tester) async {
    for (final (question, region, name) in [
      ('Where is Tokyo?', 'JP-13', 'Tokyo'),
      ('Where is Osaka?', 'JP-27', 'Ōsaka'),
    ]) {
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.multipleChoice,
          front: paragraph(question),
          back: RichContent.empty(),
          answers: [
            CardAnswer(
              content: RichContent.plain(name),
              correct: true,
              region: region,
            ),
          ],
          map: 'japan',
        ),
      );
    }
    await study(tester, maps: await loadedMaps(tester));
    await tester.pumpAndSettle();

    final map = tester.widget<RegionMap>(find.byType(RegionMap));
    expect(map.around, {'JP-13', 'JP-27'});
    expect(map.countryTaps, CountryTaps.open);
    expect(find.widgetWithText(TextButton, 'East Asia'), findsOneWidget);
  });
}
