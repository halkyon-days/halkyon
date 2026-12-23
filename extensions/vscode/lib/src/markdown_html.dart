import 'dart:convert';

import 'package:markdown/markdown.dart';

/// HTML for what an author wrote in Markdown. Others wrote it, so it is made
/// of the few elements named here and escaped text alone: HTML in it shows
/// as it was typed, and a link leads to the web or nowhere.
String markdownHtml(String markdown) {
  final writer = _Writer();
  final document = Document(
    extensionSet: ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  );
  for (final node in document.parse(markdown)) {
    node.accept(writer);
  }
  return '${writer._html}';
}

/// [text] as HTML shows it.
String escaped(String text) => const HtmlEscape().convert(text);

class _Writer() implements NodeVisitor {
  final _html = StringBuffer();

  static const _allowed = {
    'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'em', 'strong', 'del', 'code', //
    'pre', 'blockquote', 'ul', 'ol', 'li', 'table', 'thead', 'tbody', 'tr',
    'th', 'td',
  };

  @override
  bool visitElementBefore(Element element) {
    switch (element.tag) {
      case 'br' || 'hr':
        _html.write('<${element.tag}>');
        return false;
      case 'img':
        _html.write(escaped(element.attributes['alt'] ?? ''));
        return false;
      case 'input':
        _html.write(element.attributes.containsKey('checked') ? '☑ ' : '☐ ');
        return false;
      case 'a':
        _html.write(
          _leadsToTheWeb(element)
              ? '<a href="${escaped(element.attributes['href']!)}">'
              : '<span>',
        );
      case final tag when _allowed.contains(tag):
        final start = int.tryParse(element.attributes['start'] ?? '');
        _html.write(start == null ? '<$tag>' : '<$tag start="$start">');
      default:
    }
    return true;
  }

  @override
  void visitElementAfter(Element element) {
    switch (element.tag) {
      case 'a':
        _html.write(_leadsToTheWeb(element) ? '</a>' : '</span>');
      case final tag when _allowed.contains(tag):
        _html.write('</$tag>');
      default:
    }
  }

  @override
  void visitText(Text text) => _html.write(escaped(text.text));

  static bool _leadsToTheWeb(Element link) {
    final uri = Uri.tryParse(link.attributes['href'] ?? '');
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
  }
}
