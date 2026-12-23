import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_field.dart';

void main() {
  /// The person's files the tests know, by their names in the package.
  const files = {
    'cat.png': 'asset-1',
    'neko.mp3': 'asset-2',
    'my cat.png': 'a3',
  };

  /// [html] as blocks: each block's type and text, its files as `<url>`.
  List<String> blocks(String html, {ClozeSide cloze = ClozeSide.none}) {
    final content = ankiContent([html], assetOf: files.get, cloze: cloze);
    final out = <String>[];
    void visit(Object? node, String indent) {
      if (node case {'children': final List<Object?> children}) {
        for (final child in children) {
          if (child case {
            'type': final String type,
            'data': final Map<String, Object?> data,
          }) {
            final text = [
              for (final op in data['delta'] as List<Object?>? ?? const [])
                if (op case {'insert': final String insert}) insert,
            ].join();
            out.add(
              '$indent$type ${data['url'] != null ? '<${data['url']}>' : text}'
                  .trimRight(),
            );
          }
          visit(child, '$indent  ');
        }
      }
    }

    visit(content.editorJson['document'], '');
    return out;
  }

  /// The delta of [html]'s only block.
  List<Object?> delta(String html) {
    final document =
        ankiContent([html], assetOf: files.get).editorJson['document']!
            as Map<String, Object?>;
    final [block] = document['children']! as List<Object?>;
    return ((block! as Map<String, Object?>)['data']!
            as Map<String, Object?>)['delta']!
        as List<Object?>;
  }

  test('turns line breaks, divs and paragraphs into lines', () {
    expect(blocks('cat<br>a pet'), ['paragraph cat', 'paragraph a pet']);
    expect(blocks('<div>one</div><div>two</div>'), [
      'paragraph one',
      'paragraph two',
    ]);
    expect(blocks('a<br><br>b'), ['paragraph a', 'paragraph', 'paragraph b']);
    expect(blocks('<p>one</p>two'), ['paragraph one', 'paragraph two']);
  });

  test('keeps bold, italic, underline and strikethrough', () {
    expect(delta('<b>猫</b> and <i>dog</i>, <u>u</u><s>s</s>'), [
      {
        'insert': '猫',
        'attributes': {'bold': true},
      },
      {'insert': ' and '},
      {
        'insert': 'dog',
        'attributes': {'italic': true},
      },
      {'insert': ', '},
      {
        'insert': 'u',
        'attributes': {'underline': true},
      },
      {
        'insert': 's',
        'attributes': {'strikethrough': true},
      },
    ]);
  });

  test('collapses whitespace as a browser shows it', () {
    expect(blocks('  a\n   b  '), ['paragraph a b']);
    expect(blocks('<b>a</b> <i>b</i>'), ['paragraph a b']);
  });

  group("preformatted text is code (Halkyon's ADR 0062, D7)", () {
    test('its lines as written, formats within it left out', () {
      expect(
        blocks(
          'Before<pre>if a &lt; b:\n    <span style="color:red">c</span>()'
          '<br>d\n</pre>After',
        ),
        [
          'paragraph Before',
          'code if a < b:\n    c()\nd',
          'paragraph After',
        ],
      );
    });

    test('in the language its class names', () {
      final document =
          ankiContent([
                '<pre><code class="hljs language-py">x</code></pre>',
              ], assetOf: files.get).editorJson['document']!
              as Map<String, Object?>;
      expect(document['children'], [
        {
          'type': 'code',
          'data': {
            'language': 'python',
            'delta': [
              {'insert': 'x'},
            ],
          },
        },
      ]);
    });

    test('but lines as before where it holds files or furigana, is in a '
        'list, or is blank', () {
      expect(blocks('<pre>a<img src="cat.png"></pre>'), [
        'paragraph a',
        'image <asset:asset-1>',
      ]);
      expect(blocks('<pre>a [sound:neko.mp3]</pre>'), [
        'paragraph a',
        'audio <asset:asset-2>',
      ]);
      expect(blocks('<pre><ruby>漢<rt>かん</rt></ruby></pre>'), [
        'paragraph 漢',
      ]);
      expect(
        blocks('<ul><li><pre>a</pre></li></ul>').join(),
        isNot(
          contains('code'),
        ),
      );
      expect(blocks('a<pre> </pre>'), ['paragraph a']);
    });

    test("a cloze's hidden part stays hidden in it, and is shown on the "
        'back', () {
      expect(
        blocks('<pre>x = {{c1::1}}</pre>', cloze: ClozeSide.front),
        ['code x = […]'],
      );
      expect(
        blocks('<pre>x = {{c1::1}}</pre>', cloze: ClozeSide.back),
        ['code x = 1'],
      );
    });
  });

  test('decodes entities', () {
    expect(blocks('&lt;tag&gt; &amp; more'), ['paragraph <tag> & more']);
  });

  test('turns lists into list items, nested ones as children', () {
    expect(
      blocks('<ul><li>one</li><li>two<ul><li>nested</li></ul></li></ul>'),
      [
        'bulleted_list one',
        'bulleted_list two',
        '  bulleted_list nested',
      ],
    );
    expect(blocks('<ol><li>first</li><li>second</li></ol>after'), [
      'numbered_list first',
      'numbered_list second',
      'paragraph after',
    ]);
  });

  test('turns images and sounds into blocks of the person files', () {
    expect(blocks('a pet<img src="cat.png">'), [
      'paragraph a pet',
      'image <${assetUrl('asset-1')}>',
    ]);
    expect(blocks('犬 [sound:neko.mp3]'), [
      'paragraph 犬',
      'audio <${assetUrl('asset-2')}>',
    ]);
    expect(blocks('<img src="my%20cat.png">'), ['image <${assetUrl('a3')}>']);
  });

  test('leaves out files it has none for, and keeps images from the web '
      'as such', () {
    expect(blocks('a<img src="missing.png">[sound:missing.mp3]'), [
      'paragraph a',
    ]);
    expect(blocks('<img src="https://example.com/x.png">'), [
      'image <https://example.com/x.png>',
    ]);
  });

  test('keeps the text of other elements', () {
    expect(blocks('<font color="red">red</font> text'), ['paragraph red text']);
    expect(blocks('a<script>alert(1)</script><style>b{}</style>'), [
      'paragraph a',
    ]);
  });

  test('hides cloze deletions on the front and shows them on the back', () {
    const html = '{{c1::Tokyo}} is the capital of {{c2::Japan::country}}';
    expect(blocks(html, cloze: ClozeSide.front), [
      'paragraph […] is the capital of [country]',
    ]);
    expect(blocks(html, cloze: ClozeSide.back), [
      'paragraph Tokyo is the capital of Japan',
    ]);
    expect(delta('{{c1::Tokyo}}').single, {'insert': '{{c1::Tokyo}}'});
  });

  test('puts several fields one after another', () {
    expect(
      ankiContent(['front', '', 'back'], assetOf: files.get).plainText,
      'front\nback',
    );
    expect(ankiContent(['', ' '], assetOf: files.get).isBlank, isTrue);
  });

  test('finds the media files a field refers to', () {
    expect(
      ankiMediaNames(
        '<img src="cat.png"> [sound:neko.mp3] <img src="http://x/y.png"><img src="">',
      ),
      {'cat.png', 'neko.mp3'},
    );
  });

  test("a ruby's reading becomes furigana on its text, each base its own", () {
    final content = ankiContent([
      '<ruby>漢<rp>(</rp><rt>かん</rt><rp>)</rp>字<rt>じ</rt></ruby>を読む',
    ], assetOf: files.get);
    final document = content.editorJson['document']! as Map<String, Object?>;
    final line = (document['children']! as List).single as Map;

    expect((line['data']! as Map)['delta'], [
      {
        'insert': '漢',
        'attributes': {'ruby': 'かん'},
      },
      {
        'insert': '字',
        'attributes': {'ruby': 'じ'},
      },
      {'insert': 'を読む'},
    ]);
  });
  test('formatting inside a ruby stays, with the reading over it', () {
    final content = ankiContent([
      '<ruby><b>漢</b>字<rt>かんじ</rt></ruby>',
    ], assetOf: files.get);
    final document = content.editorJson['document']! as Map<String, Object?>;
    final line = (document['children']! as List).single as Map;

    expect((line['data']! as Map)['delta'], [
      {
        'insert': '漢',
        'attributes': {'ruby': 'かんじ', 'bold': true},
      },
      {
        'insert': '字',
        'attributes': {'ruby': 'かんじ'},
      },
    ]);
  });

  test("Anki's bracket furigana becomes readings: the text before the "
      'brackets back to a space, the space dropped; a sound stays', () {
    expect(
      ankiBracketsToRuby('日本語[にほんご]を 勉強[べんきょう]する'),
      '<ruby>日本語<rt>にほんご</rt></ruby>を<ruby>勉強<rt>べんきょう</rt></ruby>する',
    );
    expect(
      ankiBracketsToRuby('<b>猫[ねこ]</b>'),
      '<b><ruby>猫<rt>ねこ</rt></ruby></b>',
    );
    expect(ankiBracketsToRuby('犬[sound:inu.mp3]'), '犬[sound:inu.mp3]');
  });

  test('the fields a note type shows through a furigana filter, whatever '
      'filters come with it', () {
    expect(
      ankiFuriganaFieldNames([
        '{{Expression}}',
        '{{FrontSide}}<hr id=answer>{{furigana:Reading}}<br>{{kanji:Word}}',
        '{{text:kana:Sentence}}{{#Meaning}}{{Meaning}}{{/Meaning}}',
      ]),
      {'Reading', 'Word', 'Sentence'},
    );
  });
}

extension on Map<String, String> {
  String? get(String name) => this[name];
}
