import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

/// Authors' Markdown in the panel.
void main() {
  test('shows what tasks are written with', () {
    expect(
      markdownHtml(
        'Finish the **merge**:\n\n```\ngit status\n```\n\n1. a `<b>`\n2. b',
      ),
      allOf(
        contains('<strong>merge</strong>'),
        contains('<pre><code>git status\n</code></pre>'),
        contains('<ol><li>a <code>&lt;b&gt;</code></li>'),
      ),
    );
  });

  test('HTML in it shows as it was typed', () {
    for (final html in [
      '<script>alert(1)</script>',
      '<img src=x onerror=alert(1)>',
      'a <button data-do="launch">b</button>',
      '<div onclick="x">\n\nc\n\n</div>',
    ]) {
      final shown = markdownHtml(html);
      expect(
        RegExp('<(?!/?p>)').hasMatch(shown),
        isFalse,
        reason: '$html gave $shown',
      );
      expect(shown, contains('&lt;'));
    }
  });

  test('a link leads to the web or nowhere', () {
    expect(
      markdownHtml('[a](https://git-scm.com/docs?a=1&b="x)'),
      isNot(contains('"x')),
    );
    expect(
      markdownHtml('[git](https://git-scm.com)'),
      contains('<a href="https:&#47;&#47;git-scm.com">git</a>'),
    );
    for (final url in ['javascript:alert(1)', 'command:x', 'asset:1']) {
      final shown = markdownHtml('[a]($url) ![picture]($url)');
      expect(shown, isNot(contains('href')));
      expect(shown, isNot(contains('src')));
      expect(shown, contains('picture'));
    }
  });
}
