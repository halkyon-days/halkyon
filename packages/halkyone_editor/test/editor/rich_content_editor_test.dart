import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  testWidgets('a click in an editor shorter than its content selects there, '
      'and bringing the selection into view comes to an end', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: editorTestDelegates,
        home: Scaffold(
          body: ListView(
            children: [
              SizedBox(
                // As short as a card's field: shorter than the box the
                // editor keeps around the selection while scrolling to it.
                height: 150,
                child: RichContentEditor(
                  initialContent: RichContent.plain(
                    [for (var line = 1; line <= 40; line++) 'Line $line']
                        .join('\n'),
                  ),
                  onChanged: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Line 3', findRichText: true));
    // The frame comes: with a box taller than the editor, the editor
    // scrolled up and down for ever and never drew one.
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final editorState = tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .editorState;
    expect(editorState.selection?.start.path, [2]);
  });

  testWidgets(
    'a caret given while another field has the focus, then a click back on '
    "it: typing reaches the editor (a new note's body on a Mac, 19 Dec 2026)",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: editorTestDelegates,
          home: Scaffold(
            body: Column(
              children: [
                const TextField(textInputAction: TextInputAction.next),
                SizedBox(
                  height: 300,
                  child: RichContentEditor(
                    initialContent: RichContent.empty(),
                    onChanged: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      // The editor's caret set, its focus not: as autofocus can, when what
      // opened it takes the focus back.
      tester
          .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
          .editorState
          .selection = Selection.collapsed(
        Position(path: [0]),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(TextField));
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byType(TextField), 'Particles');
      await tester.pump(const Duration(seconds: 1));

      // Its focus given, the caret where it was: the editor's input
      // reconnects, though what it would send is what it sent before.
      tester.testTextInput.log.clear();
      tester
          .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
          .focusNode!
          .requestFocus();
      await tester.pump(const Duration(seconds: 1));

      final attached = [
        for (final call in tester.testTextInput.log)
          if (call.method == 'TextInput.setClient')
            ((call.arguments as List)[1] as Map)['inputAction'],
      ];
      expect(attached.last, 'TextInputAction.newline');
    },
  );

  group('Given an editor without a caret,', () {
    late FocusNode focusNode;

    Future<EditorState> pumpEditor(WidgetTester tester) async {
      focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: editorTestDelegates,
          home: Scaffold(
            body: Column(
              children: [
                const TextField(key: Key('before'), autofocus: true),
                SizedBox(
                  height: 200,
                  child: RichContentEditor(
                    initialContent: RichContent.plain('Water'),
                    focusNode: focusNode,
                    onChanged: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      return tester
          .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
          .editorState;
    }

    testWidgets('when its focus is asked for, then the caret is at the end '
        'of its text.', (tester) async {
      final editorState = await pumpEditor(tester);
      expect(editorState.selection, isNull);

      focusNode.requestFocus();
      await tester.pump();

      expect(focusNode.hasFocus, isTrue);
      expect(
        editorState.selection,
        Selection.collapsed(Position(path: [0], offset: 5)),
      );
    });

    testWidgets('when Tab leaves the field before it, then the caret is in '
        'it.', (tester) async {
      final editorState = await pumpEditor(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect(focusNode.hasFocus, isTrue);
      expect(editorState.selection, isNotNull);
    });
  });
}
