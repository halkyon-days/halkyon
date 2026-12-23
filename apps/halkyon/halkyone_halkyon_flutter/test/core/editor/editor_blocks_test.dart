import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/core_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeFilePicker files;
  late FakeAssetGateway assets;

  setUp(() {
    files = FakeFilePicker();
    assets = FakeAssetGateway();
  });

  /// Opens a new note's editor and puts the caret into its body.
  Future<EditorState> writeNote(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        noteGateway: FakeNoteGateway(),
        files: files,
        assetGateway: assets,
        assetFiles: MemoryFileCache(),
      ),
      location: RoutePaths.newNote('japanese'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byType(AppFlowyEditor));
    await tester.pump(const Duration(seconds: 1));
    return tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .editorState;
  }

  /// Chooses [block] from the Insert menu.
  Future<void> insert(WidgetTester tester, String block) async {
    await tester.tap(find.byTooltip('Insert'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(block));
    await tester.pumpAndSettle();
    await tester.tap(find.text(block));
    await tester.pumpAndSettle();
  }

  List<String> types(EditorState editorState) => [
    for (final node in editorState.document.root.children) node.type,
  ];

  test("a spoiler is what blocks turn into by Ctrl+Shift+7, Notion's "
      "toggle's key (Halkyon's ADR 0076, D3)", () {
    expect(
      {
        for (final kind in coreBlocks.kinds) ?kind.key: kind.type,
      }[7],
      spoilerBlockType,
    );
  });

  testWidgets('Insert lists the blocks by kind; a divider takes the place of '
      'the empty line, with a line after it to go on typing', (tester) async {
    final editorState = await writeNote(tester);

    await tester.tap(find.byTooltip('Insert'));
    await tester.pumpAndSettle();
    for (final text in [
      'Text',
      'Heading 1',
      'Checklist',
      'Blocks',
      'Table',
      'Media',
      'Image',
      'Sound',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.ensureVisible(find.text('Divider'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Divider'));
    await tester.pumpAndSettle();

    expect(types(editorState), ['divider', 'paragraph']);
    expect(editorState.selection, Selection.collapsed(Position(path: [1])));
  });

  testWidgets('a heading becomes the line the caret is on, when empty', (
    tester,
  ) async {
    final editorState = await writeNote(tester);

    await insert(tester, 'Heading 2');

    expect(types(editorState), ['heading']);
    expect(editorState.document.root.children.single.attributes['level'], 2);
  });

  testWidgets('a table has two rows of two cells, the caret in the first, '
      'and a line after it', (tester) async {
    final editorState = await writeNote(tester);

    await insert(tester, 'Table');

    expect(types(editorState), ['table', 'paragraph']);
    expect(editorState.document.root.children.first.children, hasLength(4));
    expect(
      editorState.selection,
      Selection.collapsed(Position(path: [0, 0, 0])),
    );
  });

  testWidgets("an image picked becomes a file of the person's, shown where "
      'the caret was', (tester) async {
    final editorState = await writeNote(tester);
    files.next = (
      name: 'neko.png',
      bytes: Uint8List.fromList(utf8.encode('an image')),
    );

    await insert(tester, 'Image');

    expect(files.asked.single, contains('png'));
    expect(types(editorState), ['image', 'paragraph']);
    final url = editorState.document.root.children.first.attributes['url'];
    expect(url, assetUrl(assets.rows.single.id));
    expect(assets.rows.single.mimeType, 'image/png');
  });

  testWidgets('a sound picked becomes a file of the person, played where the '
      'caret was', (tester) async {
    final editorState = await writeNote(tester);
    files.next = (
      name: 'neko.mp3',
      bytes: Uint8List.fromList(utf8.encode('a sound')),
    );

    await insert(tester, 'Sound');

    expect(files.asked.single, contains('mp3'));
    expect(types(editorState), ['audio', 'paragraph']);
    expect(find.text('Play sound'), findsOneWidget);
  });

  testWidgets("a file that isn't an image is refused, and says so", (
    tester,
  ) async {
    final editorState = await writeNote(tester);
    files.next = (
      name: 'notes.txt',
      bytes: Uint8List.fromList(utf8.encode('text')),
    );

    await insert(tester, 'Image');

    expect(find.text("This file isn't an image the app can show."), findsOne);
    expect(types(editorState), ['paragraph']);
    expect(assets.rows, isEmpty);
  });

  testWidgets('the remove button takes a block out', (tester) async {
    final editorState = await writeNote(tester);
    await insert(tester, 'Sound');
    expect(types(editorState), ['paragraph']);

    files.next = (
      name: 'neko.mp3',
      bytes: Uint8List.fromList(utf8.encode('a sound')),
    );
    await insert(tester, 'Sound');
    await tester.tap(find.byTooltip('Remove sound'));
    await tester.pump(const Duration(seconds: 1));

    expect(types(editorState), ['paragraph']);
  });

  testWidgets('/ opens the same blocks on desktops, translated', (
    tester,
  ) async {
    final editorState = await writeNote(tester);
    final slash = tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .characterShortcutEvents
        .singleWhere((event) => event.character == '/');

    await slash.handler(editorState);
    await tester.pumpAndSettle();
    expect(find.text('Heading 1'), findsOneWidget);
    await tester.tap(find.text('Heading 2'));
    await tester.pumpAndSettle();

    expect(types(editorState), ['heading']);
    expect(editorState.document.root.children.single.attributes['level'], 2);
  });

  testWidgets("the / menu takes the theme's colours", (tester) async {
    final editorState = await writeNote(tester);
    final slash = tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .characterShortcutEvents
        .singleWhere((event) => event.character == '/');

    await slash.handler(editorState);
    await tester.pumpAndSettle();

    final colors = Theme.of(tester.element(find.byType(AppFlowyEditor)))
        .colorScheme;
    final menu = tester.widget<SelectionMenuWidget>(
      find.byType(SelectionMenuWidget),
    );
    expect(
      menu.selectionMenuStyle.selectionMenuBackgroundColor,
      colors.surfaceContainer,
    );
    expect(
      menu.selectionMenuStyle.selectionMenuItemTextColor,
      colors.onSurface,
    );

    // Closed again, as the editor expects when it goes.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SelectionMenuWidget), findsNothing);
  });

  testWidgets('a table shows its cells where it is shown read-only', (
    tester,
  ) async {
    final table = TableNode.fromList([
      ['は', 'topic'],
      ['が', 'subject'],
    ]).node;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: HalkyonContentView(
            content: Document(
              root: pageNode(children: [table]),
            ).toRichContent(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    for (final text in ['は', 'topic', 'が', 'subject']) {
      expect(find.text(text, findRichText: true), findsOneWidget);
    }
  });

  group('a block this app does not know', () {
    final hologram = RichContent({
      'document': {
        'type': 'page',
        'children': [
          {
            'type': 'hologram',
            'data': {'beam': 3},
          },
          {
            'type': 'paragraph',
            'data': {
              'delta': [
                {'insert': 'cat'},
              ],
            },
          },
        ],
      },
    });

    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(body: child),
      ),
    );

    testWidgets('says it needs a newer app where it is shown', (tester) async {
      await pump(tester, HalkyonContentView(content: hologram));
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text('This part needs a newer version of the app.'),
        findsOneWidget,
      );
    });

    testWidgets('stays as it is while the rest is edited', (tester) async {
      late RichContent latest;
      await pump(
        tester,
        SizedBox(
          height: 400,
          child: HalkyonContentEditor(
            initialContent: hologram,
            onChanged: (content) => latest = content,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final editorState = tester
          .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
          .editorState;

      final transaction = editorState.transaction
        ..insertText(editorState.getNodeAtPath([1])!, 3, 's');
      await editorState.apply(transaction);
      await tester.pump(const Duration(seconds: 1));

      final document = latest.editorJson['document']! as Map<String, Object?>;
      expect((document['children']! as List).first, {
        'type': 'hologram',
        'data': {'beam': 3},
      });
      expect(latest.plainText, 'cats');
    });
  });
}
