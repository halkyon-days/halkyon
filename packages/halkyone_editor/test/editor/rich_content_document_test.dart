import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final content = RichContent({
    'document': {
      'type': 'page',
      'children': [
        {
          'type': 'heading',
          'data': {
            'level': 2,
            'delta': [
              {'insert': '日本語'},
            ],
          },
        },
        {
          'type': 'paragraph',
          'data': {
            'delta': [
              {
                'insert': '猫',
                'attributes': {'bold': true},
              },
              {'insert': 'は'},
              {
                'insert': '動物',
                'attributes': {'href': 'https://ja.wikipedia.org/wiki/動物'},
              },
              {'insert': 'です。'},
            ],
          },
        },
        {
          'type': 'bulleted_list',
          'data': {
            'delta': [
              {'insert': 'ねこ'},
            ],
          },
        },
      ],
    },
  });

  group('RichContent and the editor document', () {
    test('a round trip through the editor document changes nothing', () {
      expect(content.toDocument().toRichContent(), content);
    });

    test('empty content is a blank document', () {
      expect(RichContent.empty().toDocument().root.children, isEmpty);
      expect(Document.blank().toRichContent(), RichContent.empty());
    });

    group("code (Halkyon's ADR 0062, D2)", () {
      RichContent holding(Map<String, Object?> code) => RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': calloutBlockType,
              'data': {calloutKindKey: 'tip'},
              'children': [code],
            },
          ],
        },
      });

      test('is kept as text, and taken whole in the editor: no text there '
          'for another line to join', () {
        final content = holding({
          'type': codeBlockType,
          'data': {
            codeLanguageKey: 'dart',
            'delta': [
              {'insert': 'main() {\n  run();\n}'},
            ],
          },
        });

        final document = content.toDocument();
        final node = document.root.children.single.children.single;
        expect(node.delta, isNull);
        expect(node.attributes[codeTextKey], 'main() {\n  run();\n}');
        expect(node.attributes[codeLanguageKey], 'dart');
        expect(document.toRichContent(), content);
        // Reading the document changes nothing in it.
        expect(node.delta, isNull);
      });

      test('loses formats it was given elsewhere, never text', () {
        final document = holding({
          'type': codeBlockType,
          'data': {
            'delta': [
              {
                'insert': 'a',
                'attributes': {'bold': true},
              },
              {'insert': 'b'},
            ],
          },
        }).toDocument();

        expect(
          document.toRichContent(),
          holding({
            'type': codeBlockType,
            'data': {
              'delta': [
                {'insert': 'ab'},
              ],
            },
          }),
        );
      });

      test('without text or a language keeps neither', () {
        final document = Document.blank()
          ..insert(
            [0],
            [
              Node(
                type: codeBlockType,
                attributes: {codeTextKey: '', codeLanguageKey: null},
              ),
            ],
          );

        expect(
          document.toRichContent(),
          RichContent(const {
            'document': {
              'type': 'page',
              'children': [
                {
                  'type': codeBlockType,
                  'data': {'delta': <Object?>[]},
                },
              ],
            },
          }),
        );
      });

      test('written badly elsewhere opens empty', () {
        final node = holding({'type': codeBlockType})
            .toDocument()
            .root
            .children
            .single
            .children
            .single;

        expect(node.attributes[codeTextKey], '');
      });
    });

    test('edits made in the editor are kept', () async {
      final editorState = EditorState(document: content.toDocument());
      addTearDown(editorState.dispose);
      final paragraph = editorState.document.root.children[1];

      await editorState.apply(
        editorState.transaction..insertText(paragraph, 0, 'ほら、'),
      );
      final edited = editorState.document.toRichContent();

      expect(edited, isNot(content));
      expect(
        edited.toDocument().root.children[1].delta?.toPlainText(),
        'ほら、猫は動物です。',
      );
    });

    test('refuses content in a format it has no migration for', () {
      final older = RichContent(content.editorJson, formatVersion: 0);

      expect(older.toDocument, throwsUnsupportedError);
    });
  });
}
