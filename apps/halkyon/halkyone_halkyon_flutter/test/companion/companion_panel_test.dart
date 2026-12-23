import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_sessions.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_sent_passages.dart';
import '../support/test_dependencies.dart';

/// The reading companion's panel (Halkyon's ADR 0047, D3, D6, step 4a):
/// text sent from a page by the right-click menu goes to a flashcard's
/// question or answer, or to a note, made in the studyset read for and tied
/// to the passage, in the web source suggested for the page or a new one.
void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;
  late FakeNoteGateway noteGateway;
  late FakePdfSourceGateway pdfGateway;
  late MemoryDocumentShelf shelf;
  late FakeSentPassages sent;

  setUp(() async {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'go',
        encodeStudysetPayload(StudysetContent.titled('Go')),
      )
      ..receiveRemoteChange(
        'rust',
        encodeStudysetPayload(StudysetContent.titled('Rust')),
      );
    cardGateway = FakeCardGateway();
    noteGateway = FakeNoteGateway();
    pdfGateway = FakePdfSourceGateway();
    shelf = MemoryDocumentShelf();
    await shelf.document('companion.json').write('{"studyset":"go"}');
    sent = FakeSentPassages();
  });

  /// The studyset's web sources and files, as the app stores them.
  PdfSourceRepository pdfs() {
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final repository = fakePdfSources(pdfGateway, assets);
    addTearDown(() async {
      await repository.dispose();
      await assets.dispose();
    });
    return repository;
  }

  Future<void> pumpCompanion(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppFrameScope(
        frame: halkyonFrame,
        child: AppScope(
          dependencies: testDependencies(
            studysetGateway: studysets,
            cardGateway: cardGateway,
            noteGateway: noteGateway,
            pdfGateway: pdfGateway,
            chosenStudyset: shelf.document('companion.json'),
          ),
          child: CompanionSessions(sent: sent),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> send(
    WidgetTester tester,
    SentTarget target,
    String text, {
    String address = 'https://example.org/go/ch10.html',
    String? title = 'Concurrency · Learning Go',
  }) async {
    sent.send(
      SentPassage(
        id: '${sent.count}',
        target: target,
        text: text,
        address: address,
        title: title,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('says how to send text while nothing is sent yet', (
    tester,
  ) async {
    await pumpCompanion(tester);

    expect(
      find.text(
        'Select text on a page, right-click it and send it to a question, '
        'an answer or a note.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('text sent to the question starts a flashcard beside the '
      'page; Create makes it, tied to the passage, in a new web source '
      'titled after the page', (tester) async {
    await pumpCompanion(tester);

    await send(tester, SentTarget.question, 'What is a goroutine?');
    expect(find.text('Concurrency · Learning Go'), findsOneWidget);
    expect(find.text('example.org/go/ch10.html'), findsOneWidget);
    expect(find.text('New web source'), findsOneWidget);
    expect(
      find.textContaining('What is a goroutine?', findRichText: true),
      findsOneWidget,
    );
    await send(tester, SentTarget.answer, 'A lightweight thread');

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    final sources = await pdfs().sourcesOf('go');
    expect(sources, hasLength(1));
    final source = sources.single;
    expect(source.content.kind, FileKind.web);
    expect(source.content.title, 'Concurrency · Learning Go');
    expect(source.content.address, 'https://example.org/go/');
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    final card = (await cards.cardsOf('go')).single;
    expect(card.content.front.plainText, contains('What is a goroutine?'));
    expect(card.content.back.plainText, contains('A lightweight thread'));
    expect(card.content.web, (
      webId: source.id,
      address: 'https://example.org/go/ch10.html',
      quote: 'A lightweight thread',
    ));
    expect(find.text('Flashcard created'), findsOneWidget);
  });

  testWidgets("a page within a web source's address is suggested to go to "
      'it, and the card made goes there, no source added', (tester) async {
    final book = await pdfs().add(
      'go',
      PdfSourceContent.web(
        title: 'Learning Go',
        address: 'https://example.org/go/',
      ),
    );
    await pumpCompanion(tester);

    await send(tester, SentTarget.question, 'What is a channel?');
    await send(tester, SentTarget.answer, 'A typed conduit');
    expect(find.text('Learning Go'), findsOneWidget);
    expect(find.text('New web source'), findsNothing);
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(await pdfs().sourcesOf('go'), hasLength(1));
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    expect((await cards.cardsOf('go')).single.content.web?.webId, book);
  });

  testWidgets('another web source can be picked in place of the one '
      'suggested', (tester) async {
    final repository = pdfs();
    await repository.add(
      'go',
      PdfSourceContent.web(
        title: 'Learning Go',
        address: 'https://example.org/go/',
      ),
    );
    final blog = await repository.add(
      'go',
      PdfSourceContent.web(
        title: 'The Go Blog',
        address: 'https://go.dev/blog/',
      ),
    );
    await pumpCompanion(tester);
    await send(tester, SentTarget.question, 'What is a channel?');
    await send(tester, SentTarget.answer, 'A typed conduit');

    await tester.tap(find.text('Learning Go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Go Blog').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    expect((await cards.cardsOf('go')).single.content.web?.webId, blog);
  });

  testWidgets('text sent to the note is a note tied to the passage', (
    tester,
  ) async {
    await pumpCompanion(tester);

    await send(tester, SentTarget.note, 'Do not communicate by sharing memory');
    await tester.enterText(
      find.byKey(const ValueKey('companion-note-title')),
      'Channels',
    );
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();

    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    final note = (await notes.notesOf('go')).single;
    expect(note.content.title, 'Channels');
    expect(
      note.content.body.plainText,
      contains('Do not communicate by sharing memory'),
    );
    expect(
      note.content.web?.quote,
      'Do not communicate by sharing memory',
    );
    expect(note.content.web?.webId, (await pdfs().sourcesOf('go')).single.id);
    expect(find.text('Note saved'), findsOneWidget);
  });

  testWidgets('text sent before a studyset is chosen waits for one', (
    tester,
  ) async {
    await shelf.document('companion.json').write('{}');
    await pumpCompanion(tester);

    await send(tester, SentTarget.question, 'What is a goroutine?');
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('What is a goroutine?', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('the studyset read for is changed from its card on top', (
    tester,
  ) async {
    await pumpCompanion(tester);

    await tester.tap(find.byKey(const ValueKey('chosen-studyset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rust'));
    await tester.pumpAndSettle();

    expect(await shelf.document('companion.json').read(), contains('rust'));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('chosen-studyset')),
        matching: find.text('Rust'),
      ),
      findsOneWidget,
    );
  });
}
