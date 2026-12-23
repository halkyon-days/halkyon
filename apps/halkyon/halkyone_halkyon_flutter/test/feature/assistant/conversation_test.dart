import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_match.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/web_search.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_pane.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_conversation_gateway.dart';
import '../../support/fake_grammar_gateway.dart';
import '../../support/fake_photo_picker.dart';
import '../../support/fake_settings_gateway.dart';
import '../../support/memory_device_settings_store.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

// Asking an assistant from the field (ADR 0021, D47 to D52): who answers
// picked in the field, how far it may look widened only by the person, the
// conversation in a sheet over the screen, kept conversations listed in the
// field; a private studyset's content sent only once agreed to; a card
// missed explained, and what was written checked (D53, D54).

final _agreed = DateTime.utc(2026, 10, 25);

OfferedAssistant _claude({bool agreed = true}) => OfferedAssistant(
  id: 'claude',
  name: 'Claude',
  protocol: 'anthropic',
  host: 'api.anthropic.com',
  model: 'claude-sonnet',
  agreedAt: agreed ? _agreed : null,
);

/// An assistant that reads images (D12).
final _seeing = OfferedAssistant(
  id: 'seeing',
  name: 'Seeing',
  protocol: 'openai',
  host: 'api.openai.com',
  model: 'gpt',
  images: true,
  agreedAt: _agreed,
);

List<LlmEvent> _says(String text) => [
  LlmTextDelta(text),
  LlmFinished(
    message: LlmMessage.assistant([LlmText(text)]),
    stop: LlmStop.end,
    usage: const LlmUsage(inputTokens: 10, outputTokens: 5),
  ),
];

ByteData _studyset(String title, {String? frontLanguage}) =>
    encodeStudysetPayload(
      StudysetContent(
        title: title,
        description: RichContent.empty(),
        frontLanguage: frontLanguage,
      ),
    );

/// Rich content with one paragraph of [text].
RichContent _paragraph(String text) => RichContent({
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

/// The text of the person's last message in [request].
String _asked(LlmRequest request) => [
  for (final part in request.messages.last.parts)
    if (part case LlmText(:final text)) text,
].join();

void main() {
  late FakeAssistantGateway assistants;
  late FakeConversationGateway kept;
  late FakeStudysetGateway studysets;
  late FakeCardGateway cards;
  late FakeSettingsGateway settings;
  late FakeLlmClient llm;
  late FakeFilePicker picker;
  late FakePhotoPicker photos;
  late FakeSpeechInput speech;
  late MemoryDeviceSettingsStore store;
  late List<Uri> searched;
  late FakeAssetGateway assetGateway;
  late MemoryFileCache assetFiles;
  late FakeGrammarGateway grammar;

  setUp(() {
    assistants = FakeAssistantGateway()
      ..offer = AssistantsOffer(assistants: [_claude()]);
    kept = FakeConversationGateway();
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        _studyset('Japanese', frontLanguage: 'ja'),
      )
      ..receiveRemoteChange('verbs', _studyset('Verbs'), parentId: 'japanese')
      ..receiveRemoteChange(
        'diary',
        _studyset('Diary'),
        position: 'a1',
        isPrivate: true,
      );
    cards = FakeCardGateway();
    settings = FakeSettingsGateway();
    llm = FakeLlmClient();
    picker = FakeFilePicker();
    photos = FakePhotoPicker();
    speech = FakeSpeechInput();
    searched = [];
    assetGateway = FakeAssetGateway();
    assetFiles = MemoryFileCache();
    grammar = FakeGrammarGateway(
      found: {
        '私はりんごは食べる': const [
          GrammarMatch(
            offset: 5,
            length: 1,
            message: 'Use を for the object.',
            shortMessage: 'Particle',
            replacements: ['を', 'も'],
          ),
        ],
      },
    );
  });

  Future<void> showApp(
    WidgetTester tester, {
    bool web = false,
    String location = RoutePaths.home,

    /// The languages the instance's LanguageTool checks (ADR 0024); none
    /// without.
    List<String>? grammarLanguages,

    /// The efforts this device last asked each assistant at (D63).
    Map<String, LlmEffort> askEfforts = const {},

    /// Whether Home's button is unfolded into its field once it shows.
    bool unfolded = true,

    /// How wide the window is: a phone's without.
    double width = 400,

    /// Whether the rail is open into the sidebar.
    bool sidebarOpen = false,

    /// How wide the assistant's pane was last dragged.
    double? paneWidth,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final initial = DeviceSettings(
      assistant: web,
      askEfforts: askEfforts,
      sidebarOpen: sidebarOpen,
      assistantPaneWidth: paneWidth,
    );
    store = MemoryDeviceSettingsStore(initial);
    await pumpApp(
      tester,
      testDependencies(
        assistantGateway: assistants,
        conversationGateway: kept,
        studysetGateway: studysets,
        cardGateway: cards,
        settingsGateway: settings,
        assetGateway: assetGateway,
        assetFiles: assetFiles,
        llm: llm,
        webSearch: WebSearch(
          open: (url) async {
            searched.add(url);
            return true;
          },
          deviceSearch: (_) async => false,
        ),
        deviceSettings: initial,
        deviceSettingsStore: store,
        grammarGateway: grammar,
        grammarLanguages: grammarLanguages,
        files: picker,
        photos: photos,
        speech: speech,
      ),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    if (unfolded && location == RoutePaths.home) {
      final button = find.byType(AssistantButton);
      if (button.evaluate().isNotEmpty) {
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
    }
  }

  /// Unfolds the floating button, an assistant answering.
  Future<void> unfold(WidgetTester tester, {String tooltip = 'Ask'}) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  /// Types [question] into the field and asks it with the field's button.
  Future<void> ask(WidgetTester tester, String question) async {
    // Home's, like every other, starts folded into its button.
    if (find.byType(AssistantField).evaluate().isEmpty) {
      await unfold(tester);
    }
    await tester.enterText(
      find.descendant(
        of: find.byType(AssistantField),
        matching: find.byType(TextField),
      ),
      question,
    );
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(AssistantField),
        matching: find.byTooltip('Ask'),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Opens the field's sheet of what goes along, through + (D67, D69).
  Future<void> openContext(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AssistantField),
        matching: find.widgetWithIcon(IconButton, LucideIcons.plus),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('What goes along').last);
    await tester.pumpAndSettle();
  }

  /// Closes the sheet of what goes along.
  Future<void> closeContext(WidgetTester tester) async {
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  }

  /// Chooses [labels] in the sheet of what goes along, opened for it.
  Future<void> choose(WidgetTester tester, List<String> labels) async {
    await openContext(tester);
    for (final label in labels) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await closeContext(tester);
  }

  /// Opens + (with [tooltip]) and chooses [tile] in its sheet.
  Future<void> add(
    WidgetTester tester,
    String tile, {
    String tooltip = 'Attach a photo or file',
    Finder? within,
  }) async {
    final plus = find.byTooltip(tooltip);
    await tester.tap(
      within == null ? plus : find.descendant(of: within, matching: plus),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(tile));
    await tester.pumpAndSettle();
  }

  /// Opens the menu of who answers, below the field.
  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Who answers'));
    await tester.pumpAndSettle();
  }

  /// The settings the person's devices last wrote.
  PersonSettings lastSettings() =>
      decodeSettingsPayload(settings.writes.last.$2);

  const warning = 'Send a private studyset to Claude?';
  const marked = 'Ask\nClaude may be sent this private studyset';

  testWidgets("Home's field asks the assistant granted, and the answer comes "
      'in a sheet over Home, kept', (tester) async {
    await showApp(tester, unfolded: false);
    // Folded at the lower left, as in the Library (decided 2026-11-01).
    expect(find.byType(AssistantField), findsNothing);
    final button = tester.getRect(find.byTooltip('Ask'));
    expect(button.left, lessThan(40));
    expect(button.bottom, lessThan(900 - 64), reason: 'above the bar');
    await unfold(tester);
    expect(find.text('Ask Claude…'), findsOneWidget);
    assistants.answers.add(_says('Because it joins clauses.'));

    await ask(tester, 'Why て-form?');

    expect(find.text('Why て-form?'), findsOneWidget);
    expect(
      find.text('Because it joins clauses.', findRichText: true),
      findsOneWidget,
    );
    final (assistant, request) = assistants.asked.single;
    expect(assistant, 'claude');
    expect(request.tools, isEmpty, reason: 'only what is chosen (D50)');
    expect(kept.written, hasLength(2), reason: 'the conversation and a turn');
    expect((await store.read()).askWith, 'assistant:claude');

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(
      find.text('Because it joins clauses.', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('the menu of who answers shows how strong each model is, '
      'in bars before the tick, what they mean behind a tooltip alone (D71, '
      "the developer's, 27 Nov 2026)", (tester) async {
    assistants.offer = AssistantsOffer(
      assistants: [
        OfferedAssistant(
          id: 'claude',
          name: 'Claude',
          protocol: 'anthropic',
          host: 'api.anthropic.com',
          model: 'claude-sonnet',
          agreedAt: _agreed,
          strength: 2,
        ),
        OfferedAssistant(
          id: 'opus',
          name: 'Claude Opus 4.1',
          protocol: 'anthropic',
          host: 'api.anthropic.com',
          model: 'claude-opus',
          agreedAt: _agreed,
          strength: 3,
        ),
      ],
    );
    await showApp(tester);
    await openPicker(tester);

    List<bool> barsOf(String name) => tester
        .widgetList<ModelStrengthBar>(
          find.descendant(
            of: find.widgetWithText(MenuItemButton, name),
            matching: find.byType(ModelStrengthBar),
          ),
        )
        .map((bar) => bar.filled)
        .toList();
    expect(barsOf('Claude'), [true, true, false]);
    expect(barsOf('Claude Opus 4.1'), [true, true, true]);
    expect(
      find.byTooltip('Stronger: for harder questions, and costlier to answer'),
      findsNWidgets(2),
    );
    expect(find.textContaining('Stronger'), findsNothing);
  });

  testWidgets('the row below the field: close and + at the start, who '
      "answers centred by its model alone, outlined in its provider's "
      'colour, the conversations and the microphone at the end, each where '
      'it is whatever the name; every button boxed, listening and Send too '
      '(D69)', (tester) async {
    assistants.offer = AssistantsOffer(
      assistants: [
        _claude(),
        OfferedAssistant(
          id: 'opus',
          name: 'Claude Opus 4.1',
          protocol: 'anthropic',
          host: 'api.anthropic.com',
          model: 'claude-opus',
          agreedAt: _agreed,
        ),
      ],
    );
    await showApp(tester);
    Finder inField(Finder finder) =>
        find.descendant(of: find.byType(AssistantField), matching: finder);
    Rect at(String tooltip) => tester.getRect(inField(find.byTooltip(tooltip)));
    final field = tester.getRect(find.byType(AssistantField));
    final close = at('Close');
    final plus = tester.getRect(
      inField(find.widgetWithIcon(IconButton, LucideIcons.plus)),
    );
    final history = at('Conversations');
    final speak = at('Speak your question');
    expect(close.left - field.left, lessThan(16), reason: 'at the start');
    expect(close.right, lessThan(plus.left), reason: '+ after it');
    expect(field.right - speak.right, lessThan(16), reason: 'at the end');
    expect(history.right, lessThan(speak.left), reason: 'the history before');

    await openPicker(tester);
    await tester.tap(find.text('Claude Opus 4.1').last);
    await tester.pumpAndSettle();
    expect(find.text('Ask Claude Opus 4.1…'), findsOneWidget);
    final picker = inField(find.byTooltip('Who answers'));
    expect(
      find.descendant(of: picker, matching: find.text('Opus 4.1')),
      findsOneWidget,
      reason: 'the model alone, its provider by the colour',
    );
    expect(tester.getRect(picker).center.dx, closeTo(field.center.dx, 2));
    final outline = tester
        .widgetList<Material>(
          find.descendant(of: picker, matching: find.byType(Material)),
        )
        .map((material) => material.shape)
        .whereType<RoundedRectangleBorder>()
        .first
        .side
        .color;
    expect(
      outline,
      providerColorIn(
        tester.element(picker),
        AssistantProvider.anthropic,
      ),
    );
    expect(at('Close'), close);
    expect(at('Conversations'), history);
    expect(at('Speak your question'), speak);

    void expectBoxed(Finder button, String what) => expect(
      tester.widget<IconButton>(button).style?.backgroundColor?.resolve({}),
      isNotNull,
      reason: '$what boxed',
    );
    for (final icon in [
      LucideIcons.x,
      LucideIcons.plus,
      LucideIcons.history,
      LucideIcons.mic,
    ]) {
      expectBoxed(inField(find.widgetWithIcon(IconButton, icon)), '$icon');
    }
    await tester.tap(find.byTooltip('Speak your question'));
    await tester.pump();
    expectBoxed(
      inField(find.widgetWithIcon(IconButton, LucideIcons.square)),
      'listening',
    );
    speech.say('Why');
    await tester.tap(find.byTooltip('Stop listening'));
    await tester.pump();
    expectBoxed(
      inField(find.widgetWithIcon(IconButton, LucideIcons.arrowUp)),
      'Send',
    );
    expect(at('Ask'), speak, reason: 'Send in the place of the microphone');
  });

  testWidgets("an answer's Copy stands beneath it, its icon in line with "
      "the answer's text", (tester) async {
    await showApp(tester);
    assistants.answers.add(_says('Because it joins clauses.'));

    await ask(tester, 'Why て-form?');

    final text = tester.getRect(
      find.text('Because it joins clauses.', findRichText: true),
    );
    final icon = tester.getRect(
      find.descendant(
        of: find.byTooltip('Copy the answer'),
        matching: find.byType(Icon),
      ),
    );
    expect(icon.top, greaterThan(text.bottom));
    expect(icon.left, closeTo(text.left, 1));
  });

  testWidgets("an answer's code shows as code, with a button to copy it "
      "alone (Halkyon's ADR 0062)", (tester) async {
    await showApp(tester);
    assistants.answers.add(_says('Run it:\n\n```dart\nmain();\n```'));

    await ask(tester, 'How do I run it?');

    expect(find.text('main();'), findsOneWidget);
    expect(find.text('Dart'), findsOneWidget);
    expect(find.byTooltip('Copy code'), findsOneWidget);
  });

  testWidgets("the conversation's sheet opens at the window's full height, "
      'dragged by its handle', (tester) async {
    await showApp(tester);
    assistants.answers.add(_says('Because it joins clauses.'));

    await ask(tester, 'Why て-form?');

    final sheet = tester.getRect(find.byType(BottomSheet));
    expect(sheet.top, lessThan(40));
    expect(sheet.bottom, 900);
  });

  testWidgets('swiped down, the conversation folds into the button, kept; '
      'the button opens it again, and Close ends it', (tester) async {
    await showApp(tester);
    assistants.answers.add(_says('Because it joins clauses.'));
    await ask(tester, 'Why て-form?');
    final answer = find.text('Because it joins clauses.', findRichText: true);
    expect(answer, findsOneWidget);

    await tester.drag(find.text('Claude').last, const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(answer, findsNothing);
    expect(find.byType(AssistantField), findsNothing);

    await tester.tap(find.byTooltip('Back to the conversation'));
    await tester.pumpAndSettle();
    expect(answer, findsOneWidget);
    expect(find.text('Why て-form?'), findsOneWidget);
    expect(assistants.asked, hasLength(1), reason: 'asked once');

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(answer, findsNothing);
    expect(find.byTooltip('Back to the conversation'), findsNothing);
    expect(find.byTooltip('Ask'), findsOneWidget);
  });

  testWidgets("on a phone's keyboard Ctrl+J unfolds the field and folds it "
      'again', (tester) async {
    await showApp(tester, unfolded: false);
    expect(find.byType(AssistantField), findsNothing);

    await pressCtrlJ(tester);
    expect(find.byType(AssistantField), findsOneWidget);
    await pressCtrlJ(tester);
    expect(find.byType(AssistantField), findsNothing);
  });

  group("from expanded windows on, the rail's button and its pane (the "
      "developer's, 16 Nov 2026)", () {
    Finder inPane(Finder finder) => find.descendant(
      of: find.byKey(NavigationFrame.sidePaneKey),
      matching: finder,
    );

    /// Opens the pane with the rail's button.
    Future<void> openPane(WidgetTester tester) async {
      await tester.tap(find.byKey(AssistantRailButton.buttonKey));
      await tester.pumpAndSettle();
    }

    /// Asks [question] in the pane's field.
    Future<void> askInPane(WidgetTester tester, String question) async {
      await tester.enterText(inPane(find.byType(TextField)), question);
      await tester.pump();
      await tester.tap(inPane(find.byTooltip('Ask')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('Ctrl+J opens the pane and closes it again, its field '
        "written in too (the developer's, 27 Nov 2026)", (tester) async {
      await showApp(tester, width: 1200, unfolded: false);

      await pressCtrlJ(tester);
      expect(inPane(find.byType(AssistantField)), findsOneWidget);

      await tester.tap(inPane(find.byType(TextField)));
      await tester.pump();
      await pressCtrlJ(tester);
      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);
    });

    testWidgets("the screens show no floating button; the rail's foot opens "
        "the pane beside the rail at the window's start, whose answer comes "
        'in it, not in a dialog', (tester) async {
      await showApp(tester, width: 1200, unfolded: false);
      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);
      expect(
        find.byTooltip('Ask'),
        findsOneWidget,
        reason: "the rail's alone",
      );

      await openPane(tester);
      expect(inPane(find.byType(AssistantField)), findsOneWidget);
      assistants.answers.add(_says('Because it joins clauses.'));
      await askInPane(tester, 'Why て-form?');

      expect(find.byType(Dialog), findsNothing);
      expect(
        inPane(find.text('Because it joins clauses.', findRichText: true)),
        findsOneWidget,
      );
      expect(inPane(find.text('Why て-form?')), findsOneWidget);
    });

    testWidgets("Close ends the conversation, the field again; the rail's "
        'button closes the pane, folding the conversation away, and opens '
        'it again', (tester) async {
      await showApp(tester, width: 1200, unfolded: false);
      await openPane(tester);
      assistants.answers
        ..add(_says('Because it joins clauses.'))
        ..add(_says('It marks the topic.'));
      await askInPane(tester, 'Why て-form?');

      await openPane(tester);
      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);
      await openTab(tester, 'Library');
      await openPane(tester);
      expect(inPane(find.text('Why て-form?')), findsOneWidget);
      expect(assistants.asked, hasLength(1), reason: 'asked once');

      await tester.tap(inPane(find.byTooltip('Close')));
      await tester.pumpAndSettle();
      expect(inPane(find.text('Why て-form?')), findsNothing);
      expect(inPane(find.byType(AssistantField)), findsOneWidget);
      await askInPane(tester, 'What does は do?');
      expect(
        inPane(find.text('It marks the topic.', findRichText: true)),
        findsOneWidget,
      );
    });

    testWidgets('it asks about the screen in view: on a studyset, its parts', (
      tester,
    ) async {
      await showApp(
        tester,
        width: 1200,
        unfolded: false,
        location: RoutePaths.studyset('japanese'),
      );
      await openPane(tester);

      await tester.tap(
        inPane(find.widgetWithIcon(IconButton, LucideIcons.plus)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('What goes along').last);
      await tester.pumpAndSettle();
      expect(find.text('Studyset: Japanese'), findsOneWidget);
    });

    /// Studies the studyset `japanese`, its one card ひ, over the tabs in a
    /// window [width] wide.
    Future<void> studyOverTabs(
      WidgetTester tester, {
      double width = 1200,
    }) async {
      final repository = CardRepository(cards);
      addTearDown(repository.dispose);
      await repository.create(
        'japanese',
        CardContent(front: _paragraph('ひ'), back: _paragraph('hi')),
      );
      await showApp(
        tester,
        width: width,
        unfolded: false,
        location: RoutePaths.studyset('japanese'),
      );
      unawaited(
        GoRouter.of(
          tester.element(find.text('Japanese').first),
        ).push(RoutePaths.study('japanese')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Show answer'), findsOneWidget);
    }

    testWidgets('in a session, the floating button opens the same pane '
        'beside the card (17 Nov 2026), asking about the card; its answer '
        'comes in it, the card stays and is studied, and the conversation '
        "goes on in the tabs' pane after the session", (tester) async {
      await studyOverTabs(tester);
      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);
      expect(
        find.byKey(AssistantRailButton.buttonKey).hitTestable(),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Ask').hitTestable());
      await tester.pumpAndSettle();
      expect(inPane(find.byType(AssistantField)), findsOneWidget);
      expect(
        find.byType(AssistantField).hitTestable(),
        findsOneWidget,
        reason: "none unfolded at the card's foot",
      );
      expect(
        tester.getTopLeft(find.text('Show answer')).dx,
        greaterThan(
          tester.getTopRight(find.byKey(NavigationFrame.sidePaneKey)).dx,
        ),
        reason: "the pane at the window's start (27 Nov 2026)",
      );
      await tester.tap(
        inPane(find.widgetWithIcon(IconButton, LucideIcons.plus)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('What goes along').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Front'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      assistants.answers.add(_says('Because it joins clauses.'));
      await askInPane(tester, 'Why て-form?');
      expect(find.byType(Dialog), findsNothing);
      expect(
        inPane(find.text('Because it joins clauses.', findRichText: true)),
        findsOneWidget,
      );

      await tester.tap(find.text('Show answer').hitTestable());
      await tester.pumpAndSettle();
      expect(find.textContaining('hi', findRichText: true), findsWidgets);
      await tester.tap(find.text('Perfect').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close session'));
      await tester.pumpAndSettle();

      expect(find.text('Show answer'), findsNothing);
      expect(inPane(find.text('Why て-form?')), findsOneWidget);
      expect(assistants.asked, hasLength(1));
    });

    testWidgets("below expanded windows, a session's button unfolds its "
        "field at the card's foot, as ever", (tester) async {
      await studyOverTabs(tester, width: 700);

      await unfold(tester);
      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);
      expect(find.byType(AssistantField), findsOneWidget);
      assistants.answers.add(_says('Because it joins clauses.'));
      await ask(tester, 'Why て-form?');
      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);
      expect(
        find.text('Because it joins clauses.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets("in the open sidebar, the rail's button is a field as wide "
        'as it, reading who answers, opening and closing the pane (the '
        "developer's, 17 Nov 2026)", (tester) async {
      await showApp(tester, width: 1200, unfolded: false, sidebarOpen: true);
      final field = find.byKey(AssistantSidebarField.fieldKey);
      expect(find.byKey(AssistantRailButton.buttonKey), findsNothing);
      expect(
        find.descendant(of: field, matching: find.text('Ask Claude…')),
        findsOneWidget,
      );
      expect(
        tester.getSize(field).width,
        greaterThan(NavigationFrame.sidebarWidth - 40),
      );

      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(inPane(find.byType(AssistantField)), findsOneWidget);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);

      await tester.tap(find.byTooltip('Close sidebar'));
      await tester.pumpAndSettle();
      expect(field, findsNothing);
      expect(find.byKey(AssistantRailButton.buttonKey), findsOneWidget);
    });

    testWidgets("the sidebar's field names the assistant picked in the "
        "pane's field at once, nothing sent; one not agreed to asks for "
        "agreement once a question goes (the developer's review, 17 Nov "
        '2026)', (tester) async {
      assistants.offer = AssistantsOffer(
        assistants: [
          _claude(),
          const OfferedAssistant(
            id: 'opus',
            name: 'Claude Opus 4.1',
            protocol: 'anthropic',
            host: 'api.anthropic.com',
            model: 'claude-opus',
          ),
        ],
      );
      await showApp(tester, width: 1400, unfolded: false, sidebarOpen: true);
      final field = find.byKey(AssistantSidebarField.fieldKey);
      Finder named(String text) =>
          find.descendant(of: field, matching: find.text(text));
      expect(named('Ask Claude…'), findsOneWidget);
      await tester.tap(field);
      await tester.pumpAndSettle();

      await tester.tap(inPane(find.byTooltip('Who answers')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Claude Opus 4.1').last);
      await tester.pumpAndSettle();
      expect(named('Ask Claude Opus 4.1…'), findsOneWidget);
      expect((await store.read()).askWith, 'assistant:opus');
      expect(find.text('Before you ask Claude Opus 4.1'), findsNothing);
      expect(assistants.asked, isEmpty);

      await tester.enterText(inPane(find.byType(TextField)), 'Why て-form?');
      await tester.pump();
      await tester.tap(inPane(find.byTooltip('Ask')));
      await tester.pumpAndSettle();
      expect(find.text('Before you ask Claude Opus 4.1'), findsOneWidget);
      expect(assistants.asked, isEmpty);
    });

    testWidgets('the pane is as wide as its border was last dragged on this '
        'device', (tester) async {
      await showApp(tester, width: 1400, unfolded: false, paneWidth: 520);
      await openPane(tester);
      final pane = find.byKey(NavigationFrame.sidePaneKey);
      expect(tester.getSize(pane).width, 520);

      await tester.dragFrom(
        tester.getCenter(find.byKey(TintFrame.paneHandleKey)),
        // At the window's start, it widens rightwards (27 Nov 2026).
        const Offset(60, 0),
      );
      await tester.pumpAndSettle();
      expect(store.writes.last.assistantPaneWidth, 580);
      expect(tester.getSize(pane).width, 580);
    });

    testWidgets('narrowed, the pane gives way before the screen does, and '
        'where it has no room beside it, it goes as below expanded: its '
        "conversation folds into the screens' buttons, back in its place, "
        "the sidebar's field stepping aside (the developer's review, 17 Nov "
        '2026)', (tester) async {
      await showApp(
        tester,
        width: 1400,
        unfolded: false,
        sidebarOpen: true,
        paneWidth: 520,
      );
      await tester.tap(find.byKey(AssistantSidebarField.fieldKey));
      await tester.pumpAndSettle();
      final pane = find.byKey(NavigationFrame.sidePaneKey);
      expect(tester.getSize(pane).width, 520);
      final writes = store.writes.length;

      // 1200 - 256 - 12 - 480 - 12 = 440 for the pane.
      tester.view.physicalSize = const Size(1200, 900);
      await tester.pumpAndSettle();
      expect(tester.getSize(pane).width, 440);
      expect(tester.getSize(find.byKey(TintFrame.bodyKey)).width, 480);
      assistants.answers.add(_says('Because it joins clauses.'));
      await askInPane(tester, 'Why て-form?');

      // 1000 - 256 - 12 - 480 - 12 = 240: no room.
      tester.view.physicalSize = const Size(1000, 900);
      await tester.pumpAndSettle();
      expect(pane, findsNothing);
      expect(find.byKey(AssistantSidebarField.fieldKey), findsNothing);
      await tester.tap(find.byTooltip('Back to the conversation'));
      await tester.pumpAndSettle();
      expect(find.text('Why て-form?'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      tester.view.physicalSize = const Size(1400, 900);
      await tester.pumpAndSettle();
      expect(tester.getSize(pane).width, 520, reason: 'as wide as kept');
      expect(find.byKey(AssistantSidebarField.fieldKey), findsOneWidget);
      expect(
        store.writes.skip(writes).map((each) => each.assistantPaneWidth),
        everyElement(520),
        reason: 'the width kept never changes with the window',
      );
    });

    testWidgets('narrowed below expanded, the pane goes and its conversation '
        'folds into the floating button', (tester) async {
      await showApp(tester, width: 1200, unfolded: false);
      await openPane(tester);
      assistants.answers.add(_says('Because it joins clauses.'));
      await askInPane(tester, 'Why て-form?');

      tester.view.physicalSize = const Size(700, 900);
      await tester.pumpAndSettle();

      expect(find.byKey(NavigationFrame.sidePaneKey), findsNothing);
      await tester.tap(find.byTooltip('Back to the conversation'));
      await tester.pumpAndSettle();
      expect(find.text('Why て-form?'), findsOneWidget);
    });
  });

  testWidgets('folded away, the conversation waits behind every button, on '
      'another tab too; once closed, the next question starts anew', (
    tester,
  ) async {
    await showApp(tester);
    assistants.answers
      ..add(_says('Because it joins clauses.'))
      ..add(_says('It marks the topic.'));
    await ask(tester, 'Why て-form?');
    await tester.drag(find.text('Claude').last, const Offset(0, 700));
    await tester.pumpAndSettle();

    await openTab(tester, 'Library');
    await tester.tap(find.byTooltip('Back to the conversation'));
    await tester.pumpAndSettle();
    expect(find.text('Why て-form?'), findsOneWidget);
    await tester.drag(find.text('Claude').last, const Offset(0, 700));
    await tester.pumpAndSettle();

    await openTab(tester, 'Home');
    await tester.tap(find.byTooltip('Back to the conversation'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await ask(tester, 'What does は do?');
    await tester.drag(find.text('Claude').last, const Offset(0, 700));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back to the conversation'));
    await tester.pumpAndSettle();
    expect(
      find.text('It marks the topic.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Why て-form?'), findsNothing);
  });

  testWidgets('on the desktop the conversation opens in a dialog, however '
      "narrow the window, with no handle to drag (Myrmex's ADR 0033, D11)", (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await showApp(tester);
    assistants.answers.add(_says('Because it joins clauses.'));

    await ask(tester, 'Why て-form?');

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(
      find.text('Because it joins clauses.', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('an assistant not agreed to asks for agreement first, sending '
      'nothing (D40)', (tester) async {
    assistants.offer = AssistantsOffer(assistants: [_claude(agreed: false)]);
    await showApp(tester);

    await ask(tester, 'Why?');

    expect(find.text('Before you ask Claude'), findsOneWidget);
    expect(assistants.asked, isEmpty);
  });

  testWidgets('the web search and the assistants are picked from the field, '
      'the one asked last first', (tester) async {
    await showApp(tester, web: true);
    expect(find.text('Ask Claude…'), findsOneWidget);

    await tester.tap(find.byTooltip('Who answers'));
    await tester.pumpAndSettle();
    expect(find.text('Web search'), findsOneWidget);
    await tester.tap(find.text('Web search'));
    await tester.pumpAndSettle();
    expect(find.text('Search the web…'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'は vs が');
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(AssistantField),
        matching: find.byTooltip('Search'),
      ),
    );
    await tester.pumpAndSettle();

    expect(searched.single.queryParameters['q'], 'は vs が');
    expect(assistants.asked, isEmpty);
    expect((await store.read()).askWith, 'web');
  });

  testWidgets('the picker groups the assistants by their provider, each '
      'under its name in its colour (D60)', (tester) async {
    assistants.offer = AssistantsOffer(assistants: [_claude(), _seeing]);
    await showApp(tester, web: true);

    await tester.tap(find.byTooltip('Who answers'));
    await tester.pumpAndSettle();

    double top(String text) => tester.getTopLeft(find.text(text).last).dy;
    expect(find.text('Anthropic'), findsOneWidget);
    expect(find.text('OpenAI'), findsOneWidget);
    expect(find.byType(ProviderDot), findsNWidgets(2));
    expect(top('Web search'), lessThan(top('Anthropic')));
    expect(top('Anthropic'), lessThan(top('Claude')));
    expect(top('Claude'), lessThan(top('OpenAI')));
    expect(top('OpenAI'), lessThan(top('Seeing')));
  });

  group('effort (D63)', () {
    const tip = 'Effort: how much it thinks before it answers';
    const explanation = 'How much it thinks before it answers';
    final opus = OfferedAssistant(
      id: 'opus',
      name: 'Opus',
      protocol: 'anthropic',
      host: 'api.anthropic.com',
      model: 'claude-opus',
      agreedAt: _agreed,
      effort: LlmEffort.low,
      efforts: const [LlmEffort.low, LlmEffort.medium, LlmEffort.high],
    );

    testWidgets("is chosen in the field among the operator's levels alone, "
        'remembered for the assistant on this device, and asked at', (
      tester,
    ) async {
      assistants.offer = AssistantsOffer(assistants: [opus]);
      await showApp(tester);
      // In the menu of who answers, below the field (D67).
      await openPicker(tester);
      // No tooltip over the chip: the explanation leads the submenu
      // instead (the developer's, 17 Nov 2026).
      expect(find.byTooltip(tip), findsNothing);
      final row = tester.getRect(find.text('Effort: Low'));
      await tester.tap(find.text('Effort: Low'));
      await tester.pumpAndSettle();
      expect(find.text(explanation), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(explanation)).dy,
        lessThan(tester.getTopLeft(find.text('Low (default)')).dy),
        reason: 'its first line',
      );
      // Beside its row, not at the top of the menu: the efforts' span
      // reaches the row.
      expect(
        tester.getRect(find.text('High')).bottom,
        greaterThanOrEqualTo(row.top),
      );
      expect(
        tester.getRect(find.text(explanation)).top,
        lessThanOrEqualTo(row.bottom),
      );
      expect(
        (tester.getCenter(find.text('High')).dy - row.center.dy).abs(),
        lessThan(row.height),
        reason: 'the last effort level with the row it opened from',
      );
      // The explanation is no button: a tap leaves the menu as it is.
      await tester.tap(find.text(explanation), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Low (default)'), findsOneWidget);
      expect(store.writes, isEmpty);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(find.text('Extra high'), findsNothing);
      expect(find.text('Max'), findsNothing);
      await tester.tap(find.text('High'));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      await openPicker(tester);
      expect(find.text('Effort: High'), findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect((await store.read()).askEfforts, {
        'assistant:opus': LlmEffort.high,
      });

      assistants.answers.add(_says('Because it joins clauses.'));
      await ask(tester, 'Why て-form?');
      final (_, request) = assistants.asked.single;
      expect(request.effort, LlmEffort.high);
      expect(request.maxOutputTokens, LlmEffort.high.outputCeiling);
    });

    testWidgets("left alone, the question goes at the assistant's own", (
      tester,
    ) async {
      assistants.offer = AssistantsOffer(assistants: [opus]);
      await showApp(tester);

      assistants.answers.add(_says('Because.'));
      await ask(tester, 'Why?');

      final (_, request) = assistants.asked.single;
      expect(request.effort, isNull, reason: 'the instance applies its own');
      expect(request.maxOutputTokens, LlmEffort.low.outputCeiling);
    });

    testWidgets('one remembered that the operator no longer allows is '
        "dropped for the assistant's own", (tester) async {
      assistants.offer = AssistantsOffer(assistants: [opus]);
      await showApp(tester, askEfforts: {'assistant:opus': LlmEffort.max});
      await openPicker(tester);
      expect(find.text('Effort: Low'), findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      assistants.answers.add(_says('Because.'));
      await ask(tester, 'Why?');

      expect(assistants.asked.single.$2.effort, isNull);
    });

    testWidgets('an assistant without levels to choose, and the web search, '
        'show none', (tester) async {
      await showApp(tester, web: true);
      expect(find.text('Ask Claude…'), findsOneWidget);
      await openPicker(tester);
      expect(find.byTooltip(tip), findsNothing);

      await tester.tap(find.text('Web search'));
      await tester.pumpAndSettle();
      await openPicker(tester);
      expect(find.byTooltip(tip), findsNothing);
    });
  });

  testWidgets('on a studyset, the assistant looks further only once the '
      "person widens it, and the studyset's name may go along", (
    tester,
  ) async {
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await unfold(tester);
    expect(
      find.text('Only what I choose'),
      findsNothing,
      reason: 'behind + alone (D69)',
    );

    await openContext(tester);
    expect(find.text('Studyset: Japanese'), findsOneWidget);
    expect(find.text('My whole library'), findsOneWidget);
    expect(
      find.text('Its whole tree, from the top'),
      findsNothing,
      reason: 'a studyset at the top is its tree',
    );
    await tester.tap(find.text('This studyset with its topics'));
    await tester.pumpAndSettle();
    await closeContext(tester);
    await tester.tap(find.widgetWithIcon(IconButton, LucideIcons.plus));
    await tester.pumpAndSettle();
    expect(find.text('This studyset'), findsOneWidget, reason: "+'s row");
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();

    assistants.answers.add(_says('Verbs, mostly.'));
    await ask(tester, 'What is in here?');

    final request = assistants.asked.single.$2;
    expect(
      [for (final tool in request.tools) tool.name],
      [
        'list_studysets',
        'find_cards',
        'find_notes',
        'read_note',
        'find_pdfs',
        'read_pdf_page',
      ],
      reason: 'nothing showing images to an assistant not reading them',
    );
    expect(request.system, contains('the studyset “Japanese”'));
  });

  testWidgets("a topic's scope also reaches its whole tree", (tester) async {
    await showApp(tester, location: RoutePaths.studyset('verbs'));
    await unfold(tester);

    await openContext(tester);

    expect(find.text('Its whole tree, from the top'), findsOneWidget);
  });

  testWidgets('kept conversations are listed in the field, those about '
      'where the person is first; one opens in its sheet, and goes at once, '
      'with an Undo (D48)', (tester) async {
    final conversations = ConversationRepository(kept);
    addTearDown(conversations.dispose);
    final id = await conversations.start(
      question: 'Why て-form?',
      assistant: const AssistantRef(id: 'claude'),
      scope: const AssistantScope(),
    );
    await conversations.keep(id, [
      LlmMessage.user(const [LlmText('Why て-form?')]),
      LlmMessage.assistant(const [LlmText('It joins.')]),
    ], LlmUsage.none);
    await showApp(tester);

    await tester.tap(find.byTooltip('Conversations'));
    await tester.pumpAndSettle();
    expect(find.text('Why て-form?'), findsOneWidget);
    expect(find.textContaining('Claude · Only what I choose'), findsOneWidget);

    await tester.tap(find.text('Why て-form?'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('It joins.', findRichText: true), findsOneWidget);
    expect(find.text('Ask more…'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byTooltip('Close'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Conversations'));
    await tester.pumpAndSettle();
    // Gone at once, with an Undo for a moment, as a card or a note.
    await tester.tap(find.byTooltip('Delete conversation'));
    await tester.pump();
    expect(find.text('Why て-form?'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Conversation deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Why て-form?'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete conversation'));
    await tester.pump();
    expect(find.text('No conversations yet'), findsOneWidget);
    expect(kept.blanked, isEmpty, reason: 'Undo is still offered');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(kept.blanked, [id]);
    expect(find.text('No conversations yet'), findsOneWidget);
  });

  testWidgets("a device that can't seal answers, and says it keeps nothing "
      '(D52)', (tester) async {
    kept.sealing = false;
    await showApp(tester);
    assistants.answers.add(_says('Because.'));

    await ask(tester, 'Why?');

    expect(find.textContaining('Not kept'), findsOneWidget);
    expect(find.text('Because.', findRichText: true), findsOneWidget);
    expect(kept.written, isEmpty);
  });

  testWidgets('a conversation whose assistant has gone is read, not '
      'continued', (tester) async {
    final conversations = ConversationRepository(kept);
    addTearDown(conversations.dispose);
    final id = await conversations.start(
      question: 'Old question',
      assistant: const AssistantRef(id: 'gone'),
      scope: const AssistantScope(),
    );
    await conversations.keep(id, [
      LlmMessage.user(const [LlmText('Old question')]),
      LlmMessage.assistant(const [LlmText('Old answer')]),
    ], LlmUsage.none);
    await showApp(tester);

    await tester.tap(find.byTooltip('Conversations'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('An assistant no longer offered'),
      findsOneWidget,
    );
    await tester.tap(find.text('Old question'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Old answer', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('no longer offered to you here'),
      findsOneWidget,
    );
    expect(find.text('Ask more…'), findsNothing);
  });

  testWidgets('a question that failed says why, and Try again asks it '
      'again', (tester) async {
    await showApp(tester);
    assistants.failing = const AssistantFailed(AssistantProblem.providerBusy);

    await ask(tester, 'Why?');

    expect(find.text('Try again'), findsOneWidget);
    expect(kept.written, isEmpty);

    assistants
      ..failing = null
      ..answers.add(_says('Now it works.'));
    await tester.tap(find.text('Try again'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Now it works.', findRichText: true), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets("a private studyset's content goes to a remote assistant only "
      'once the person agreed, which is asked once per studyset and '
      'assistant, the button marked while it holds (D9, D17)', (tester) async {
    await showApp(tester, location: RoutePaths.studyset('diary'));
    await unfold(tester);
    await choose(tester, ['Studyset: Diary']);

    // Short: the test's wide font would hang the text's handle over Ask.
    await ask(tester, 'About what?');

    expect(find.text(warning), findsOneWidget);
    expect(find.textContaining('to api.anthropic.com'), findsOneWidget);
    expect(find.text("The provider's terms"), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(assistants.asked, isEmpty);
    expect(find.text('About what?'), findsOneWidget);

    assistants.answers.add(_says('Your diary.'));
    await tester.tap(
      find.descendant(
        of: find.byType(AssistantField),
        matching: find.byTooltip('Ask'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(assistants.asked, hasLength(1));
    expect(find.text('Your diary.', findRichText: true), findsOneWidget);
    expect(lastSettings().agreedToSend('diary', 'assistant:claude'), isTrue);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byTooltip(marked), findsOneWidget);
    await unfold(tester, tooltip: marked);
    await choose(tester, ['Studyset: Diary']);
    assistants.answers.add(_says('Still your diary.'));
    await ask(tester, 'And now?');

    expect(find.text(warning), findsNothing);
    expect(assistants.asked, hasLength(2));
  });

  testWidgets('without a private studyset, the scope offers no switch for '
      'them', (tester) async {
    studysets.receiveRemoteDeletion('diary');
    await showApp(tester);
    await openContext(tester);

    expect(find.text('My whole library'), findsOneWidget);
    expect(find.text('Include private studysets'), findsNothing);
  });

  testWidgets('a wider reach with private studysets switched on warns of '
      'those within it, and sends nothing unless agreed (D8, D9)', (
    tester,
  ) async {
    await showApp(tester);
    await openContext(tester);
    await tester.tap(find.text('My whole library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Include private studysets'));
    await tester.pumpAndSettle();
    await closeContext(tester);
    await tester.tap(find.widgetWithIcon(IconButton, LucideIcons.plus));
    await tester.pumpAndSettle();
    expect(find.text('Library, private ones too'), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();

    await ask(tester, 'What do I study?');

    expect(find.text(warning), findsOneWidget);
    expect(find.text('Diary'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(assistants.asked, isEmpty);
    expect(settings.writes, isEmpty);
  });

  testWidgets('an own assistant on this machine is sent a private studyset '
      'without a warning; one elsewhere on the network is not (D9)', (
    tester,
  ) async {
    assistants.offer = const AssistantsOffer(ownKeys: true);
    settings.receiveRemoteRow(
      'settings-own',
      encodeSettingsPayload(
        const PersonSettings(
          ownAssistants: [
            OwnAssistant(
              id: 'local',
              name: 'Local',
              protocol: LlmProtocol.openai,
              baseUrl: 'http://127.0.0.1:11434/v1',
              model: 'qwen3',
              apiKey: '',
            ),
            OwnAssistant(
              id: 'desk',
              name: 'Desk',
              protocol: LlmProtocol.openai,
              baseUrl: 'http://192.168.1.20:11434/v1',
              model: 'qwen3',
              apiKey: '',
            ),
          ],
        ),
      ),
    );
    await showApp(tester, location: RoutePaths.studyset('diary'));
    await unfold(tester);
    expect(find.text('Ask Local…'), findsOneWidget);
    await choose(tester, ['Studyset: Diary']);
    llm.replyText('A diary.');

    await ask(tester, 'What is this?');

    expect(find.textContaining('Send a private studyset'), findsNothing);
    expect(llm.sent, hasLength(1));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await unfold(tester);
    await tester.tap(find.byTooltip('Who answers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await choose(tester, ['Studyset: Diary']);
    await ask(tester, 'And this?');

    expect(find.text('Send a private studyset to Desk?'), findsOneWidget);
    expect(
      find.textContaining('goes straight to 192.168.1.20'),
      findsOneWidget,
    );
    expect(find.text("The provider's terms"), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(llm.sent, hasLength(1));
  });

  testWidgets("the studyset's privacy lists the assistants it may go to, "
      'and takes one back (D17)', (tester) async {
    settings.receiveRemoteRow(
      'settings-agreed',
      encodeSettingsPayload(
        const PersonSettings(
          privateAgreements: {
            'diary': {'assistant:claude', 'assistant:gone'},
          },
        ),
      ),
    );
    await showApp(tester, location: RoutePaths.library);

    await tester.tap(find.byTooltip('Private'));
    await tester.pumpAndSettle();
    await openCommunity(tester);
    expect(find.text('“Diary” is private'), findsOneWidget);
    expect(find.text('Assistants it may go to'), findsOneWidget);
    expect(find.text('Claude'), findsOneWidget);
    expect(find.text('An assistant no longer offered'), findsOneWidget);

    await tester.tap(find.text('Take back').first);
    await tester.pumpAndSettle();

    expect(find.text('Claude'), findsNothing);
    expect(lastSettings().privateAgreementsOf('diary'), {'assistant:gone'});
  });

  testWidgets("the studyset's privacy says whether what is written in it is "
      'checked, and takes the answer back, so it is asked again (ADR 0024)', (
    tester,
  ) async {
    settings.receiveRemoteRow(
      'settings-grammar',
      encodeSettingsPayload(
        const PersonSettings().withGrammarAnswer('diary', check: true),
      ),
    );
    await showApp(tester, location: RoutePaths.library);

    await tester.tap(find.byTooltip('Private'));
    await tester.pumpAndSettle();
    await openCommunity(tester);
    expect(find.text('Assistants it may go to'), findsNothing);
    expect(find.text('Spelling and grammar'), findsOneWidget);
    expect(
      find.text('Checked by learn.example.org as you write'),
      findsOneWidget,
    );

    await tester.tap(find.text('Take back'));
    await tester.pumpAndSettle();

    expect(find.text('Spelling and grammar'), findsNothing);
    expect(lastSettings().grammarAnswerOf('diary'), isNull);
  });

  testWidgets("the studyset's privacy says a declined check so, beside the "
      'assistants (ADR 0024)', (tester) async {
    settings.receiveRemoteRow(
      'settings-grammar',
      encodeSettingsPayload(
        const PersonSettings(
          privateAgreements: {
            'diary': {'assistant:claude'},
          },
        ).withGrammarAnswer('diary', check: false),
      ),
    );
    await showApp(tester, location: RoutePaths.library);

    await tester.tap(find.byTooltip('Private'));
    await tester.pumpAndSettle();
    await openCommunity(tester);
    expect(find.text('Claude'), findsOneWidget);
    expect(find.text('Not checked as you write'), findsOneWidget);
    expect(find.text('Take back'), findsNWidgets(2));
  });

  testWidgets('a follow-up sends the conversation again, so it asks again '
      'once the agreement was taken back (D17)', (tester) async {
    final conversations = ConversationRepository(kept);
    addTearDown(conversations.dispose);
    final id = await conversations.start(
      question: 'What is my diary about?',
      assistant: const AssistantRef(id: 'claude'),
      scope: const AssistantScope(studysetId: 'diary', partsFrom: {'diary'}),
    );
    await conversations.keep(id, [
      LlmMessage.user(const [
        LlmText('What is my diary about?'),
        LlmText('\n\nStudyset:\nDiary'),
      ]),
      LlmMessage.assistant(const [LlmText('Days.')]),
    ], LlmUsage.none);
    await showApp(tester);
    await tester.tap(find.byTooltip('Conversations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('What is my diary about?'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Ask more…'), 'Why?');
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byTooltip('Ask'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(warning), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(assistants.asked, isEmpty);
    expect(find.text('Why?'), findsOneWidget, reason: 'the question stays');
  });

  group('a card missed (D53) and what was written (D54)', () {
    /// Writes a card into [studysetId], as another device would have.
    Future<void> card(String studysetId, CardContent content) async {
      final repository = CardRepository(cards);
      addTearDown(repository.dispose);
      await repository.create(studysetId, content);
    }

    final word = CardContent(
      type: CardType.vocabulary,
      front: _paragraph('食べる'),
      back: RichContent.empty(),
      reading: 'たべる',
      meanings: const ['to eat'],
    );

    final drink = CardContent(
      type: CardType.vocabulary,
      front: _paragraph('飲む'),
      back: RichContent.empty(),
      reading: 'のむ',
      meanings: const ['to drink'],
    );

    /// Asks [question] about the card on screen, its front going along.
    Future<void> askAboutFront(WidgetTester tester, String question) async {
      await unfold(
        tester,
        tooltip: find.byTooltip(marked).evaluate().isEmpty ? 'Ask' : marked,
      );
      await openContext(tester);
      await tester.tap(find.textContaining('Front').last);
      await tester.pumpAndSettle();
      await closeContext(tester);
      await ask(tester, question);
    }

    /// Answers the card on screen with Perfect.
    Future<void> perfect(WidgetTester tester) async {
      await tester.tap(find.text('Show answer').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perfect').hitTestable());
      await tester.pumpAndSettle();
    }

    testWidgets('a conversation about a card ends once another card shows, '
        "folded away or not (the developer's, 1 Dec 2026)", (tester) async {
      await card('japanese', word);
      await card('japanese', drink);
      await showApp(tester, location: RoutePaths.study('japanese'));
      assistants.answers.add(_says('It means to eat.'));
      await askAboutFront(tester, 'Why?');
      await tester.drag(find.text('Claude').last, const Offset(0, 700));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back to the conversation'), findsOneWidget);

      await perfect(tester);

      expect(find.text('飲む', findRichText: true), findsWidgets);
      expect(find.byTooltip('Back to the conversation'), findsNothing);
      expect(find.byTooltip('Ask'), findsOneWidget);
      expect(kept.blanked, isEmpty, reason: 'kept in the history');
    });

    testWidgets("a private card's button is marked only once its content "
        'went to the assistant, and no longer on the next card (the '
        "developer's, 1 Dec 2026)", (tester) async {
      settings.receiveRemoteRow(
        'settings-agreed',
        encodeSettingsPayload(
          const PersonSettings(
            privateAgreements: {
              'diary': {'assistant:claude'},
            },
          ),
        ),
      );
      await card('diary', word);
      await card('diary', drink);
      await showApp(tester, location: RoutePaths.study('diary'));
      expect(find.byTooltip(marked), findsNothing);
      expect(find.byTooltip('Ask'), findsOneWidget);

      assistants.answers.add(_says('It means to eat.'));
      await askAboutFront(tester, 'Why?');
      expect(find.text(warning), findsNothing, reason: 'agreed before');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byTooltip(marked), findsOneWidget);

      await perfect(tester);
      expect(find.byTooltip(marked), findsNothing);
    });

    testWidgets("a copy's card, published, is never marked", (tester) async {
      settings.receiveRemoteRow(
        'settings-agreed',
        encodeSettingsPayload(
          const PersonSettings(
            privateAgreements: {
              'diary': {'assistant:claude'},
            },
          ),
        ),
      );
      await card(
        'diary',
        word.copyWith(
          published: const PublishedRef(
            publication: 'p',
            item: 'i',
            version: 1,
          ),
        ),
      );
      await showApp(tester, location: RoutePaths.study('diary'));
      assistants.answers.add(_says('It means to eat.'));
      await askAboutFront(tester, 'Why?');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byTooltip(marked), findsNothing);
    });

    testWidgets('rating a card Bad offers nothing (D53 dropped, the '
        "developer's, 27 Nov 2026)", (tester) async {
      await card('verbs', word);
      await showApp(tester, location: RoutePaths.study('japanese'));

      await tester.tap(find.text('Bad'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Explain'), findsNothing);
    });

    testWidgets('another rating offers nothing', (tester) async {
      await card('japanese', word);
      await showApp(tester, location: RoutePaths.study('japanese'));

      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('without an assistant, Bad offers nothing', (tester) async {
      assistants.offer = AssistantsOffer.none;
      await card('japanese', word);
      await showApp(tester, location: RoutePaths.study('japanese'));

      await tester.tap(find.text('Bad'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a reading typed wrong asks why it is wrong; one typed right '
        'asks nothing', (tester) async {
      await card('japanese', word);
      final repository = SettingsRepository(settings);
      addTearDown(repository.dispose);
      await repository.update(
        (each) => each.withStudy(const StudyOptions(typeReadings: true)),
      );
      await showApp(tester, location: RoutePaths.study('japanese'));
      assistants.answers.add(_says('Masu is the polite form.'));

      await tester.enterText(find.byType(TextField).first, 'tabemasu');
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Why?'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final (_, request) = assistants.asked.single;
      expect(request.system, contains('They got this card wrong'));
      expect(
        _asked(request),
        startsWith("I typed “たべます”. Why isn't that right?"),
      );
      expect(
        find.text('Masu is the polite form.', findRichText: true),
        findsOneWidget,
      );
    });
  });
  group('attached files (D67)', () {
    Uint8List bytesOf(String text) => Uint8List.fromList(utf8.encode(text));

    testWidgets('+ attaches a text file and a photo, shown above the '
        'question and sent after it, an image only to an assistant reading '
        'images; one taken off stays behind', (tester) async {
      assistants.offer = AssistantsOffer(assistants: [_seeing]);
      await showApp(tester);
      picker.nextMany = [
        (name: 'notes.md', bytes: bytesOf('て joins clauses.')),
        (name: 'board.png', bytes: bytesOf('a photo')),
        (name: 'song.mp3', bytes: bytesOf('ID3')),
      ];

      await tester.tap(find.byTooltip('Attach a photo or file'));
      await tester.pumpAndSettle();
      // As Claude's sheet has them (the developer's review of 3 Nov 2026).
      final tiles = [
        for (final tile in ['Camera', 'Photos', 'Files'])
          tester.getRect(find.text(tile)),
      ];
      expect(tiles[0].center.dy, tiles[1].center.dy);
      expect(tiles[1].center.dy, tiles[2].center.dy);
      expect(tiles[0].left, lessThan(tiles[1].left));
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();
      expect(find.text('Camera'), findsNothing, reason: 'the sheet closed');

      expect(picker.asked.single, containsAll(['png', 'pdf', 'md']));
      expect(find.text('notes.md'), findsOneWidget);
      expect(find.text('board.png'), findsOneWidget);
      expect(
        find.textContaining("song.mp3 can't go along"),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Ask'),
        findsWidgets,
        reason: 'files alone are enough to ask',
      );

      // The snack bar gone first: it floats over the field.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      picker.nextMany = [(name: 'extra.txt', bytes: bytesOf('Not this.'))];
      await add(tester, 'Files');
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(InputChip, 'extra.txt'),
          matching: find.byIcon(LucideIcons.x),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('extra.txt'), findsNothing);

      assistants.answers.add(_says('Your notes and a whiteboard.'));
      await ask(tester, 'What did I send?');

      final request = assistants.asked.single.$2;
      final asked = _asked(request);
      expect(asked, startsWith('What did I send?'));
      expect(
        asked,
        contains('The attached file “notes.md”:\nて joins clauses.'),
      );
      expect(asked, contains('The attached file “board.png”:\n'));
      expect(asked, isNot(contains('Not this.')));
      expect(
        request.messages.last.parts.whereType<LlmImage>().single.bytes,
        bytesOf('a photo'),
      );
      expect(request.system, contains('files they attach'));
      expect(
        find.text('Your notes and a whiteboard.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets("+'s Camera takes a photo and Photos picks some, each "
        'shown above the question; a desktop has no Camera; what goes '
        "along is chosen from +'s sheet too", (tester) async {
      assistants.offer = AssistantsOffer(assistants: [_seeing]);
      await showApp(tester);
      photos
        ..taken = (name: 'taken.jpg', bytes: bytesOf('a board'))
        ..picked = [
          (name: 'one.jpg', bytes: bytesOf('one')),
          (name: 'two.png', bytes: bytesOf('two')),
        ];

      await add(tester, 'Camera');
      await add(tester, 'Photos');

      expect(photos.asked, ['camera', 'photos']);
      for (final name in ['taken.jpg', 'one.jpg', 'two.png']) {
        expect(find.widgetWithText(InputChip, name), findsOneWidget);
      }

      await tester.tap(find.byTooltip('Attach a photo or file'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('What goes along').last);
      await tester.pumpAndSettle();
      expect(find.text('How far it looks'), findsOneWidget);
    });

    testWidgets('a desktop offers no Camera', (tester) async {
      assistants.offer = AssistantsOffer(assistants: [_seeing]);
      photos.hasCamera = false;
      await showApp(tester);
      await tester.tap(find.byTooltip('Attach a photo or file'));
      await tester.pumpAndSettle();
      expect(find.text('Camera'), findsNothing);
      expect(find.text('Photos'), findsOneWidget);
      expect(find.text('Files'), findsOneWidget);
    });

    testWidgets('an assistant reading no images is offered files alone, '
        'and says why a picture picked anyway stays behind', (tester) async {
      await showApp(tester);
      picker.next = (name: 'board.png', bytes: bytesOf('a photo'));

      await tester.tap(find.byTooltip('Attach a file'));
      await tester.pumpAndSettle();
      expect(find.text('Camera'), findsNothing);
      expect(find.text('Photos'), findsNothing);
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();

      expect(picker.asked.single, isNot(contains('png')));
      expect(
        find.text('board.png is an image, and Claude reads none.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(InputChip, 'board.png'), findsNothing);
    });

    testWidgets('a follow-up takes files too, and its microphone writes '
        'into it', (tester) async {
      await showApp(tester);
      assistants.answers
        ..add(_says('It joins.'))
        ..add(_says('Lines one and two.'));
      await ask(tester, 'Why て-form?');

      Finder inSheet(String tooltip) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byTooltip(tooltip),
      );
      await tester.tap(inSheet('Speak your question'));
      await tester.pump();
      speech.say('And these?');
      await tester.pump();
      await tester.tap(inSheet('Stop listening'));
      await tester.pump();
      expect(
        find.widgetWithText(TextField, 'And these?'),
        findsOneWidget,
        reason: 'dictated into it',
      );

      picker.next = (name: 'lines.txt', bytes: bytesOf('One.\nTwo.'));
      await add(
        tester,
        'Files',
        tooltip: 'Attach a file',
        within: find.byType(BottomSheet),
      );
      expect(find.widgetWithText(InputChip, 'lines.txt'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byTooltip('Ask'),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final asked = _asked(assistants.asked.last.$2);
      expect(asked, 'And these?\n\nThe attached file “lines.txt”:\nOne.\nTwo.');
      expect(find.widgetWithText(InputChip, 'lines.txt'), findsNothing);
    });
  });

  group('images (D12)', () {
    /// Writes a card into Verbs with a picture of a bowl on its front, as
    /// another device would have; its id.
    Future<String> picturedCard() async {
      final assets = AssetRepository(
        assetGateway,
        FakeFileServerGateway(),
        assetFiles,
        FakeAssetSealing(),
      );
      addTearDown(assets.dispose);
      final image = await assets.add(
        Uint8List.fromList(utf8.encode('a bowl of rice')),
        fileName: 'bowl.png',
        mimeType: 'image/png',
        studysetId: null,
      );
      final repository = CardRepository(cards);
      addTearDown(repository.dispose);
      return await repository.create(
        'verbs',
        CardContent(
          front: RichContent({
            'document': {
              'type': 'page',
              'children': [
                {
                  'type': 'paragraph',
                  'data': {
                    'delta': [
                      {'insert': '飯'},
                    ],
                  },
                },
                {
                  'type': 'image',
                  'data': {'url': 'asset:$image'},
                },
              ],
            },
          }),
          back: RichContent.plain('rice, a meal'),
        ),
      );
    }

    List<LlmImage> imagesIn(LlmRequest request) => [
      for (final message in request.messages)
        ...message.parts.whereType<LlmImage>(),
    ];

    testWidgets("a card's image is offered to an assistant reading images, "
        'and goes along once chosen', (tester) async {
      assistants.offer = AssistantsOffer(assistants: [_seeing]);
      await picturedCard();
      await showApp(tester, location: RoutePaths.study('japanese'));
      await unfold(tester);

      await choose(tester, ['Image 1']);
      assistants.answers.add(_says('A bowl of rice.'));
      await ask(tester, 'What is this?');

      final request = assistants.asked.single.$2;
      expect(imagesIn(request).single.bytes, utf8.encode('a bowl of rice'));
      expect(find.text('A bowl of rice.', findRichText: true), findsOneWidget);
    });

    testWidgets('an assistant not reading images is offered none', (
      tester,
    ) async {
      await picturedCard();
      await showApp(tester, location: RoutePaths.study('japanese'));
      await unfold(tester);
      await openContext(tester);

      expect(find.text('Image 1'), findsNothing);
      expect(find.textContaining('Front'), findsOneWidget);
    });

    testWidgets('an image the model asks to see is shown to it only once '
        'the person approves it in the conversation', (tester) async {
      assistants.offer = AssistantsOffer(assistants: [_seeing]);
      final card = await picturedCard();
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await unfold(tester);
      await choose(tester, ['This studyset with its topics']);
      assistants.answers
        ..add([
          LlmFinished(
            message: LlmMessage.assistant([
              LlmToolCall(
                id: 'call-1',
                name: 'view_card_image',
                input: {'id': card, 'number': 1},
              ),
            ]),
            stop: LlmStop.toolCalls,
            usage: const LlmUsage(inputTokens: 10, outputTokens: 5),
          ),
        ])
        ..add(_says('Your card shows a bowl of rice.'));

      await ask(tester, 'What does my card about 飯 show?');

      expect(
        find.text('Seeing asks to see image 1 of the card “飯”.'),
        findsOneWidget,
      );
      expect(assistants.asked, hasLength(1), reason: 'nothing sent meanwhile');

      await tester.tap(find.text('Show it'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Show it'), findsNothing);
      expect(
        imagesIn(assistants.asked.last.$2).single.bytes,
        utf8.encode('a bowl of rice'),
      );
      expect(find.text('Was shown an image you approved'), findsOneWidget);
      expect(
        find.text('Your card shows a bowl of rice.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets("Don't show tells the model so, and shows it nothing", (
      tester,
    ) async {
      assistants.offer = AssistantsOffer(assistants: [_seeing]);
      final card = await picturedCard();
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await unfold(tester);
      await choose(tester, ['This studyset with its topics']);
      assistants.answers
        ..add([
          LlmFinished(
            message: LlmMessage.assistant([
              LlmToolCall(
                id: 'call-1',
                name: 'view_card_image',
                input: {'id': card, 'number': 1},
              ),
            ]),
            stop: LlmStop.toolCalls,
            usage: const LlmUsage(inputTokens: 10, outputTokens: 5),
          ),
        ])
        ..add(_says('I cannot see it.'));

      await ask(tester, 'What does my card show?');
      await tester.tap(find.text("Don't show"));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(imagesIn(assistants.asked.last.$2), isEmpty);
      expect(find.text('Was not shown an image'), findsOneWidget);
    });
  });
}

/// Taps the Share sheet's Community row (Halkyon's ADR 0044, D29), which
/// explains and changes what the instance sees of the studyset.
Future<void> openCommunity(WidgetTester tester) async {
  await tester.tap(find.widgetWithIcon(ListTile, LucideIcons.chevronRight));
  await tester.pumpAndSettle();
}

/// Presses Ctrl+J, the assistant's shortcut.
Future<void> pressCtrlJ(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}
