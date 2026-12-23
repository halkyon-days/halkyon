import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

/// What a member of a shared studyset may do in it (Halkyon's ADR 0044,
/// D35, D36): a Viewer opens cards and notes read-only and is offered
/// nothing that writes; nobody buries or reports a card every member
/// shares; in the person's own studyset, all of it as before.
void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;
  late FakeNoteGateway noteGateway;
  late String cardId;
  late String noteId;
  late FakeFeedbackWriteGateway written;

  setUp(() async {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    written = FakeFeedbackWriteGateway();
    cardGateway = FakeCardGateway();
    noteGateway = FakeNoteGateway();
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    cardId = await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('Capital of Japan?'),
        back: RichContent.plain('Tokyo'),
      ),
    );
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    noteId = (await notes.create(
      'japanese',
      NoteContent(title: 'Particles', body: RichContent.plain('は')),
    )).noteId;
  });

  Future<void> showApp(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        noteGateway: noteGateway,
        feedbackWriteGateway: written,
        feedbackEnvelopes: FakeFeedbackEnvelopes(
          spaces: {'japanese': 'space-1'},
        ),
      ),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// The options of the card's row in the Flashcards tab, opened.
  Future<void> openCardOptions(WidgetTester tester) async {
    await showApp(tester, RoutePaths.studyset('japanese'));
    await tester.tap(find.text('Flashcards'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CardTile),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
  }

  void shared({required bool viewOnly}) =>
      studysets.shared['japanese'] = (space: 'space-1', viewOnly: viewOnly);

  testWidgets("a Viewer's card offers its info alone", (tester) async {
    shared(viewOnly: true);
    await openCardOptions(tester);

    expect(find.text('More info'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Bury until tomorrow'), findsNothing);
    expect(find.text('Report an error'), findsNothing);
  });

  testWidgets("an Editor's card is edited and deleted, never buried or "
      'reported for everyone', (tester) async {
    shared(viewOnly: false);
    await openCardOptions(tester);

    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Bury until tomorrow'), findsNothing);
    expect(find.text('Report an error'), findsNothing);
  });

  testWidgets("the person's own card offers all of it", (tester) async {
    await openCardOptions(tester);

    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Bury until tomorrow'), findsOneWidget);
    expect(find.text('Report an error'), findsOneWidget);
  });

  testWidgets('a Viewer opens a card read-only, adding none', (tester) async {
    shared(viewOnly: true);
    await showApp(tester, RoutePaths.card('japanese', cardId));

    expect(
      find.text('You can view and study this, not change it.'),
      findsOneWidget,
    );
    expect(find.text('New flashcard'), findsNothing);
    expect(find.byTooltip('More actions'), findsNothing);
    expect(find.byType(RichContentEditor), findsNothing);
    expect(
      find.textContaining('Capital of Japan?', findRichText: true),
      findsWidgets,
    );
  });

  testWidgets('a Viewer opens a note read-only', (tester) async {
    shared(viewOnly: true);
    await showApp(tester, RoutePaths.note('japanese', noteId));

    expect(
      find.text('You can view and study this, not change it.'),
      findsOneWidget,
    );
    expect(find.byType(RichContentEditor), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).readOnly,
      isTrue,
    );
  });

  /// Sends the suggestion begun, saying [why].
  Future<void> send(WidgetTester tester, String why) async {
    await tester.tap(find.text('Send suggestion'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, why);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();
  }

  testWidgets('a Viewer suggests a change to a card, which changes nothing '
      'of it, to the owner and editors', (tester) async {
    shared(viewOnly: true);
    await showApp(tester, RoutePaths.card('japanese', cardId));

    await tester.tap(find.text('Suggest a change'));
    await tester.pumpAndSettle();
    // Its fields write, into the suggestion alone.
    expect(
      tester.widget<StudysetAccess>(find.byType(StudysetAccess).last).viewOnly,
      isFalse,
    );
    expect(
      find.textContaining('nothing changes until', findRichText: true),
      findsOneWidget,
    );

    await send(tester, 'Spelled with kanji?');

    final thread = written.threads.single;
    expect(thread.space, 'space-1');
    expect(thread.json['target'], {
      'kind': 'card',
      'item': cardId,
      'version': 0,
    });
    expect(thread.json['body'], 'Spelled with kanji?');
    expect(find.text('Suggestion sent.'), findsOneWidget);
    // Back to reading it, unchanged.
    expect(
      tester.widget<StudysetAccess>(find.byType(StudysetAccess).last).viewOnly,
      isTrue,
    );
    expect(find.text('Suggest a change'), findsOneWidget);
  });

  testWidgets("a Viewer's changed note title goes as a suggestion; "
      'cancelled, nothing goes', (tester) async {
    shared(viewOnly: true);
    await showApp(tester, RoutePaths.note('japanese', noteId));

    await tester.tap(find.text('Suggest a change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).readOnly,
      isTrue,
    );

    await tester.tap(find.text('Suggest a change'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Particles は and が');
    await tester.pump();
    await send(tester, '');

    final thread = written.threads.single;
    expect(thread.json['target'], {
      'kind': 'note',
      'item': noteId,
      'version': 0,
    });
    expect(
      (thread.json['proposed']! as Map<String, Object?>)['title'],
      'Particles は and が',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'Particles',
    );
  });

  testWidgets("a Viewer's studyset offers to suggest a flashcard or a note, "
      'never to add one', (tester) async {
    shared(viewOnly: true);
    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(find.text('Add material'), findsNothing);
    await tester.tap(find.text('Suggest material'));
    await tester.pumpAndSettle();

    expect(find.text('Suggest a flashcard'), findsOneWidget);
    expect(find.text('Suggest a note'), findsOneWidget);
    expect(find.text('Create flashcards'), findsNothing);
    expect(find.text('Create a note'), findsNothing);
  });

  testWidgets('an Editor adds material, suggesting none', (tester) async {
    shared(viewOnly: false);
    await showApp(tester, RoutePaths.studyset('japanese'));

    expect(find.text('Add material'), findsOneWidget);
    expect(find.text('Suggest material'), findsNothing);
  });

  /// Opens what a Viewer suggests anew from the studyset's menu: [item],
  /// "Suggest a flashcard" or "Suggest a note".
  Future<void> suggestNew(WidgetTester tester, String item) async {
    shared(viewOnly: true);
    await showApp(tester, RoutePaths.studyset('japanese'));
    await tester.tap(find.text('Suggest material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets("a Viewer's new note goes as a suggestion for the studyset, "
      'which it joins only once taken in', (tester) async {
    await suggestNew(tester, 'Suggest a note');

    // Suggesting from the start, with nothing to change.
    expect(
      find.textContaining('suggesting something new', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Suggest a change'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Particles が');
    await tester.pump();
    await send(tester, 'The other particle.');

    final thread = written.threads.single;
    expect(thread.space, 'space-1');
    expect(thread.json['target'], {
      'kind': 'newNote',
      'item': 'japanese',
      'version': 0,
    });
    expect(
      (thread.json['proposed']! as Map<String, Object?>)['title'],
      'Particles が',
    );
    // Nothing added; back at the studyset.
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    expect(await notes.notesOf('japanese'), hasLength(1));
    expect(find.text('Suggest material'), findsOneWidget);
  });

  testWidgets("a Viewer's new flashcard goes as a suggestion; cancelled, "
      'nothing goes and nothing is added', (tester) async {
    await suggestNew(tester, 'Suggest a flashcard');
    expect(
      find.textContaining('suggesting something new', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(written.threads, isEmpty);
    expect(find.text('Suggest material'), findsOneWidget);

    await tester.tap(find.text('Suggest material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suggest a flashcard'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await send(tester, 'A card on Kyoto.');

    expect(written.threads.single.json['target'], {
      'kind': 'newCard',
      'item': 'japanese',
      'version': 0,
    });
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    expect(await cards.cardsIn(['japanese']), hasLength(1));
    expect(find.text('Suggest material'), findsOneWidget);
  });

  testWidgets("a shared studyset's menu no longer lists its suggestions: "
      "they come from the people they're from (ADR 0065, D17)", (
    tester,
  ) async {
    shared(viewOnly: false);
    await showApp(tester, RoutePaths.studyset('japanese'));

    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Suggestions'), findsNothing);
  });
}
