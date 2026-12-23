import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;
  late FakeFilePicker files;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'spanish',
        encodeStudysetPayload(StudysetContent.titled('Spanish vocab')),
      );
    cardGateway = FakeCardGateway();
    files = FakeFilePicker();
  });

  Future<void> showApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        files: files,
      ),
      location: RoutePaths.studyset('spanish'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Opens the studyset's Import content and chooses Flashcards.
  Future<void> openImport(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import content'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flashcards').last);
    await tester.pumpAndSettle();
  }

  Future<List<(String, String)>> stored() async {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    return [
      for (final card in await cards.cardsOf('spanish'))
        (
          card.content.front.plainText.trim(),
          card.content.back.plainText.trim(),
        ),
    ];
  }

  testWidgets('pasted lines become front/back cards at the end of the '
      'studyset, in order, marked as imported; the Flashcards tab shows '
      'them', (tester) async {
    await showApp(tester);
    await openImport(tester);
    expect(find.text('No cards found yet.'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Import'))
          .onPressed,
      isNull,
    );

    await tester.enterText(
      find.byType(TextField),
      'hola\thello\nadiós\tgoodbye\nno separator here',
    );
    await tester.pump();
    expect(find.text('2 cards ready to import.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(find.text('Imported 2 flashcards.'), findsOneWidget);
    expect(await stored(), [('hola', 'hello'), ('adiós', 'goodbye')]);
    expect(
      [
        for (final revision in await cardGateway.allRevisions())
          cardOriginOf(revision.payload),
      ],
      ['text', 'text'],
    );
    expect(find.text('hola'), findsOneWidget);
  });

  testWidgets('a CSV file fills the field and switches to commas', (
    tester,
  ) async {
    await showApp(tester);
    await openImport(tester);
    files.next = (
      name: 'words.csv',
      bytes: Uint8List.fromList(utf8.encode('"hello, friend",hola amigo\n')),
    );

    await tester.tap(find.text('Load a CSV or TSV file'));
    await tester.pumpAndSettle();

    expect(files.asked.single, ['csv', 'tsv', 'txt']);
    expect(find.text('1 card ready to import.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();
    expect(await stored(), [('hello, friend', 'hola amigo')]);
  });

  testWidgets('a file that holds no text says so', (tester) async {
    await showApp(tester);
    await openImport(tester);
    files.next = (
      name: 'words.csv',
      bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x00, 0x00, 0x1A]),
    );

    await tester.tap(find.text('Load a CSV or TSV file'));
    await tester.pumpAndSettle();

    expect(find.text("This file doesn't hold text."), findsOneWidget);
  });

  testWidgets('a file an older spreadsheet saved (Windows-1252, semicolons) '
      'is read as it is meant', (tester) async {
    await showApp(tester);
    await openImport(tester);
    // "Café;coffee" as Windows-1252.
    files.next = (
      name: 'words.csv',
      bytes: Uint8List.fromList([
        0x43,
        0x61,
        0x66,
        0xE9,
        0x3B,
        0x63,
        0x6F,
        0x66,
        0x66,
        0x65,
        0x65,
      ]),
    );

    await tester.tap(find.text('Load a CSV or TSV file'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Café;coffee'), findsOneWidget);
    expect(find.text('1 card ready to import.'), findsOneWidget);
  });
}
