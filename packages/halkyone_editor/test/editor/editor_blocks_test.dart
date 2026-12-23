import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// Wraps text marked `shout` in capitals, or lower case while [editing].
TextSpanDecoratorForAttribute _shouting(
  TextSpanDecoratorForAttribute base, {
  required bool editing,
}) => (context, node, index, text, before, after) {
  final span = base(context, node, index, text, before, after);
  return text.attributes?['shout'] == true
      ? TextSpan(
          text: editing ? text.text.toLowerCase() : text.text.toUpperCase(),
          style: span.style,
        )
      : span;
};

RichContent _shouted(String text) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {
              'insert': text,
              'attributes': {'shout': true},
            },
          ],
        },
      },
    ],
  },
});

/// A block of a type nothing here knows, as a newer app may have written.
RichContent _unknownBlock() => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {'type': 'from_the_future'},
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {'insert': 'around it'},
          ],
        },
      },
    ],
  },
});

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: editorTestDelegates,
  home: Scaffold(body: child),
);

Widget _editor({
  RichContent? content,
  EditorBlocks? blocks,
  EditorWrapper? wrapEditor,
  ValueChanged<RichContent>? onChanged,
}) => SizedBox(
  height: 400,
  child: RichContentEditor(
    initialContent: content ?? RichContent.plain('Water'),
    onChanged: onChanged ?? (_) {},
    formatBar: true,
    blocks: blocks,
    wrapEditor: wrapEditor,
  ),
);

InsertableBlock _block(String name) => InsertableBlock(
  name: (context) => name,
  icon: LucideIcons.star,
  group: InsertGroup.blocks,
  keywords: const [],
  insert: (context, editorState, at) async {},
);

FormatAction _action({
  bool refocus = false,
  Future<void> Function(BuildContext, EditorState)? run,
  Widget? Function(BuildContext context)? iconOf,
}) => FormatAction(
  icon: LucideIcons.star,
  tooltip: (context) => 'Star',
  active: (_) => false,
  run: run ?? (context, editorState) async {},
  refocus: refocus,
  iconOf: iconOf,
);

Future<void> _focusEditor(WidgetTester tester) async {
  await tester.tap(find.byType(AppFlowyEditor));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('without any blocks of an app', () {
    testWidgets('the editor offers the basic blocks, listed by kind', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_editor()));
      await _focusEditor(tester);

      await tester.tap(find.byTooltip('Insert'));
      await tester.pumpAndSettle();

      expect(find.text('Heading 1'), findsOneWidget);
      expect(find.text('Checklist'), findsOneWidget);
      expect(find.text('Table'), findsOneWidget);
      expect(find.text('Media'), findsNothing);
    });

    testWidgets('a block it does not know says so in the view', (tester) async {
      await tester.pumpWidget(
        _app(ListView(children: [RichContentView(content: _unknownBlock())])),
      );
      await tester.pump(const Duration(seconds: 1));

      final l10n = lookupHalkyonEditorLocalizations(const Locale('en'));
      expect(find.text(l10n.blockUnknown), findsOneWidget);
      expect(find.text('around it', findRichText: true), findsOneWidget);
    });
  });

  group('what an app adds', () {
    testWidgets('marks of its own are drawn, set in the view and as written '
        'in the editor', (tester) async {
      final blocks = EditorBlocks(
        builders: basicBlocks.builders,
        insertable: basicBlocks.insertable,
        textMarks: const [_shouting],
      );
      await tester.pumpWidget(
        _app(
          ListView(
            children: [
              RichContentView(content: _shouted('Water'), blocks: blocks),
              _editor(content: _shouted('Water'), blocks: blocks),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('WATER', findRichText: true), findsOneWidget);
      expect(find.text('water', findRichText: true), findsOneWidget);
    });

    testWidgets('its format button comes last of the formats and its run gets '
        "the editor's state", (tester) async {
      EditorState? ran;
      await tester.pumpWidget(
        _app(
          _editor(
            blocks: EditorBlocks(
              builders: basicBlocks.builders,
              insertable: basicBlocks.insertable,
              formatActions: [
                _action(run: (context, editorState) async => ran = editorState),
              ],
            ),
          ),
        ),
      );
      await _focusEditor(tester);

      await tester.ensureVisible(find.byTooltip('Star'));
      await tester.pump();
      expect(
        tester.getTopLeft(find.byTooltip('Star')).dx,
        greaterThan(tester.getTopLeft(find.byTooltip('Subscript')).dx),
      );
      await tester.tap(find.byTooltip('Star'));
      await tester.pump(const Duration(seconds: 1));

      expect(
        ran,
        same(
          tester
              .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
              .editorState,
        ),
      );
    });

    testWidgets("its button shows an icon of the app's own where it gives "
        "one, in the bar's size and colour, else its font's", (tester) async {
      const own = Key('own icon');
      await tester.pumpWidget(
        _app(
          _editor(
            blocks: EditorBlocks(
              builders: basicBlocks.builders,
              insertable: basicBlocks.insertable,
              formatActions: [
                _action(iconOf: (context) => const SizedBox(key: own)),
                _action(iconOf: (context) => null),
              ],
            ),
          ),
        ),
      );
      await _focusEditor(tester);

      expect(find.byKey(own), findsOneWidget);
      final theme = IconTheme.of(tester.element(find.byKey(own)));
      expect(theme.size, 18);
      expect(
        theme.color,
        Theme.of(tester.element(find.byKey(own))).colorScheme.onSurfaceVariant,
      );
      // Giving none, the font's.
      expect(find.byIcon(LucideIcons.star), findsOneWidget);
    });

    testWidgets('a format button asked to takes the focus back to the editor', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        _app(
          SizedBox(
            height: 400,
            child: RichContentEditor(
              initialContent: RichContent.plain('Water'),
              onChanged: (_) {},
              formatBar: true,
              focusNode: focusNode,
              blocks: EditorBlocks(
                builders: basicBlocks.builders,
                insertable: basicBlocks.insertable,
                formatActions: [
                  _action(
                    refocus: true,
                    run: (context, editorState) async => focusNode.unfocus(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await _focusEditor(tester);

      await tester.ensureVisible(find.byTooltip('Star'));
      await tester.pump();
      await tester.tap(find.byTooltip('Star'));
      await tester.pump(const Duration(seconds: 1));

      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('it hears of an editor going', (tester) async {
      var closed = 0;
      await tester.pumpWidget(
        _app(
          _editor(
            blocks: EditorBlocks(
              builders: basicBlocks.builders,
              insertable: basicBlocks.insertable,
              onEditorClosed: [() => closed++],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(closed, 0);

      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump(const Duration(seconds: 1));

      expect(closed, 1);
    });

    testWidgets('what it wraps the editor in knows its state and focus', (
      tester,
    ) async {
      const wrapper = Key('wrapper');
      EditorState? seen;
      FocusNode? seenFocus;
      await tester.pumpWidget(
        _app(
          _editor(
            wrapEditor: (context, editorState, focusNode, editor) {
              seen = editorState;
              seenFocus = focusNode;
              return KeyedSubtree(key: wrapper, child: editor);
            },
          ),
        ),
      );
      await _focusEditor(tester);

      final editor = find.byType(AppFlowyEditor);
      expect(
        find.descendant(of: find.byKey(wrapper), matching: editor),
        findsOneWidget,
      );
      expect(seen, same(tester.widget<AppFlowyEditor>(editor).editorState));
      expect(seenFocus?.hasFocus, isTrue);
    });

    testWidgets('blocks from a scope count, and those given beat them', (
      tester,
    ) async {
      Future<void> insertMenu(Widget editor) async {
        await tester.pumpWidget(
          _app(
            EditorBlocksScope(
              blocks: EditorBlocks(
                builders: basicBlocks.builders,
                insertable: [_block('From the scope')],
              ),
              child: editor,
            ),
          ),
        );
        await _focusEditor(tester);
        await tester.tap(find.byTooltip('Insert'));
        await tester.pumpAndSettle();
      }

      await insertMenu(_editor());
      expect(find.text('From the scope'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await insertMenu(
        _editor(
          blocks: EditorBlocks(
            builders: basicBlocks.builders,
            insertable: [_block('Given')],
          ),
        ),
      );
      expect(find.text('Given'), findsOneWidget);
      expect(find.text('From the scope'), findsNothing);
    });
  });

  test('plus keeps what either adds, in their order', () {
    void first() {}
    void second() {}
    final star = _action();
    final moon = _action();
    final both =
        EditorBlocks(
          builders: const {},
          insertable: const [],
          textMarks: const [_shouting],
          formatActions: [star],
          onEditorClosed: [first],
        ).plus(
          EditorBlocks(
            builders: const {},
            insertable: const [],
            formatActions: [moon],
            onEditorClosed: [second],
          ),
        );

    expect(both.textMarks, [_shouting]);
    expect(both.formatActions, [star, moon]);
    expect(both.onEditorClosed, [first, second]);
  });

  test('offering changes what is offered, nothing else', () {
    void closed() {}
    final star = _action();
    final shortcut = CharacterShortcutEvent(
      key: 'nothing',
      character: '~',
      handler: (_) async => false,
    );
    final block = _block('One');
    final blocks = EditorBlocks(
      builders: basicBlocks.builders,
      insertable: basicBlocks.insertable,
      shortcuts: [shortcut],
      textMarks: const [_shouting],
      formatActions: [star],
      onEditorClosed: [closed],
    ).offering([block]);

    expect(blocks.insertable, [block]);
    expect(blocks.builders, basicBlocks.builders);
    expect(blocks.shortcuts, [shortcut]);
    expect(blocks.textMarks, [_shouting]);
    expect(blocks.formatActions, [star]);
    expect(blocks.onEditorClosed, [closed]);
  });
}
