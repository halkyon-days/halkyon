import 'dart:math' as math;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:markdown/markdown.dart' as md;

/// What Markdown has no words of its own for, in the person's language: a
/// sound's link, a video's link without a caption, a spoiler's summary, a
/// callout's kind (as `calloutKindKey` names it) where it has no title, and
/// what stands for a file that can't be had.
typedef RichTextMarkdownTexts = ({
  String sound,
  String video,
  String spoiler,
  String Function(Object? kind) calloutName,
  String unavailable,
});

/// [content] as Markdown: CommonMark, with GitHub's tables and task lists,
/// formulas between dollars, furigana as HTML `<ruby>` and a spoiler as an
/// HTML `<details>`; code fenced, with its language. The
/// person's files (images, sounds) link to where [linkTo] says their asset
/// is; a YouTube video links to YouTube; a callout is a quote under its
/// title. Blocks that mean nothing outside the app (a study button) and
/// those of a newer app are left out. A file [linkTo] has no link for (one
/// this device can't have now) is named as unavailable.
String richContentToMarkdown(
  RichContent content, {
  required RichTextMarkdownTexts texts,
  required String? Function(String assetId) linkTo,
}) {
  final document = content.toDocument();
  _textForMarkdown(document.root);
  return _withoutExtraBlankLines(
    documentToMarkdown(
      document,
      customParsers: [
        _ImageParser(linkTo, texts.unavailable),
        _SoundParser(linkTo, texts.sound, texts.unavailable),
        _YoutubeParser(texts.video),
        const _MathParser(),
        _CalloutParser(texts.calloutName),
        _SpoilerParser(texts.spoiler),
        const _CodeParser(),
      ],
      // A blank line between blocks: Markdown runs lines without one into
      // one paragraph.
      lineBreak: '\n',
    ),
  ).trim();
}

/// [markdown] with no more than one blank line between blocks, as the
/// encoder leaves some; inside a fenced code block every line stays.
String _withoutExtraBlankLines(String markdown) {
  final lines = <String>[];
  // The fence of the code the line is in, which ends at one as long.
  String? fence;
  for (final line in markdown.split('\n')) {
    // A callout's code is quoted with it.
    final mark = RegExp(r'^(?:> ?)*(`{3,})(.*)$').firstMatch(line);
    if (fence == null) {
      fence = mark?.group(1);
    } else if (mark != null &&
        mark.group(1)!.length >= fence.length &&
        mark.group(2)!.trim().isEmpty) {
      fence = null;
    }
    if (fence != null || line.isNotEmpty || lines.lastOrNull != '') {
      lines.add(line);
    }
  }
  return lines.join('\n');
}

/// Prepares the text of every line under [node] for Markdown: what
/// Markdown would take as its own syntax escaped (`*`, `_`, `<`, a number
/// and a full stop starting a line, …), formulas as their LaTeX between
/// dollars, and furigana as HTML's ruby, which most Markdown viewers show
/// (`<ruby>漢字<rt>かんじ</rt></ruby>`): once around a run of text with one
/// reading, its pieces keeping their bold, links and the like.
void _textForMarkdown(Node node) {
  if (node.delta case final delta?) {
    final ops = delta.toList();
    final written = Delta();
    for (var i = 0; i < ops.length; i++) {
      final op = ops[i];
      if (op is! TextInsert) {
        written.add(op);
        continue;
      }
      final attributes = op.attributes;
      if (attributes?[inlineMathKey] == true) {
        written.insert('\$${op.text}\$');
        continue;
      }
      final reading = attributes?[rubyKey];
      if (reading is! String) {
        written.insert(
          _escaped(op.text, attributes, i == 0),
          attributes: attributes,
        );
        continue;
      }
      written.insert('<ruby>');
      for (; i < ops.length; i++) {
        final piece = ops[i];
        if (piece is! TextInsert || piece.attributes?[rubyKey] != reading) {
          break;
        }
        final rest = {...?piece.attributes}..remove(rubyKey);
        written.insert(
          _escaped(piece.text, piece.attributes, false),
          attributes: rest.isEmpty ? null : rest,
        );
      }
      i--;
      written.insert('<rt>${_htmlEscaped(reading)}</rt></ruby>');
    }
    node.updateAttributes({'delta': written.toJson()});
  }
  node.children.forEach(_textForMarkdown);
}

/// [text] with what Markdown would read as its syntax escaped by a
/// backslash; code as it is, as Markdown doesn't read inside it. [first]:
/// the text starts its line, where a number with a full stop, `-`, `+`
/// and `#` begin a list or heading.
String _escaped(String text, Attributes? attributes, bool first) {
  if (attributes?[AppFlowyRichTextKeys.code] == true) {
    return text;
  }
  var escaped = text.replaceAllMapped(
    RegExp(r'[\\`*_\[\]<>|~$]'),
    (match) => '\\${match[0]}',
  );
  if (first) {
    escaped = escaped
        .replaceFirstMapped(
          RegExp(r'^(\s*\d+)([.)])'),
          (m) => '${m[1]}\\${m[2]}',
        )
        .replaceFirstMapped(
          RegExp(r'^(\s*)([-+#])'),
          (m) => '${m[1]}\\${m[2]}',
        );
  }
  return escaped;
}

/// [text] for inside an HTML element.
String _htmlEscaped(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

class const _ImageParser(
  final String? Function(String assetId) _linkTo,
  final String _unavailable,
) extends NodeParser {
  @override
  String get id => ImageBlockKeys.type;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final url = node.attributes[ImageBlockKeys.url];
    final link = switch (assetIdOf(url)) {
      final id? => _linkTo(id),
      null => url is String ? url : null,
    };
    return link == null ? '*($_unavailable)*\n' : '![]($link)\n';
  }
}

class const _SoundParser(
  final String? Function(String assetId) _linkTo,
  final String _label,
  final String _unavailable,
) extends NodeParser {
  @override
  String get id => audioBlockType;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final id = assetIdOf(node.attributes['url']);
    if (id == null) {
      return '';
    }
    return switch (_linkTo(id)) {
      final link? => '[$_label]($link)\n',
      null => '*($_label: $_unavailable)*\n',
    };
  }
}

class const _YoutubeParser(final String _label) extends NodeParser {
  @override
  String get id => youtubeBlockType;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final video = node.attributes[youtubeVideoKey];
    if (video is! String || video.isEmpty) {
      return '';
    }
    final start = node.attributes[youtubeStartKey];
    final caption = node.attributes[youtubeCaptionKey];
    final link = Uri.https('www.youtube.com', '/watch', {
      'v': video,
      if (start is int && start > 0) 't': '${start}s',
    });
    return '[${caption is String && caption.trim().isNotEmpty ? caption.trim() : _label}]($link)\n';
  }
}

class const _MathParser() extends NodeParser {
  @override
  String get id => mathBlockType;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) =>
      switch (node.attributes[mathFormulaKey]) {
        final String formula when formula.trim().isNotEmpty =>
          '\$\$\n${formula.trim()}\n\$\$\n',
        _ => '',
      };
}

class const _CalloutParser(final String Function(Object? kind) _name)
    extends NodeParser {
  @override
  String get id => calloutBlockType;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final title = switch (node.attributes[calloutTitleKey]) {
      final String title when title.trim().isNotEmpty => title.trim(),
      _ => _name(node.attributes[calloutKindKey]),
    };
    final body = (encoder?.convertNodes(node.children) ?? '').trim();
    final lines = [
      '> **$title**',
      if (body.isNotEmpty) ...[
        '>',
        for (final line in body.split('\n'))
          if (line.isEmpty) '>' else '> $line',
      ],
    ];
    return '${lines.join('\n')}\n';
  }
}

class const _SpoilerParser(final String _summary) extends NodeParser {
  @override
  String get id => spoilerBlockType;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final text = DeltaMarkdownEncoder().convert(node.delta ?? Delta()).trim();
    return '<details><summary>$_summary</summary>\n\n$text\n\n</details>\n';
  }
}

/// Code, fenced by more backticks than any of its lines begins with.
class const _CodeParser() extends NodeParser {
  @override
  String get id => codeBlockType;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final code = textOfNode(node) ?? '';
    if (code.trim().isEmpty) {
      return '';
    }
    var longest = 2;
    for (final run in RegExp('`{3,}').allMatches(code)) {
      longest = math.max(longest, run.end - run.start);
    }
    final fence = '`' * (longest + 1);
    final language = node.attributes[codeLanguageKey];
    return '$fence${language is String ? language : ''}\n$code\n$fence\n';
  }
}

/// [markdown] read into the editor's document, as the editor's own reader
/// reads it, but keeping fenced and indented code, which that reader drops:
/// each a block of code, in the language its fence names (ADR 0062, D7).
Document markdownToRichDocument(String markdown) =>
    markdownToDocument(markdown, markdownParsers: const [_CodeReader()]);

class const _CodeReader() extends CustomMarkdownParser {
  @override
  List<Node> transform(
    md.Node element,
    List<CustomMarkdownParser> parsers, {
    MarkdownListType listType = MarkdownListType.unknown,
    int? startNumber,
  }) {
    if (element is! md.Element || element.tag != 'pre') {
      return const [];
    }
    final language = switch (element.children) {
      [final md.Element code, ...] => code.attributes['class'],
      _ => null,
    };
    return [
      codeNode((
        text: element.textContent.replaceFirst(RegExp(r'\n$'), ''),
        language: codeLanguageOf(language?.replaceFirst('language-', '')),
      )),
    ];
  }
}
