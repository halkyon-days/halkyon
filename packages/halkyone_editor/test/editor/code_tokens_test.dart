import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/src/editor/code_colours.dart';
import 'package:halkyone_editor/src/editor/code_tokens.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What each piece of [text] is, as it is written in [language].
List<(String, CodeToken)> tokens(String text, String? language) => [
  for (final (:start, :end, :token) in codeTokens(text, language))
    (text.substring(start, end), token),
];

double contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
}

/// Code's colours (Halkyon's ADR 0062, D8).
void main() {
  test('tells keywords, strings, numbers, types and comments apart', () {
    final found = tokens("final int x = 1; // one\nprint('a');", 'dart');

    expect(found, contains(('final', CodeToken.keyword)));
    expect(found, contains(('int', CodeToken.type)));
    expect(found, contains(('1', CodeToken.number)));
    expect(found, contains(('// one', CodeToken.comment)));
    expect(found, contains(("'a'", CodeToken.string)));
  });

  test('every language offered colours something', () {
    const samples = {
      'bash': 'echo "a" # b',
      'c': 'int a = 1; // b',
      'csharp': 'public class A { }',
      'cpp': 'return 1; // b',
      'css': 'a { color: #fff; }',
      'dart': 'final a = 1;',
      'dockerfile': 'FROM debian',
      'elixir': 'def a do',
      'go': 'func main() {}',
      'haskell': 'module A where',
      'html': '<a href="b">c</a>',
      'java': 'class A { }',
      'javascript': 'const a = 1;',
      'json': '{"a": 1}',
      'julia': 'function a() end',
      'kotlin': 'val a = 1',
      'latex': r'\section{a}',
      'lua': 'local a = 1',
      'markdown': '# a',
      'matlab': 'function a = b()',
      'perl': r'my $a = 1;',
      'php': '<?php echo "a";',
      'powershell': 'function a { }',
      'python': 'def a(): pass',
      'r': 'a <- function() 1',
      'ruby': 'def a; end',
      'rust': 'fn main() {}',
      'scala': 'class A',
      'sql': 'SELECT 1 FROM a',
      'swift': 'let a = 1',
      'typescript': 'let a: string = "b";',
      'xml': '<a b="c"/>',
      'yaml': 'a: 1',
    };
    expect(samples.keys.toSet(), codeLanguages.keys.toSet());
    for (final MapEntry(key: language, value: sample) in samples.entries) {
      expect(codeTokens(sample, language), isNotEmpty, reason: language);
    }
  });

  test('no language, one it does not know, and very long code show plain', () {
    expect(codeTokens('final a = 1;', null), isEmpty);
    expect(codeTokens('+.', 'brainfuck'), isEmpty);
    expect(
      codeTokens('final a = 1;\n' * 2000, 'dart'),
      isEmpty,
    );
  });

  test('pieces are in order, apart and within the text', () {
    const text =
        r'<style>a { color: red }</style><script>let a = `b${c}`;'
        '</script>';
    var at = 0;
    for (final (:start, :end, token: _) in codeTokens(text, 'html')) {
      expect(start, greaterThanOrEqualTo(at));
      expect(end, greaterThan(start));
      at = end;
    }
    expect(at, lessThanOrEqualTo(text.length));
  });

  test('nothing that is typed throws, whatever the language', () {
    for (final language in codeLanguages.keys) {
      for (final text in const ['"', '{{{', '/*', '<a', r'\', '漢字 "', '']) {
        expect(() => codeTokens(text, language), returnsNormally);
      }
    }
  });

  group('while typing', () {
    test('pieces move with the text, the one typed in grows', () {
      const before = 'final a = "b";';
      const after = 'final ab = "bc";';
      final moved = movedTokens(
        movedTokens(codeTokens(before, 'dart'), before, 'final ab = "b";'),
        'final ab = "b";',
        after,
      );

      expect(
        [
          for (final (:start, :end, :token) in moved)
            (after.substring(start, end), token),
        ],
        [('final', CodeToken.keyword), ('"bc"', CodeToken.string)],
      );
    });

    test('what is deleted takes its pieces with it', () {
      const before = 'final a = "b";';
      final moved = movedTokens(codeTokens(before, 'dart'), before, 'final');

      expect(moved, [(start: 0, end: 5, token: CodeToken.keyword)]);
      expect(movedTokens(codeTokens(before, 'dart'), before, ''), isEmpty);
    });
  });

  for (final brightness in Brightness.values) {
    test('every colour keeps its contrast in ${brightness.name}, on the '
        'marked line too', () {
      final theme = appTheme(brightness);
      final box = theme.colorScheme.surfaceContainer;
      for (final ground in [
        box,
        Color.alphaBlend(codeLineColour(theme), box),
      ]) {
        for (final token in CodeToken.values) {
          expect(
            contrast(codeColour(theme, token), ground),
            greaterThanOrEqualTo(4.5),
            reason: '$token',
          );
        }
        expect(
          contrast(codeNumberColour(theme), ground),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  }

  test('a span shows the text as it is', () {
    const text = "final a = 'b'; // c";
    final span = codeSpan(
      appTheme(Brightness.light),
      text,
      codeTokens(text, 'dart'),
    );

    expect(span.toPlainText(), text);
  });
}
