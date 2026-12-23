import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/testing.dart' show FakeSpeechInput;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/web_search.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/search_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/widget/settings_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/rating_row.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/memory_device_settings_store.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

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
  late List<Uri> searched;
  late List<String> onDevice;
  late bool opens;
  late bool deviceAnswers;
  late FakeStudysetGateway studysets;
  late FakeCardGateway cards;
  late MemoryDeviceSettingsStore store;
  late FakeSpeechInput speech;

  setUp(() {
    speech = FakeSpeechInput();
    searched = [];
    onDevice = [];
    opens = true;
    deviceAnswers = true;
    cards = FakeCardGateway();
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(title: 'Japanese', description: RichContent.empty()),
        ),
      );
  });

  /// Shows the app at [location] on a phone, searching from the app turned
  /// [on] or off, with the search engine [engine] (the platform's without).
  Future<void> showApp(
    WidgetTester tester, {
    bool on = true,
    String location = RoutePaths.home,
    String? engine,
    String? customUrl,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final initial = DeviceSettings(
      assistant: on,
      searchEngine: engine,
      customSearchUrl: customUrl,
    );
    store = MemoryDeviceSettingsStore(initial);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cards,
        webSearch: WebSearch(
          open: (url) async {
            searched.add(url);
            return opens;
          },
          deviceSearch: (query) async {
            onDevice.add(query);
            return deviceAnswers;
          },
        ),
        deviceSettings: initial,
        deviceSettingsStore: store,
        speech: speech,
      ),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// What the one web search looked for, on Brave Search.
  String searchedFor() => searched.single.queryParameters['q']!;

  /// Unfolds the floating button.
  Future<void> unfold(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Search the web'));
    await tester.pumpAndSettle();
  }

  /// Types [question] into the field and searches for it, with the field's
  /// own button: the Library's search is called Search too.
  Future<void> send(WidgetTester tester, String question) async {
    // Home's, like every other, starts folded into its button.
    if (find.byType(AssistantField).evaluate().isEmpty) {
      await unfold(tester);
    }
    await tester.enterText(find.byType(TextField).last, question);
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(AssistantField),
        matching: find.byTooltip('Search'),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Searching the web', () {
    test("puts the question into the engine's address", () {
      expect(
        WebSearch.urlFor('は vs が', SearchEngine.brave).toString(),
        'https://search.brave.com/search?q=%E3%81%AF+vs+%E3%81%8C',
      );
      expect(WebSearch.urlFor('x', SearchEngine.ecosia).host, 'www.ecosia.org');
    });

    test("a custom address takes the question where %s is; one that won't "
        'do falls back to Brave Search', () {
      expect(
        WebSearch.urlFor(
          'kanji',
          SearchEngine.custom,
          customUrl: 'https://search.example.org/?s=%s&lang=de',
        ).toString(),
        'https://search.example.org/?s=kanji&lang=de',
      );
      expect(
        WebSearch.urlFor(
          'kanji',
          SearchEngine.custom,
          customUrl: 'ftp://nowhere',
        ).host,
        'search.brave.com',
      );
      expect(SearchEngine.validTemplate('https://a.example/?q=%s'), isTrue);
      expect(SearchEngine.validTemplate('https://a.example/'), isFalse);
      expect(SearchEngine.validTemplate('javascript:%s'), isFalse);
    });

    test("the device's own search exists only on Android", () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(SearchEngine.platformDefault, SearchEngine.device);
      expect(SearchEngine.byName('device'), SearchEngine.device);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(SearchEngine.platformDefault, SearchEngine.brave);
      expect(SearchEngine.byName('device'), SearchEngine.brave);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('What goes along', () {
    final card = CardContent(
      type: CardType.vocabulary,
      front: paragraph('火'),
      back: RichContent.empty(),
      reading: 'ひ',
      meanings: const ['fire', 'flame'],
      hints: [paragraph('火曜日は月曜日の次です。')],
      explanation: paragraph('A kanji of the five elements.'),
    );
    final parts = AssistantTopicCard(
      studysetId: 'japanese',
      studysetTitle: 'Japanese',
      cardStudysetId: 'japanese',
      card: card,
    ).parts;

    test('a card offers its front, its back, each hint, its explanation and '
        "the studyset's name", () {
      expect(
        [for (final part in parts) part.kind],
        [
          AssistantPartKind.front,
          AssistantPartKind.back,
          AssistantPartKind.hint,
          AssistantPartKind.explanation,
          AssistantPartKind.studyset,
        ],
      );
      expect(parts[1].text, 'ひ\nfire; flame');
      expect(parts[2].number, 1);
    });

    test('a long part is cut short', () {
      const part = AssistantPart(kind: AssistantPartKind.hint, text: '');
      final long = AssistantPart(
        kind: AssistantPartKind.hint,
        text: 'x' * 2000,
      );

      expect(long.sent.length, AssistantPart.maxLength);
      expect(part.sent, '');
    });

    test('a web search takes the question and the text of each part chosen, '
        "never the studyset's name", () {
      expect(
        searchQuery('Why?', const []),
        'Why?',
      );
      expect(searchQuery('Why?', [parts[2], parts[4]]), 'Why? 火曜日は月曜日の次です。');
    });
  });

  group('Off unless turned on', () {
    testWidgets('no field on Home', (tester) async {
      await showApp(tester, on: false);

      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('no button in the Library, Create studyset as before', (
      tester,
    ) async {
      await showApp(tester, on: false, location: RoutePaths.library);

      expect(find.byTooltip('Search the web'), findsNothing);
      expect(find.byTooltip('Create'), findsOneWidget);
    });

    testWidgets('Settings turns it on, kept for the next start, and chooses '
        'the search engine; no AI assistant to choose, nothing to connect '
        '(ADR 0022)', (tester) async {
      await showApp(tester, on: false, location: RoutePaths.settings);
      final settings = find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Search the web from the app'),
        200,
        scrollable: settings,
      );
      await tester.ensureVisible(find.text('Search the web from the app'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search the web from the app'));
      await tester.pumpAndSettle();
      expect((await store.read()).assistant, isTrue);

      await tester.scrollUntilVisible(
        find.text('Search engine'),
        200,
        scrollable: settings,
      );
      await tester.ensureVisible(find.text('Search engine'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search engine'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ecosia'));
      await tester.pumpAndSettle();

      expect((await store.read()).searchEngine, 'ecosia');
      expect(find.text('Ecosia'), findsOneWidget);
      expect(find.text('AI assistant'), findsNothing);
      expect(find.text('Lumo'), findsNothing);
      expect(find.text('Connect Claude'), findsNothing);
    });
  });

  testWidgets("Home's button unfolds into the field, which searches the web and folds back; "
      'it names no AI assistant and offers none (ADR 0022)', (tester) async {
    // A desktop: a web search opens Brave Search's results.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await showApp(tester);

    expect(find.byType(AssistantField), findsNothing, reason: 'folded');
    await unfold(tester);
    expect(find.text('Search the web…'), findsOneWidget);
    expect(find.byIcon(LucideIcons.sparkles), findsNothing);
    await send(tester, 'は vs が');

    expect(searched.single.host, 'search.brave.com');
    expect(searchedFor(), 'は vs が');
    expect(find.byType(AssistantField), findsNothing, reason: 'folded back');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets("on Android, the device's own search takes it; Brave Search "
      'where nothing on the device answers', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await showApp(tester);

    await send(tester, 'particle は');
    expect(onDevice, ['particle は']);
    expect(searched, isEmpty);

    deviceAnswers = false;
    await send(tester, 'particle が');
    expect(searched.single.host, 'search.brave.com');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a custom engine searches at its own address', (tester) async {
    await showApp(
      tester,
      engine: 'custom',
      customUrl: 'https://search.example.org/?s=%s',
    );

    await send(tester, 'kanji');

    expect(searched.single.toString(), 'https://search.example.org/?s=kanji');
  });

  testWidgets('nothing to send while the field is blank and nothing chosen', (
    tester,
  ) async {
    await showApp(tester);
    await unfold(tester);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    expect(searched, isEmpty);
    expect(onDevice, isEmpty);
    expect(
      find.byTooltip('Search'),
      findsNothing,
      reason: 'the microphone stands in its place (D67)',
    );
    expect(find.byTooltip('Speak your question'), findsOneWidget);
  });

  testWidgets('the microphone writes what is said into the field, in the '
      "app's language, and gives way to the button sending once something "
      'is (D67)', (tester) async {
    await showApp(tester);
    await unfold(tester);

    await tester.tap(find.byTooltip('Speak your question'));
    await tester.pump();
    expect(speech.languages, ['en-US'], reason: "the tests' locale");
    expect(find.byTooltip('Stop listening'), findsOneWidget);
    speech.say('what does');
    await tester.pump();
    speech.say('what does 火 mean');
    await tester.pump();
    expect(find.text('what does 火 mean'), findsOneWidget);

    await tester.tap(find.byTooltip('Stop listening'));
    await tester.pump();
    expect(find.byTooltip('Speak your question'), findsNothing);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(onDevice, ['what does 火 mean']);
  });

  testWidgets('the microphone listens again after a pause until stopped, '
      'each listen going where the cursor stands (D69)', (tester) async {
    await showApp(tester);
    await unfold(tester);
    await tester.tap(find.byTooltip('Speak your question'));
    await tester.pump();
    speech.say('what does 火 mean');
    await tester.pump();
    // The cursor placed at the start before the pause, the next listen's
    // words go there.
    tester.widget<TextField>(find.byType(TextField)).controller!.selection =
        const TextSelection.collapsed(offset: 0);
    speech.finish();
    await tester.pump();
    expect(find.byTooltip('Stop listening'), findsOneWidget, reason: 'on');
    expect(speech.listening, isTrue, reason: 'listening again');
    speech.say('Tell me');
    await tester.pump();
    expect(find.text('Tell me what does 火 mean'), findsOneWidget);

    await tester.tap(find.byTooltip('Stop listening'));
    await tester.pump();
    expect(speech.listening, isFalse);
    expect(find.byTooltip('Search'), findsOneWidget);
  });

  testWidgets('with a voice input app installed, the microphone opens it, '
      'and what it returns goes into the field, once; cancelled, nothing '
      "(Meditate's ADR 0038, D18)", (tester) async {
    speech.app = true;
    await showApp(tester);
    await unfold(tester);

    await tester.tap(find.byTooltip('Speak your question'));
    await tester.pump();
    expect(speech.appOpen, isTrue);
    expect(speech.listening, isFalse, reason: 'nothing else listens');
    expect(speech.prompts, ['Speak your question']);
    speech.cancel();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Speak your question'), findsOneWidget);

    await tester.tap(find.byTooltip('Speak your question'));
    await tester.pump();
    speech.answer('what does 火 mean');
    await tester.pumpAndSettle();
    expect(find.text('what does 火 mean'), findsOneWidget);
    expect(speech.languages, hasLength(2), reason: 'once a tap');
    expect(find.byTooltip('Search'), findsOneWidget);
  });

  testWidgets('says so where no speech recognition is installed, and how '
      'to get one, never stuck listening (GrapheneOS, 4 Nov 2026)', (
    tester,
  ) async {
    speech.hasRecognizer = false;
    await showApp(tester);
    await unfold(tester);
    await tester.tap(find.byTooltip('Speak your question'));
    await tester.pump();
    expect(
      find.textContaining('no speech recognition installed'),
      findsOneWidget,
    );
    expect(find.byTooltip('Stop listening'), findsNothing);
    expect(find.byTooltip('Speak your question'), findsOneWidget);
  });

  testWidgets("says so where the device can't listen, and shows no "
      'microphone where nothing recognises speech (D67)', (tester) async {
    speech.listens = false;
    await showApp(tester);
    await unfold(tester);
    await tester.tap(find.byTooltip('Speak your question'));
    await tester.pump();
    expect(find.textContaining("This device can't listen now"), findsOneWidget);
    expect(find.byTooltip('Speak your question'), findsOneWidget);

    speech.supported = false;
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.byTooltip('Speak your question'), findsNothing);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(LucideIcons.search),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets("says so when the search can't be opened", (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    opens = false;
    await showApp(tester);

    await send(tester, 'Hello?');

    expect(find.text("The search couldn't be opened."), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets("the Library's button is shaped as Create studyset beside "
      "it, Material 3's rounded square, with the ring around it", (
    tester,
  ) async {
    await showApp(tester, location: RoutePaths.library);

    final button = find.byTooltip('Search the web');
    final shape = tester
        .widget<Material>(
          find.descendant(of: button, matching: find.byType(Material)).first,
        )
        .shape;
    expect(
      shape,
      const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    );
    expect(
      tester.getSize(button),
      tester.getSize(find.byTooltip('Create')),
    );
  });

  testWidgets("the Library's button sits at the lower left, Create studyset "
      'at the lower right, unfolds into the field, and folds back once '
      'sent', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await showApp(tester, location: RoutePaths.library);
    final button = tester.getCenter(find.byTooltip('Search the web'));
    final create = tester.getCenter(find.byTooltip('Create'));
    expect(button.dx, lessThan(tester.view.physicalSize.width / 4));
    expect(create.dx, greaterThan(tester.view.physicalSize.width * 3 / 4));
    expect(button.dy, closeTo(create.dy, 8));

    await unfold(tester);
    expect(find.byTooltip('Create'), findsNothing);
    await send(tester, 'spaced repetition');

    expect(searchedFor(), 'spaced repetition');
    expect(find.byTooltip('Search the web'), findsOneWidget);
    expect(find.byTooltip('Create'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final (where, location) in [
    ('Home', RoutePaths.home),
    ('the Library', RoutePaths.library),
    ('a studyset', RoutePaths.studyset('japanese')),
  ]) {
    testWidgets('unfolded on $where, the field spans the width between the '
        "screen's margins, as wide on the right as on the left (the "
        "developer's review of 3 Nov 2026)", (tester) async {
      await showApp(tester, location: location);
      await unfold(tester);
      final field = tester.getRect(find.byType(AssistantField));
      expect(field.left, closeTo(16, 0.01));
      expect(field.right, closeTo(400 - 16, 0.01));
    });
  }

  testWidgets('on a studyset with a licence, the folded button keeps clear '
      'of its line; unfolded, the field takes its usual place over it rather '
      "than squeezing in above it (the developer's review of 3 Nov 2026)", (
    tester,
  ) async {
    studysets.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(
        StudysetContent(
          title: 'Japanese',
          description: RichContent.empty(),
          license: 'CC-BY-SA-4.0',
          licenseHolder: 'Tae Kim',
          licenseYear: 2026,
        ),
      ),
    );
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    final licence = find.textContaining('Tae Kim', findRichText: true);
    final line = tester.getRect(licence);
    expect(
      tester.getRect(find.byTooltip('Search the web')).bottom,
      lessThan(line.top),
      reason: 'folded, clear of the line',
    );

    await unfold(tester);
    final field = tester.getRect(find.byType(AssistantField));
    expect(field.bottom, greaterThan(tester.getRect(licence).top));
  });

  testWidgets("a studyset's name is never offered to go into a web search", (
    tester,
  ) async {
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    // At the lower left, in one row with the studyset's bar (decided
    // 2026-11-01): before Add material, centred on the same line.
    final button = tester.getRect(find.byTooltip('Search the web'));
    final add = tester.getRect(find.byTooltip('Add material'));
    expect(button.left, lessThan(24));
    expect(button.right, lessThan(add.left));
    expect(button.center.dy, closeTo(add.center.dy, 1));

    await unfold(tester);
    expect(find.text('Studyset: Japanese'), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('in a session, the button stands at the lower left, above '
      'Check, covering nothing that answers the card', (tester) async {
    final repository = CardRepository(cards);
    addTearDown(repository.dispose);
    await repository.create(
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
    await showApp(tester, location: RoutePaths.study('japanese'));

    final button = tester.getRect(find.byTooltip('Search the web'));
    final check = tester.getRect(find.widgetWithText(FilledButton, 'Check'));
    expect(button.center.dx, lessThan(tester.view.physicalSize.width / 4));
    expect(button.bottom, lessThan(check.top));
  });

  testWidgets('unfolded in a session, the field is as wide as on every other '
      "screen, along the card's edges rather than 8 in from them (the "
      "developer's review, 20 Nov 2026)", (tester) async {
    final repository = CardRepository(cards);
    addTearDown(repository.dispose);
    await repository.create(
      'japanese',
      CardContent(front: paragraph('ひ'), back: paragraph('hi')),
    );
    await showApp(tester, location: RoutePaths.study('japanese'));

    await unfold(tester);
    final field = tester.getRect(find.byType(AssistantField));
    expect(field.left, closeTo(16, 0.01));
    expect(field.right, closeTo(400 - 16, 0.01));
  });

  testWidgets('in a session, the ratings below the card make way while the '
      'field is open, and come back once it folds (decided 2026-11-01)', (
    tester,
  ) async {
    final repository = CardRepository(cards);
    addTearDown(repository.dispose);
    await repository.create(
      'japanese',
      CardContent(front: paragraph('ひ'), back: paragraph('hi')),
    );
    await showApp(tester, location: RoutePaths.study('japanese'));
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.byType(RatingRow), findsOneWidget);

    await unfold(tester);
    expect(find.byType(RatingRow), findsNothing);
    final field = tester.getRect(find.byType(AssistantField));
    expect(field.bottom, greaterThan(tester.view.physicalSize.height - 80));

    await tester.tap(
      find.descendant(
        of: find.byType(AssistantField),
        matching: find.byTooltip('Close'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RatingRow), findsOneWidget);
  });

  testWidgets('in a session pushed over the studyset, as its Study button '
      'opens it, the button unfolds (16 Nov 2026: clicks did nothing)', (
    tester,
  ) async {
    final repository = CardRepository(cards);
    addTearDown(repository.dispose);
    await repository.create(
      'japanese',
      CardContent(front: paragraph('ひ'), back: paragraph('hi')),
    );
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    unawaited(
      GoRouter.of(
        tester.element(find.byTooltip('Search the web')),
      ).push(RoutePaths.study('japanese')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Show answer'), findsOneWidget);

    await unfold(tester);
    expect(find.byType(AssistantField), findsOneWidget);
  });

  testWidgets("in a session, the card's parts go along only as chosen, and "
      'a chosen hint alone is enough to search', (tester) async {
    // A desktop: a web search opens Brave Search's results.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final repository = CardRepository(cards);
    addTearDown(repository.dispose);
    await repository.create(
      'japanese',
      CardContent(
        front: paragraph('ひ'),
        back: paragraph('hi'),
        hints: [paragraph('ひらがな is the cursive script.')],
      ),
    );
    await showApp(tester, location: RoutePaths.study('japanese'));

    await unfold(tester);
    // What goes along is +'s one row for a search, opening its sheet (D69).
    expect(find.text('Send along'), findsNothing);
    await tester.tap(find.byTooltip('What goes along'));
    await tester.pumpAndSettle();
    expect(find.text('Files'), findsNothing, reason: 'a search takes none');
    await tester.tap(find.text('What goes along').last);
    await tester.pumpAndSettle();
    expect(find.text('Studyset: Japanese'), findsNothing);
    expect(find.text('How far it looks'), findsNothing);
    await tester.tap(find.text('Front: ひ'));
    await tester.tap(find.text('Back: hi'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('What goes along'));
    await tester.pumpAndSettle();
    expect(find.text('2 parts'), findsOneWidget, reason: "+'s row says so");
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    await send(tester, 'mnemonic');
    expect(searched.last.queryParameters['q'], 'mnemonic ひ hi');
    searched.clear();

    await unfold(tester);
    await tester.tap(find.byTooltip('What goes along'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('What goes along').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Hint 1: ひらがな'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(
      searched.single.queryParameters['q'],
      'ひらがな is the cursive script.',
    );
    debugDefaultTargetPlatformOverride = null;
  });

  group('one field across the app (D69)', () {
    /// The field's text, where one shows.
    String? written(WidgetTester tester) =>
        find
            .descendant(
              of: find.byType(AssistantField),
              matching: find.byType(TextField),
            )
            .evaluate()
            .isEmpty
        ? null
        : tester
              .widget<TextField>(
                find.descendant(
                  of: find.byType(AssistantField),
                  matching: find.byType(TextField),
                ),
              )
              .controller!
              .text;

    Future<void> tab(WidgetTester tester, String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    testWidgets('switching tabs keeps it as it is: open with its question '
        'on the Library, open with it on Home; folded, folded', (
      tester,
    ) async {
      await showApp(tester, location: RoutePaths.library);
      await unfold(tester);
      await tester.enterText(
        find.descendant(
          of: find.byType(AssistantField),
          matching: find.byType(TextField),
        ),
        'kanji',
      );
      await tester.pump();

      await tab(tester, 'Home');
      expect(written(tester), 'kanji');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AssistantField), findsNothing);

      await tab(tester, 'Library');
      expect(find.byType(AssistantField), findsNothing, reason: 'folded');
      await unfold(tester);
      expect(written(tester), 'kanji', reason: 'folding keeps the question');
    });

    testWidgets('going to another screen in a tab keeps it open only while '
        'something is written', (tester) async {
      await showApp(tester, location: RoutePaths.library);
      await unfold(tester);
      await tester.tap(find.text('Japanese'));
      await tester.pumpAndSettle();
      expect(find.byType(AssistantField), findsNothing, reason: 'empty');

      await unfold(tester);
      await tester.enterText(
        find.descendant(
          of: find.byType(AssistantField),
          matching: find.byType(TextField),
        ),
        'kanji',
      );
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(written(tester), 'kanji', reason: 'on the Library again');
      expect(find.byType(AssistantField), findsOneWidget);
    });

    testWidgets('once sent, it folds empty everywhere', (tester) async {
      await showApp(tester, location: RoutePaths.library);
      await send(tester, 'kanji');
      await tab(tester, 'Home');
      expect(find.byType(AssistantField), findsNothing);
      await unfold(tester);
      expect(written(tester), '');
    });
  });

  group("a studyset's field (D69)", () {
    setUp(
      () => studysets.receiveRemoteChange(
        'licensed',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Licensed',
            description: RichContent.empty(),
            license: 'CC-BY-SA-4.0',
            licenseHolder: 'ada',
          ),
        ),
        position: 'a2',
      ),
    );

    Future<void> showStudyset(WidgetTester tester) async {
      await showApp(tester, location: RoutePaths.studyset('licensed'));
    }

    testWidgets('unfolds in place, the button never scaled out and in as '
        'the scaffold does on a change of location (the flicker of 4 Nov '
        '2026)', (tester) async {
      await showStudyset(tester);
      final button = tester.element(find.byType(AssistantButton));

      await tester.tap(find.byTooltip('Search the web'));
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        for (final scale in tester.widgetList<ScaleTransition>(
          find.ancestor(
            of: find.byType(AssistantButton),
            matching: find.byType(ScaleTransition),
          ),
        )) {
          expect(scale.scale.value, 1, reason: 'frame $frame');
        }
      }
      await tester.pumpAndSettle();
      expect(find.byType(AssistantField), findsOneWidget);
      expect(
        tester.element(find.byType(AssistantButton)),
        same(button),
        reason: 'the same button, unfolded',
      );
    });

    testWidgets('open, it stays in view while the studyset scrolls, and the '
        'keyboard leaves the screen its size, the field rising above it', (
      tester,
    ) async {
      await showStudyset(tester);
      final body = find
          .descendant(
            of: find.byType(Scaffold).last,
            matching: find.byType(Column),
          )
          .first;
      final size = tester.getSize(body);
      await tester.tap(find.byTooltip('Search the web'));
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byType(AssistantField));

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.getSize(body), size, reason: 'not resized');
      expect(
        tester.getRect(find.byType(AssistantField)).bottom,
        lessThanOrEqualTo(900 - 300),
        reason: 'above the keyboard',
      );
      expect(
        tester.getRect(find.byType(AssistantField)).bottom,
        lessThan(field.bottom),
      );

      await tester.drag(body, const Offset(0, -300), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(AssistantField).hitTestable(), findsOneWidget);
    });
  });
}
