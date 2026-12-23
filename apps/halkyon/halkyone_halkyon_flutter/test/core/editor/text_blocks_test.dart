import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late RichContent latest;

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: halkyonTheme(Brightness.light),
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(body: child),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  /// An editor with [content] and a format bar, its caret at the end of its
  /// first line.
  Future<EditorState> edit(WidgetTester tester, RichContent content) async {
    latest = content;
    await pump(
      tester,
      SizedBox(
        height: 600,
        child: HalkyonContentEditor(
          initialContent: content,
          onChanged: (content) => latest = content,
          formatBar: true,
        ),
      ),
    );
    await tester.tap(find.byType(AppFlowyEditor));
    await tester.pump(const Duration(seconds: 1));
    final editorState =
        tester.widget<AppFlowyEditor>(find.byType(AppFlowyEditor)).editorState
          ..selection = Selection.collapsed(Position(path: [0]));
    await tester.pump(const Duration(seconds: 1));
    return editorState;
  }

  Future<void> insert(WidgetTester tester, String block) async {
    await tester.tap(find.byTooltip('Insert'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(block));
    await tester.pumpAndSettle();
    await tester.tap(find.text(block));
    await tester.pumpAndSettle();
  }

  Future<void> type(
    WidgetTester tester,
    EditorState editorState,
    String text,
  ) async {
    await editorState.insertTextAtCurrentSelection(text);
    await tester.pump(const Duration(seconds: 1));
  }

  /// Enter, as the editor gets it from the keyboard: a line break typed,
  /// which its shortcuts for it handle, the first that can.
  Future<void> enter(WidgetTester tester, EditorState editorState) async {
    final events = tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .characterShortcutEvents;
    for (final event in events.where((event) => event.character == '\n')) {
      if (await event.handler(editorState)) {
        break;
      }
    }
    await tester.pump(const Duration(seconds: 1));
  }

  List<String> types(EditorState editorState) => [
    for (final node in editorState.document.root.children) node.type,
  ];

  group('a callout', () {
    testWidgets('goes in with a line inside to write on, and one after it; '
        'what is typed goes inside', (tester) async {
      final editorState = await edit(tester, RichContent.empty());

      await insert(tester, 'Callout');
      await type(tester, editorState, 'は, not わ');

      expect(types(editorState), [calloutBlockType, 'paragraph']);
      final callout = editorState.document.root.children.first;
      expect(callout.children.single.delta?.toPlainText(), 'は, not わ');
      expect(find.text('Note'), findsOneWidget);
      expect(latest.plainText, 'は, not わ');
    });

    testWidgets('Enter on its empty last line leaves it', (tester) async {
      final editorState = await edit(tester, RichContent.empty());
      await insert(tester, 'Callout');
      await type(tester, editorState, 'Inside');

      await enter(tester, editorState);
      await enter(tester, editorState);
      await type(tester, editorState, 'Outside');

      final callout = editorState.document.root.children.first;
      expect(callout.children, hasLength(1));
      expect(latest.plainText, 'Inside\nOutside');
      expect(editorState.selection?.end.path, hasLength(1));
    });

    testWidgets('takes its kind and title from its menu, and may start '
        'folded', (tester) async {
      final editorState = await edit(tester, RichContent.empty());
      await insert(tester, 'Callout');

      await tester.tap(find.byTooltip('Callout options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Warning'));
      await tester.pumpAndSettle();
      expect(find.text('Warning'), findsOneWidget);

      await tester.tap(find.byTooltip('Callout options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit title…'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Mind the particle');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Callout options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Folded at first'));
      await tester.pumpAndSettle();

      final callout = editorState.document.root.children.first;
      expect(callout.attributes[calloutKindKey], 'warning');
      expect(callout.attributes[calloutTitleKey], 'Mind the particle');
      expect(callout.attributes[calloutFoldedKey], isTrue);
      expect(find.text('Mind the particle'), findsOneWidget);
      // Written folded or not, the editor shows what it holds.
      expect(callout.children, hasLength(1));
    });

    testWidgets("doesn't go inside another; it follows it instead", (
      tester,
    ) async {
      final editorState = await edit(tester, RichContent.empty());
      await insert(tester, 'Callout');

      await insert(tester, 'Callout');

      expect(types(editorState), [
        calloutBlockType,
        calloutBlockType,
        'paragraph',
      ]);
    });

    testWidgets('shown read-only, a folded one opens on a tap', (
      tester,
    ) async {
      final content = Document(
        root: pageNode(
          children: [
            Node(
              type: calloutBlockType,
              attributes: {
                calloutKindKey: 'tip',
                calloutTitleKey: 'Remember',
                calloutFoldedKey: true,
              },
              children: [
                paragraphNode(text: 'Particles come after the word.'),
              ],
            ),
          ],
        ),
      ).toRichContent();
      await pump(tester, HalkyonContentView(content: content));

      expect(find.text('Remember'), findsOneWidget);
      expect(
        find.text('Particles come after the word.', findRichText: true),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Show'));
      await tester.pumpAndSettle();

      expect(
        find.text('Particles come after the word.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('of an unknown kind shows as a note', (tester) async {
      final content = Document(
        root: pageNode(
          children: [
            Node(
              type: calloutBlockType,
              attributes: {calloutKindKey: 'hologram'},
              children: [paragraphNode(text: 'Hi')],
            ),
          ],
        ),
      ).toRichContent();
      await pump(tester, HalkyonContentView(content: content));

      expect(find.text('Note'), findsOneWidget);
    });
  });

  group('a spoiler', () {
    testWidgets('is written in place, its text in plain sight', (
      tester,
    ) async {
      final editorState = await edit(tester, RichContent.empty());

      await insert(tester, 'Spoiler');
      await type(tester, editorState, 'ねこ');

      expect(types(editorState), [spoilerBlockType, 'paragraph']);
      expect(find.text('ねこ', findRichText: true), findsOneWidget);
      expect(latest.plainText, 'ねこ');
    });

    testWidgets('shown read-only, hides its text until revealed', (
      tester,
    ) async {
      final content = Document(
        root: pageNode(
          children: [
            Node(
              type: spoilerBlockType,
              attributes: {
                'delta': (Delta()..insert('ねこ')).toJson(),
              },
            ),
          ],
        ),
      ).toRichContent();
      await pump(tester, HalkyonContentView(content: content));

      expect(find.text('ねこ', findRichText: true), findsNothing);

      await tester.tap(find.text('Reveal'));
      await tester.pumpAndSettle();

      expect(find.text('ねこ', findRichText: true), findsOneWidget);
    });
  });
}
