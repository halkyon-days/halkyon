import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/content_changes.dart';

/// What a suggestion changes in a text, marked in place as Google Docs'
/// suggesting mode marks it (Halkyon's ADR 0065, D17): whole words added
/// or removed, characters in Japanese and Chinese; blocks added or removed
/// whole; formatting kept.
void main() {
  /// The paragraphs of [content], each as its runs: the text, and what the
  /// suggestion does to it (null where it leaves it).
  List<List<(String, String?)>> runsOf(RichContent content) => [
    for (final block
        in ((content.editorJson['document']! as Map)['children'] as List? ??
            const []))
      [
        for (final op in (((block as Map)['data'] as Map)['delta'] as List))
          (
            (op as Map)['insert'] as String,
            (op['attributes'] as Map?)?[suggestionKey] as String?,
          ),
      ],
  ];

  RichContent paragraphs(List<List<Map<String, Object?>>> blocks) =>
      RichContent({
        'document': {
          'type': 'page',
          'children': [
            for (final delta in blocks)
              {
                'type': 'paragraph',
                'data': {'delta': delta},
              },
          ],
        },
      });

  group('words', () {
    test('a word put in its place is the old one struck, then the new one', () {
      final marked = markChanges(
        now: RichContent.plain('An endpoint is a class.'),
        proposed: RichContent.plain('An endpoint is a method.'),
      );

      expect(runsOf(marked), [
        [
          ('An endpoint is a ', null),
          ('class', suggestionRemoved),
          ('method', suggestionAdded),
          ('.', null),
        ],
      ]);
    });

    test('words added and removed are marked whole, never their letters', () {
      final marked = markChanges(
        now: RichContent.plain('The app calls the server.'),
        proposed: RichContent.plain('The Flutter app calls its server.'),
      );

      expect(runsOf(marked), [
        [
          ('The ', null),
          ('Flutter ', suggestionAdded),
          ('app calls ', null),
          ('the', suggestionRemoved),
          ('its', suggestionAdded),
          (' server.', null),
        ],
      ]);
    });

    test('nothing changed is nothing marked', () {
      final text = RichContent.plain('Same\nlines');

      expect(runsOf(markChanges(now: text, proposed: text)), [
        [('Same', null)],
        [('lines', null)],
      ]);
      expect(hasChanges(now: text, proposed: text), isFalse);
    });

    test('Japanese and Chinese are marked by characters', () {
      final marked = markChanges(
        now: RichContent.plain('日本語を勉強する'),
        proposed: RichContent.plain('日本語を練習する'),
      );

      expect(runsOf(marked), [
        [
          ('日本語を', null),
          ('勉強', suggestionRemoved),
          ('練習', suggestionAdded),
          ('する', null),
        ],
      ]);
    });

    test('formatting is kept, and a word made bold is a change', () {
      final marked = markChanges(
        now: paragraphs([
          [
            {'insert': 'Say '},
            {
              'insert': 'hello',
              'attributes': {'italic': true},
            },
          ],
        ]),
        proposed: paragraphs([
          [
            {'insert': 'Say '},
            {
              'insert': 'hello',
              'attributes': {'bold': true},
            },
          ],
        ]),
      );
      final ops =
          ((((marked.editorJson['document']! as Map)['children'] as List).single
                      as Map)['data']
                  as Map)['delta']
              as List;

      expect(ops, [
        {'insert': 'Say '},
        {
          'insert': 'hello',
          'attributes': {'italic': true, suggestionKey: suggestionRemoved},
        },
        {
          'insert': 'hello',
          'attributes': {'bold': true, suggestionKey: suggestionAdded},
        },
      ]);
    });
  });

  group('blocks', () {
    test('a paragraph added or removed is marked whole, where it stands', () {
      final marked = markChanges(
        now: RichContent.plain('One\nTwo\nThree'),
        proposed: RichContent.plain('One\nThree\nFour'),
      );

      expect(runsOf(marked), [
        [('One', null)],
        [('Two', suggestionRemoved)],
        [('Three', null)],
        [('Four', suggestionAdded)],
      ]);
    });

    test('a paragraph rewritten between unchanged ones is marked by its '
        'words', () {
      final marked = markChanges(
        now: RichContent.plain('Intro\nServerpod is a backend.\nEnd'),
        proposed: RichContent.plain('Intro\nServerpod is a Dart backend.\nEnd'),
      );

      expect(runsOf(marked)[1], [
        ('Serverpod is a ', null),
        ('Dart ', suggestionAdded),
        ('backend.', null),
      ]);
    });

    test('a block without text added is marked on its block', () {
      final marked = markChanges(
        now: RichContent.plain('Text'),
        proposed: RichContent({
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'paragraph',
                'data': {
                  'delta': [
                    {'insert': 'Text'},
                  ],
                },
              },
              {
                'type': 'image',
                'data': {'url': 'asset:a'},
              },
            ],
          },
        }),
      );
      final blocks =
          (marked.editorJson['document']! as Map)['children'] as List;

      expect(
        ((blocks[1] as Map)['data'] as Map)[suggestionKey],
        suggestionAdded,
      );
    });
  });

  test('an image replaced is one block holding both, to be compared', () {
    RichContent image(String url) => RichContent({
      'document': {
        'type': 'page',
        'children': [
          {
            'type': 'image',
            'data': {'url': url},
          },
        ],
      },
    });
    final marked = markChanges(
      now: image('asset:old'),
      proposed: image('asset:new'),
    );
    List<Object?> blocksOf(RichContent content) =>
        (content.editorJson['document']! as Map)['children'] as List;

    expect(blocksOf(marked), [
      {
        'type': imageChangeBlockType,
        'data': {
          'now': {'url': 'asset:old'},
          'proposed': {'url': 'asset:new'},
        },
      },
    ]);
  });

  test('a plain text is marked by its words too', () {
    expect(textChanges('Serverpod basics', 'Serverpod fundamentals'), [
      ('Serverpod ', null),
      ('basics', suggestionRemoved),
      ('fundamentals', suggestionAdded),
    ]);
  });
}
