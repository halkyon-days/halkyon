import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_match.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_overlay.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_grammar_gateway.dart';
import '../../support/fake_settings_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

// The editors check spelling and grammar as they are written (ADR 0024),
// here a note's: underlined where the instance's LanguageTool finds
// something, a tap offering its suggestions; nothing where the device or
// the instance checks nothing; in a private studyset only once agreed to,
// asked once in a dialog as the editor first has the focus (the
// developer's, 27 Nov 2026: the banner above it moved what was written).

const _text = 'A small sentance.';

const _typo = GrammarMatch(
  offset: 8,
  length: 8,
  message: 'Possible spelling mistake found.',
  shortMessage: 'Spelling mistake',
  replacements: ['sentence', 'sentences'],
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

void main() {
  late FakeStudysetGateway studysets;
  late FakeNoteGateway notes;
  late FakeSettingsGateway settings;
  late FakeGrammarGateway grammar;

  setUp(() {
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
      )
      ..receiveRemoteChange(
        'week',
        encodeStudysetPayload(StudysetContent.titled('This week')),
        parentId: 'diary',
      );
    notes = FakeNoteGateway();
    settings = FakeSettingsGateway();
    grammar = FakeGrammarGateway(
      found: {
        _text: [_typo],
      },
    );
  });

  /// A note of [_text] in [studysetId], stored before the app starts; its
  /// id.
  Future<String> note(String studysetId) async {
    final repository = NoteRepository(notes);
    addTearDown(repository.dispose);
    final created = await repository.create(
      studysetId,
      NoteContent(title: 'Today', body: _paragraph(_text)),
    );
    return created.noteId;
  }

  Future<void> showNote(
    WidgetTester tester,
    String studysetId,
    String noteId, {
    List<String>? languages = const ['en', 'de'],
    bool checkGrammar = true,
  }) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        noteGateway: notes,
        settingsGateway: settings,
        grammarGateway: grammar,
        grammarLanguages: languages,
        deviceSettings: DeviceSettings(checkGrammar: checkGrammar),
      ),
      location: RoutePaths.note(studysetId, noteId),
    );
    // The editor's timers, and the check after its first frame.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Finder squiggles() => find.descendant(
    of: find.byType(GrammarOverlay),
    matching: find.byType(GestureDetector),
  );

  PersonSettings lastSettings() =>
      decodeSettingsPayload(settings.writes.last.$2);

  testWidgets('underlines what the instance finds as a note opens; a tap '
      'offers its suggestions, and the one chosen replaces the words', (
    tester,
  ) async {
    final id = await note('japanese');
    await showNote(tester, 'japanese', id);

    expect(grammar.checked, [(_text, null)], reason: 'a note: recognised');
    expect(squiggles(), findsOneWidget);

    await tester.tap(squiggles());
    await tester.pumpAndSettle();
    expect(find.text('Spelling mistake'), findsOneWidget);
    expect(find.text('sentences'), findsOneWidget);

    await tester.tap(find.text('sentence'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('A small sentence.', findRichText: true), findsOneWidget);
    expect(squiggles(), findsNothing);
  });

  testWidgets('says a check found nothing with a muted check in the '
      'corner', (tester) async {
    grammar = FakeGrammarGateway();
    final id = await note('japanese');
    await showNote(tester, 'japanese', id);

    expect(grammar.checked, hasLength(1));
    expect(
      find.bySemanticsLabel('No spelling or grammar mistakes found'),
      findsOneWidget,
    );
  });

  testWidgets("checks nothing where the device's setting is off, nor where "
      'the instance checks no language', (tester) async {
    final id = await note('japanese');
    await showNote(tester, 'japanese', id, checkGrammar: false);
    expect(grammar.checked, isEmpty);
    expect(find.byType(GrammarOverlay), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await showNote(tester, 'japanese', id, languages: null);
    expect(grammar.checked, isEmpty);
    expect(find.byType(GrammarOverlay), findsNothing);
  });

  testWidgets('in a private studyset sends nothing until asked, asks once '
      'the editor has the focus, and checks once agreed, the agreement kept '
      'for the studyset', (tester) async {
    final id = await note('diary');
    await showNote(tester, 'diary', id);

    expect(grammar.checked, isEmpty);
    expect(find.text('Check here'), findsNothing, reason: 'not writing yet');

    await tester.tap(find.text(_text, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('goes to learn.example.org readable'),
      ),
      findsOneWidget,
    );
    expect(grammar.checked, isEmpty);

    await tester.tap(find.text('Check here'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(lastSettings().grammarAnswerOf('diary'), isTrue);
    expect(find.text('Check here'), findsNothing);
    expect(grammar.checked, [(_text, null)]);
    expect(squiggles(), findsOneWidget);
  });

  testWidgets('in a private studyset, Not here sends nothing and asks no '
      'more', (tester) async {
    final id = await note('diary');
    await showNote(tester, 'diary', id);
    await tester.tap(find.text(_text, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Not here'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(lastSettings().grammarAnswerOf('diary'), isFalse);
    expect(find.text('Check here'), findsNothing);
    expect(grammar.checked, isEmpty);
  });

  for (final studyset in ['japanese', 'diary']) {
    testWidgets('the / menu opens by its line in a note of $studyset, also '
        'once its question is answered, and inserts what is chosen', (
      tester,
    ) async {
      final id = await note(studyset);
      await showNote(tester, studyset, id);
      // Beside the words underlined, whose suggestions a tap opens.
      await tester.tapAt(
        tester.getTopLeft(find.text(_text, findRichText: true)) +
            const Offset(8, 8),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      // A dialog asks first in the private one, moving nothing.
      if (studyset == 'diary') {
        await tester.tap(find.text('Not here'));
        await tester.pumpAndSettle();
        await tester.tapAt(
          tester.getTopLeft(find.text(_text, findRichText: true)) +
              const Offset(8, 8),
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      }
      expect(find.text('Check here'), findsNothing);
      final state = tester.state(find.byType(AppFlowyEditor));
      final editor = tester.widget<AppFlowyEditor>(find.byType(AppFlowyEditor));
      final before = tester.getTopLeft(find.byType(AppFlowyEditor));

      await editor.characterShortcutEvents
          .singleWhere((event) => event.character == '/')
          .handler(editor.editorState);
      await tester.pumpAndSettle();

      expect(find.text('Check here'), findsNothing);
      expect(tester.getTopLeft(find.byType(AppFlowyEditor)), before);
      expect(
        tester.getTopLeft(find.byType(SelectionMenuWidget)).dy,
        moreOrLessEquals(
          editor.editorState.selectionRects().single.bottom + 10,
          epsilon: 1,
        ),
      );

      await tester.tap(find.text('Heading 2'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(SelectionMenuWidget), findsNothing);
      final blocks = editor.editorState.document.root.children;
      expect(blocks.map((block) => block.type), contains('heading'));
      expect(blocks.first.delta!.toPlainText(), _text, reason: 'without /');
      expect(tester.state(find.byType(AppFlowyEditor)), same(state));
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }

  testWidgets('the dialog closed unanswered asks no more while the editor '
      'is open, and sends nothing', (tester) async {
    final id = await note('diary');
    await showNote(tester, 'diary', id);
    await tester.tap(find.text(_text, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.text(_text, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(settings.writes, isEmpty);
    expect(grammar.checked, isEmpty);
  });

  testWidgets('an answer holds at once, while storing it waits for a sync', (
    tester,
  ) async {
    final holding = settings.holding = Completer<void>();
    final id = await note('diary');
    await showNote(tester, 'diary', id);
    await tester.tap(find.text(_text, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Not here'));
    await tester.pumpAndSettle();
    expect(find.text('Check here'), findsNothing);
    expect(settings.writes, isEmpty);

    holding.complete();
    await tester.pumpAndSettle();
    expect(lastSettings().grammarAnswerOf('diary'), isFalse);
    expect(find.text('Check here'), findsNothing);
    expect(grammar.checked, isEmpty);
  });

  testWidgets("an answer that can't be stored is asked for again", (
    tester,
  ) async {
    final holding = settings.holding = Completer<void>();
    final id = await note('diary');
    await showNote(tester, 'diary', id);
    await tester.tap(find.text(_text, findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not here'));
    await tester.pumpAndSettle();

    holding.completeError(StateError('no room'));
    await tester.pumpAndSettle();

    expect(find.text('Check here'), findsOneWidget);
    expect(grammar.checked, isEmpty);
  });

  testWidgets("a topic of a private studyset follows the studyset's answer, "
      'unasked', (tester) async {
    settings.receiveRemoteRow(
      'settings-agreed',
      encodeSettingsPayload(
        const PersonSettings().withGrammarAnswer('diary', check: true),
      ),
    );
    final id = await note('week');
    await showNote(tester, 'week', id);

    expect(grammar.checked, [(_text, null)]);
    expect(find.text('Check here'), findsNothing);
  });
}
