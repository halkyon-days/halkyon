import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:material_ui/material_ui.dart' hide Card;

import '../../support/fake_pdf_engine.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

// Flashcards an assistant proposes (ADR 0021, D55, D56): from a text
// pasted in Add material, a note or a PDF's page, in a sheet where they are
// chosen, changed and added; a private studyset's content only once agreed
// to go, and nothing offered without an assistant.

OfferedAssistant _claude() => OfferedAssistant(
  id: 'claude',
  name: 'Claude',
  protocol: 'anthropic',
  host: 'api.anthropic.com',
  model: 'claude-sonnet',
  agreedAt: DateTime.utc(2026, 10, 25),
);

/// The model proposing [cards], front and back.
List<LlmEvent> _proposes(List<(String, String)> cards) => [
  LlmFinished(
    message: LlmMessage.assistant([
      LlmToolCall(
        id: 'call-1',
        name: 'propose_cards',
        input: {
          'cards': [
            for (final (front, back) in cards) {'front': front, 'back': back},
          ],
        },
      ),
    ]),
    stop: LlmStop.toolCalls,
    usage: const LlmUsage(inputTokens: 10, outputTokens: 5),
  ),
];

/// The text of the question [request] asked.
String _sent(LlmRequest request) =>
    (request.messages.single.parts.single as LlmText).text;

void main() {
  late FakeAssistantGateway assistants;
  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;
  late FakeNoteGateway noteGateway;
  late FakePdfSourceGateway pdfGateway;
  late FakeAssetGateway assetGateway;
  late MemoryFileCache files;
  late FakePdfEngine engine;

  setUp(() {
    assistants = FakeAssistantGateway()
      ..offer = AssistantsOffer(assistants: [_claude()]);
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..receiveRemoteChange(
        'diary',
        encodeStudysetPayload(StudysetContent.titled('Diary')),
        position: 'a1',
        isPrivate: true,
      );
    cardGateway = FakeCardGateway();
    noteGateway = FakeNoteGateway();
    pdfGateway = FakePdfSourceGateway();
    assetGateway = FakeAssetGateway();
    files = MemoryFileCache();
    engine = FakePdfEngine();
  });

  Future<void> showApp(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        assistantGateway: assistants,
        studysetGateway: studysets,
        cardGateway: cardGateway,
        noteGateway: noteGateway,
        pdfGateway: pdfGateway,
        assetGateway: assetGateway,
        assetFiles: files,
        pdfEngine: engine,
      ),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Taps [text] and lets what it opens show.
  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    // A menu item acts in the frame after its menu closes.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// The cards of [studysetId], each front and back.
  Future<List<(String, String)>> cardsOf(String studysetId) async {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    return [
      for (final card in await cards.cardsOf(studysetId))
        (
          card.content.front.plainText.trim(),
          card.content.back.plainText.trim(),
        ),
    ];
  }

  /// Shows a note of Japanese's holding [text], for its flashcards.
  Future<void> showNote(WidgetTester tester, String text) async {
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    final (:noteId, revisionId: _) = await notes.create(
      'japanese',
      NoteContent(title: 'Verbs', body: RichContent.plain(text)),
    );
    await showApp(tester, RoutePaths.note('japanese', noteId));
  }

  testWidgets("a note's proposed flashcards: every one chosen, changed or "
      'left out, and those chosen added', (tester) async {
    await showNote(tester, '食べる means to eat.');
    assistants.answers.add(
      _proposes([('食べる', 'to eat'), ('飲む', 'to drink'), ('見る', 'to see')]),
    );

    await tapAndSettle(tester, find.byTooltip('Flashcards from this note'));

    expect(find.text('Flashcards by Claude'), findsOneWidget);
    expect(_sent(assistants.asked.single.$2), 'Verbs\n\n食べる means to eat.');
    expect(find.text('Add 3 flashcards'), findsOneWidget);

    await tester.tap(find.text('飲む'));
    await tester.pump();
    expect(find.text('Add 2 flashcards'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Edit flashcard').last);
    await tester.enterText(
      find.widgetWithText(TextField, 'to see'),
      'to see, to look',
    );
    await tester.pump();
    await tapAndSettle(tester, find.text('Save'));
    await tapAndSettle(tester, find.text('Add 2 flashcards'));

    expect(find.text('2 flashcards added'), findsOneWidget);
    expect(await cardsOf('japanese'), [
      ('食べる', 'to eat'),
      ('見る', 'to see, to look'),
    ]);
    expect(
      {
        for (final revision in cardGateway.written)
          cardOriginOf(revision.payload),
      },
      {assistantCardOrigin},
    );
  });

  testWidgets('none proposed says so, and Try again asks once more', (
    tester,
  ) async {
    await showNote(tester, 'Some text.');
    assistants.answers
      ..add([
        LlmFinished(
          message: LlmMessage.assistant(const [LlmText('No cards here.')]),
          stop: LlmStop.end,
          usage: LlmUsage.none,
        ),
      ])
      ..add(_proposes([('Q', 'A')]));
    await tapAndSettle(tester, find.byTooltip('Flashcards from this note'));

    expect(find.text('Claude proposed no flashcards.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Try again'));

    expect(find.text('Add 1 flashcard'), findsOneWidget);
    expect(assistants.asked, hasLength(2));
  });

  testWidgets("a note's flashcards come from its title and text; a private "
      "studyset's note goes only once agreed to", (tester) async {
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    final (:noteId, revisionId: _) = await notes.create(
      'diary',
      NoteContent(title: 'Kana', body: RichContent.plain('あ is a.')),
    );
    await showApp(tester, RoutePaths.note('diary', noteId));
    assistants.answers.add(_proposes([('あ', 'a')]));

    await tapAndSettle(tester, find.byTooltip('Flashcards from this note'));
    expect(find.text('Send a private studyset to Claude?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Send'));

    expect(_sent(assistants.asked.single.$2), 'Kana\n\nあ is a.');
    await tapAndSettle(tester, find.text('Add 1 flashcard'));
    expect(await cardsOf('diary'), [('あ', 'a')]);
  });

  testWidgets("a PDF's flashcards come from the page shown, or the text "
      'selected, tied to the page', (tester) async {
    final assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      files,
      FakeAssetSealing(),
    );
    final pdfs = fakePdfSources(pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await assets.dispose();
    });
    final id = (await pdfs.import(
      'japanese',
      bytes: Uint8List.fromList(utf8.encode('%PDF-1.7 pages:4')),
      fileName: 'Grammar.pdf',
    ) as PdfImported).id;
    engine.texts[1] = 'は marks the topic.';
    await showApp(tester, RoutePaths.pdf(id));
    assistants.answers
      ..add(_proposes([('は', 'the topic')]))
      ..add(_proposes([('が', 'the subject')]));

    await tapAndSettle(tester, find.text('From this page'));
    expect(_sent(assistants.asked.single.$2), 'は marks the topic.');
    await tapAndSettle(tester, find.text('Add 1 flashcard'));

    engine.select('が marks the subject.');
    await tester.pump();
    await tapAndSettle(tester, find.text('From the selection'));
    expect(_sent(assistants.asked.last.$2), 'が marks the subject.');
    await tapAndSettle(tester, find.text('Add 1 flashcard'));

    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    expect(
      [for (final card in await cards.cardsOf('japanese')) card.content.source],
      [(pdfId: id, page: 1), (pdfId: id, page: 1)],
    );
  });

  testWidgets('Add material offers no flashcards from a text (the '
      "developer's review of 4 Nov 2026): a note's, a page's are enough", (
    tester,
  ) async {
    await showApp(tester, RoutePaths.studyset('japanese'));
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    expect(find.text('Flashcards from a text'), findsNothing);
  });

  testWidgets('nothing offers flashcards without an assistant', (
    tester,
  ) async {
    assistants.offer = AssistantsOffer.none;
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    final (:noteId, revisionId: _) = await notes.create(
      'japanese',
      NoteContent(title: 'Kana', body: RichContent.plain('あ is a.')),
    );
    await showApp(tester, RoutePaths.note('japanese', noteId));
    expect(find.byTooltip('Flashcards from this note'), findsNothing);
  });
}
