import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_payload.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

/// A suggestion on screen (Halkyon's ADR 0065, D16, D17): the studyset as
/// the suggestion would leave it, in suggestion mode, with its bar, Accept
/// counting what is ticked, and walks through its flashcards, notes and
/// paths; and without ticks or buttons for anyone who doesn't decide.
void main() {
  late FakeStudysetGateway studysetGateway;
  late FakeFeedbackWriteGateway written;
  late FakeFeedbackServerGateway server;

  Map<String, Object?> json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  final defaultPack = DraftPack(
    studysetId: 'japanese',
    items: {
      'n-topic/studyset.json': {
        'id': 'n-topic',
        'position': 'a0',
        'payload': json(
          encodeStudysetPayload(StudysetContent.titled('Serverpod')),
        ),
      },
      'n-topic/cards/n-card.json': {
        'id': 'n-card',
        'position': 'a0',
        'payload': json(
          encodeCardPayload(
            CardContent(
              front: RichContent.plain('What is an endpoint?'),
              back: RichContent.plain('A class the app calls.'),
            ),
          ),
        ),
      },
      'notes/n-note.json': {
        'id': 'n-note',
        'position': 'a0',
        'payload': json(
          encodeNotePayload(
            NoteContent(
              title: 'Kana',
              body: RichContent.plain('Two scripts.'),
            ),
          ),
        ),
      },
      'paths/n-path/path.json': {
        'id': 'n-path',
        'position': 'a0',
        'payload': json(
          encodeLearningPathPayload(LearningPathContent.titled('First words')),
        ),
      },
      for (final (id, position, title) in [
        ('n-step-1', 'a0', 'Hello'),
        ('n-step-2', 'a1', 'Goodbye'),
      ])
        'paths/n-path/steps/$id.json': {
          'id': id,
          'position': position,
          'stepKind': 'info',
          'payload': json(
            encodeStepPayload(
              StepContent(
                title: title,
                body: RichContent.plain('$title, said.'),
                rightFeedback: RichContent.empty(),
                wrongFeedback: RichContent.empty(),
              ),
            ),
          ),
        },
    },
  );

  FeedbackThread threadOf({bool forMe = true, DraftPack? of}) {
    final pack = of ?? defaultPack;
    final bytes = encodeDraftPack(pack);
    server.draftFiles[('thread-1', 'a-pack')] = bytes;
    return FeedbackThread(
      threadId: 'thread-1',
      publicId: 'space-1',
      studysetTitle: 'Japanese',
      location: '',
      kind: FeedbackKind.draft,
      writer: const PublicPerson(
        handle: 'helper',
        displayName: 'Helper',
        agentOf: 'alice',
      ),
      target: const FeedbackTarget(
        kind: FeedbackTargetKind.studyset,
        item: 'japanese',
        version: 0,
      ),
      createdAt: DateTime.utc(2026, 11, 27),
      body: 'A topic on Serverpod.',
      space: 'space-1',
      studysetId: 'japanese',
      forMe: forMe,
      draft: DraftRef(
        pack: 'a-pack',
        sha256: sha256.convert(bytes).toString(),
        summary: DraftSummary.of(pack),
      ),
    );
  }

  late FakeNoteGateway noteRows;
  late String noteId;

  setUp(() async {
    noteRows = FakeNoteGateway();
    final notes = NoteRepository(noteRows);
    addTearDown(notes.dispose);
    noteId = (await notes.create(
      'japanese',
      NoteContent(
        title: 'Endpoints',
        body: RichContent.plain('An endpoint is a class.'),
      ),
    )).noteId;
    studysetGateway = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    written = FakeFeedbackWriteGateway();
    server = FakeFeedbackServerGateway();
  });

  Future<void> open(
    WidgetTester tester, {
    bool forMe = true,
    String? location,
    DraftPack? pack,
  }) async {
    server.gathered = [threadOf(forMe: forMe, of: pack)];
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysetGateway,
        noteGateway: noteRows,
        feedbackWriteGateway: written,
        feedbackServerGateway: server,
        feedbackEnvelopes: FakeFeedbackEnvelopes(
          spaces: {'japanese': 'space-1'},
        ),
      ),
      location: location ?? RoutePaths.draftReview('japanese', 'thread-1'),
      settle: false,
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  void wide(WidgetTester tester) {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Opens Changes and taps [label] in it.
  Future<void> fromChanges(WidgetTester tester, String label) async {
    await tester.tap(find.text('Changes'));
    await settle(tester);
    await tester.tap(find.text(label).last);
    await settle(tester);
  }

  testWidgets('opens the studyset as the suggestion would leave it: its '
      'bar, the new topic marked, everything ticked, no way back but Close, '
      'and no step from one change to the next', (tester) async {
    wide(tester);
    await open(tester);

    expect(find.text('Suggestion by Helper'), findsOneWidget);
    expect(find.text('6 changes'), findsOneWidget);
    expect(find.text('Accept 6'), findsOneWidget);
    expect(find.text('Serverpod'), findsWidgets);
    expect(find.text('New'), findsWidgets);
    expect(find.byTooltip('Close the suggestion'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.byTooltip('Previous change'), findsNothing);
    expect(find.byTooltip('Next change'), findsNothing);
    // Its material alone: neither progress nor a plan is in it.
    expect(find.text('Progress'), findsNothing);
    expect(find.text('Study plan'), findsNothing);
  });

  testWidgets('Accept writes what is ticked into the studyset, records it '
      'and closes', (tester) async {
    wide(tester);
    await open(tester);

    await tester.tap(find.text('Accept 6'));
    await settle(tester);

    final studysets = StudysetRepository(studysetGateway);
    addTearDown(studysets.dispose);
    expect(
      [for (final s in await studysets.all()) s.content.title],
      containsAll(['Japanese', 'Serverpod']),
    );
    expect(written.decisions.single.decision, FeedbackDecision.accepted);
    expect(find.text('6 items taken into the studyset'), findsOneWidget);
  });

  testWidgets("someone who doesn't decide sees it without ticks or buttons", (
    tester,
  ) async {
    wide(tester);
    await open(tester, forMe: false);

    expect(find.text('Suggestion by Helper'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
    expect(find.textContaining('Accept'), findsNothing);
    expect(find.text('Decline'), findsNothing);
  });

  testWidgets('its flashcards go one at a time, each with where it is and '
      'its mark; unticked there, Accept counts one less', (tester) async {
    wide(tester);
    await open(tester);

    await fromChanges(tester, 'Go through 1 flashcard');

    expect(find.text('Flashcards in this suggestion'), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('Japanese › Serverpod'), findsOneWidget);
    expect(
      find.text('What is an endpoint?', findRichText: true),
      findsWidgets,
    );
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    expect(find.text('Accept 5'), findsOneWidget);
  });

  testWidgets("a list's Go through takes that list's own items alone, as "
      'many as it marks', (tester) async {
    wide(tester);
    await open(tester);

    // The studyset's own flashcards: none suggested; its topic's one.
    await tester.tap(find.text('Flashcards').first);
    await settle(tester);
    expect(find.textContaining('Go through'), findsNothing);

    await tester.tap(find.text('Serverpod').first);
    await settle(tester);
    await tester.tap(find.text('Flashcards').last);
    await settle(tester);
    expect(find.text('Go through 1 flashcard'), findsOneWidget);
    // The card browser is the person's own cards, never the suggestion's.
    expect(find.text('Browse'), findsNothing);
    expect(find.byTooltip('Browse flashcards'), findsNothing);
  });

  testWidgets('its notes go one at a time, as they read', (tester) async {
    wide(tester);
    await open(tester);

    await fromChanges(tester, 'Go through 1 note');

    expect(find.text('Notes in this suggestion'), findsOneWidget);
    expect(find.text('Kana'), findsWidgets);
    expect(find.text('Two scripts.', findRichText: true), findsOneWidget);
  });

  testWidgets('a path is worked through as a learner would, each step '
      'marked with its tick, nothing to edit; the answers kept nowhere', (
    tester,
  ) async {
    wide(tester);
    await open(tester);

    await fromChanges(tester, 'First words');

    expect(find.text('The path itself'), findsOneWidget);
    expect(find.text('Hello, said.', findRichText: true), findsOneWidget);
    expect(find.byTooltip('Edit step'), findsNothing);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Goodbye, said.', findRichText: true), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);

    // The bar's button leads back from the path, then closes again; the
    // path has no way out of its own.
    expect(find.byTooltip('Close the suggestion'), findsNothing);
    expect(find.byTooltip('Close'), findsNothing);
    await tester.tap(find.byTooltip('Back').first);
    // The page's way out takes longer than a step.
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text('The path itself'), findsNothing);
    expect(find.byTooltip('Close the suggestion'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('the thread says what the draft holds and opens it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester, location: RoutePaths.profile);
    await tester.pumpAndSettle();
    // Behind its row since 27 Nov 2026 (ADR 0067).
    await tester.tap(find.widgetWithText(ListTile, 'Inbox'));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('A topic on Serverpod.'));
    await settle(tester);
    expect(find.text('Adds 6, changes 0, removes 0'), findsOneWidget);
    expect(find.text('New topics: Serverpod'), findsOneWidget);

    await tester.tap(find.text('Review draft'));
    await settle(tester);
    expect(find.text('Accept 6'), findsOneWidget);
  });

  group('what a suggestion changes, marked (D17)', () {
    DraftPack changing() => DraftPack(
      studysetId: 'japanese',
      changes: [
        DraftChange(
          kind: DraftItemKind.note,
          id: noteId,
          basedOn: const {},
          payload: json(
            encodeNotePayload(
              NoteContent(
                title: 'Endpoints',
                body: RichContent.plain('An endpoint is a method.'),
              ),
            ),
          ),
        ),
        DraftChange(
          kind: DraftItemKind.studyset,
          id: 'japanese',
          basedOn: const {},
          payload: json(
            encodeStudysetPayload(
              StudysetContent(
                title: 'Japanese',
                description: RichContent.plain('Japanese, as people speak it.'),
              ),
            ),
          ),
        ),
      ],
    );

    List<TextSpan> spans(WidgetTester tester) => [
      for (final rich in tester.widgetList<RichText>(find.byType(RichText)))
        ...() {
          final found = <TextSpan>[];
          rich.text.visitChildren((span) {
            if (span is TextSpan && span.text != null) {
              found.add(span);
            }
            return true;
          });
          return found;
        }(),
    ];

    bool marked(WidgetTester tester, String text, TextDecoration how) =>
        spans(tester).any(
          (span) => span.text == text && span.style?.decoration == how,
        );

    testWidgets("a changed note's words are marked in place in its walk", (
      tester,
    ) async {
      wide(tester);
      await open(tester, pack: changing());

      await fromChanges(tester, 'Go through 1 note');

      expect(find.text('Side by side'), findsNothing);
      expect(marked(tester, 'class', TextDecoration.lineThrough), isTrue);
      expect(marked(tester, 'method', TextDecoration.underline), isTrue);
    });

    testWidgets("the introduction's tab says it changes, and shows what "
        'it adds', (tester) async {
      wide(tester);
      await open(tester, pack: changing());

      expect(find.bySemanticsLabel('Changed'), findsWidgets);
      await tester.tap(find.text('Introduction'));
      await settle(tester);

      expect(
        marked(
          tester,
          'Japanese, as people speak it.',
          TextDecoration.underline,
        ),
        isTrue,
      );
    });
  });
}
