import 'dart:convert';

import 'package:halkyone_content/src/rich_text/code_languages.dart';
import 'package:halkyone_content/src/rich_text/content_blocks.dart';
import 'package:halkyone_content/src/rich_text/rich_content.dart';
import 'package:markdown/markdown.dart' as md;

/// Rich text as Markdown and back, in pure Dart, for Halkyon's agent (Halkyon's
/// ADR 0065, D10): what it reads of a studyset, and what it writes into a
/// draft.
///
/// CommonMark with GitHub's tables, task lists and strikethrough, and for
/// what Halkyon's editor has beyond it:
///
/// - a callout as Obsidian writes one, `> [!tip] Title`, `> [!tip]- Title`
///   folded, its blocks quoted below;
/// - a formula on its own line fenced as `math`, one within a line between
///   dollars, `$e^x$`;
/// - text above text as `{漢字|かんじ}`;
/// - `<u>`, `<sup>` and `<sub>` around text without other formats;
/// - a YouTube video as an image of its address, its caption the image's
///   text, `![Caption](https://www.youtube.com/watch?v=…&t=30s)`;
/// - an empty paragraph as `<br>` on a line of its own.
///
/// [write] writes every other block, or one these can't say exactly, as the
/// editor's JSON fenced as `halkyon`, so nothing is lost: it checks each block
/// it writes by reading it back. [read] takes those too, and refuses what it
/// can't keep (other HTML, footnotes, an image within a line) with a
/// [RichMarkdownRefused], rather than dropping it.
abstract final class RichMarkdown() {
  /// [content] as Markdown.
  static String write(RichContent content) {
    final children = switch (content.editorJson['document']) {
      {'children': final List<Object?> children} => children,
      _ => const <Object?>[],
    };
    return _writeBlocks(children.cast<Map<String, Object?>>());
  }

  /// [markdown] as rich text; a [RichMarkdownRefused] for what it can't
  /// keep.
  static RichContent read(String markdown) => RichContent({
    'document': {'type': 'page', 'children': _readBlocks(markdown)},
  });
}

/// Why Markdown can't become rich text as it is: [reason], in English for the
/// agent's model to read.
final class const RichMarkdownRefused(final String reason)
    implements Exception {
  @override
  String toString() => 'RichMarkdownRefused: $reason';
}

/// The fence's language of a block written as the editor's JSON.
const _jsonFence = 'halkyon';

/// The fence's language of a formula on its own line.
const _mathFence = 'math';

// ─── Writing ────────────────────────────────────────────────────────────────

/// A block Markdown can't say exactly.
final class const _Unwritable() implements Exception;

String _writeBlocks(List<Map<String, Object?>> blocks) {
  final out = StringBuffer();
  int? number;
  Map<String, Object?>? before;
  for (final block in blocks) {
    final type = block['type'];
    if (type == 'numbered_list') {
      number = before?['type'] == 'numbered_list'
          ? number! + 1
          : switch (_data(block)['number']) {
              final num start => start.toInt(),
              _ => 1,
            };
    }
    if (before != null) {
      out.write(_inOneList(before, block) ? '\n' : '\n\n');
    }
    out.write(_writeChecked(block, number ?? 1));
    before = block;
  }
  return out.toString();
}

/// Whether [a] and [b] follow each other in one Markdown list.
bool _inOneList(Map<String, Object?> a, Map<String, Object?> b) {
  const bullets = {'bulleted_list', 'todo_list'};
  return (bullets.contains(a['type']) && bullets.contains(b['type'])) ||
      (a['type'] == 'numbered_list' && b['type'] == 'numbered_list');
}

/// [block] as Markdown that reads back as it is, else as its JSON.
String _writeChecked(Map<String, Object?> block, int number) {
  try {
    final markdown = _writeBlock(block, number);
    final read = _readBlocks(markdown);
    if (read.length == 1 && _same(read.single, block)) {
      return markdown;
    }
  } on _Unwritable {
    // Written as JSON below.
  } on RichMarkdownRefused {
    // Written as JSON below.
  }
  return _fenced(
    const JsonEncoder.withIndent('  ').convert(block),
    _jsonFence,
  );
}

String _writeBlock(Map<String, Object?> block, int number) {
  final data = _data(block);
  final children = _children(block);
  switch (block['type']) {
    case 'paragraph':
      if (children.isNotEmpty) {
        throw const _Unwritable();
      }
      final text = _writeDelta(data['delta']);
      return text.isEmpty ? '<br>' : text;
    case 'heading':
      final level = data['level'];
      final text = _writeDelta(data['delta'], breaks: false);
      if (level is! num || level < 1 || level > 6 || children.isNotEmpty) {
        throw const _Unwritable();
      }
      return '${'#' * level.toInt()} $text';
    case 'quote':
      final text = _writeDelta(data['delta']);
      return _prefixed(
        [
          if (text.isNotEmpty) text,
          if (children.isNotEmpty) _writeBlocks(children),
        ].join('\n\n'),
        '> ',
        '>',
      );
    case 'bulleted_list':
      return _item('- ', data, children);
    case 'todo_list':
      return _item(
        data['checked'] == true ? '- [x] ' : '- [ ] ',
        data,
        children,
        indent: 2,
      );
    case 'numbered_list':
      return _item('$number. ', data, children);
    case 'divider':
      return '---';
    case 'image':
      final url = data[_url];
      if (url is! String || url.isEmpty || children.isNotEmpty) {
        throw const _Unwritable();
      }
      return '![](${_linkTarget(url)})';
    case youtubeBlockType:
      final video = data[youtubeVideoKey];
      if (video is! String) {
        throw const _Unwritable();
      }
      final start = data[youtubeStartKey];
      final link = Uri.https('www.youtube.com', '/watch', {
        'v': video,
        if (start is num && start > 0) 't': '${start.toInt()}s',
      });
      final caption = switch (data[youtubeCaptionKey]) {
        final String caption => _escaped(caption, lineStart: false),
        _ => '',
      };
      return '![$caption]($link)';
    case codeBlockType:
      final code = _plainOf(data['delta']);
      final language = switch (data[codeLanguageKey]) {
        final String language => language,
        _ => '',
      };
      if (language == _mathFence || language == _jsonFence) {
        throw const _Unwritable();
      }
      return _fenced(code, language);
    case mathBlockType:
      return _fenced(
        switch (data[mathFormulaKey]) {
          final String formula => formula,
          _ => throw const _Unwritable(),
        },
        _mathFence,
      );
    case calloutBlockType:
      final kind = data[calloutKindKey];
      final title = switch (data[calloutTitleKey]) {
        final String title when title.trim().isNotEmpty => ' $title',
        _ => '',
      };
      final folded = data[calloutFoldedKey] == true ? '-' : '';
      final body = _writeBlocks(children);
      return [
        '> [!$kind]$folded$title',
        if (body.isNotEmpty) _prefixed(body, '> ', '>'),
      ].join('\n');
    case 'table':
      return _table(data, children);
    default:
      throw const _Unwritable();
  }
}

/// A list item: [marker], its text, its blocks indented below it.
String _item(
  String marker,
  Map<String, Object?> data,
  List<Map<String, Object?>> children, {
  int? indent,
}) {
  final width = indent ?? marker.length;
  final text = _writeDelta(data['delta']);
  // A list goes right below the item's text; anything else after a blank
  // line, as it would join the text's paragraph.
  const lists = {'bulleted_list', 'numbered_list', 'todo_list'};
  final lines = [
    if (text.isNotEmpty) text,
    if (children.isNotEmpty) _writeBlocks(children),
  ].join(lists.contains(children.firstOrNull?['type']) ? '\n' : '\n\n');
  final indented = _prefixed(lines, ' ' * width, '');
  return '$marker${indented.substring(width.clamp(0, indented.length))}';
}

String _table(Map<String, Object?> data, List<Map<String, Object?>> cells) {
  final columns = data['colsLen'];
  final rows = data['rowsLen'];
  if (columns is! num || rows is! num || columns < 1 || rows < 1) {
    throw const _Unwritable();
  }
  final grid = List.generate(
    rows.toInt(),
    (_) => List<String?>.filled(columns.toInt(), null),
  );
  for (final cell in cells) {
    final cellData = _data(cell);
    final (column, row) = (cellData['colPosition'], cellData['rowPosition']);
    if (cell['type'] != 'table/cell' ||
        column is! num ||
        row is! num ||
        column >= columns ||
        row >= rows) {
      throw const _Unwritable();
    }
    final content = _children(cell);
    final text = switch (content) {
      [] => '',
      [final only]
          when only['type'] == 'paragraph' && _children(only).isEmpty =>
        _writeDelta(_data(only)['delta'], breaks: false),
      _ => throw const _Unwritable(),
    };
    grid[row.toInt()][column.toInt()] = text.replaceAll('|', r'\|');
  }
  if (grid.any((row) => row.contains(null))) {
    throw const _Unwritable();
  }
  String line(List<String?> row) => '| ${row.join(' | ')} |';
  return [
    line(grid.first),
    line(List.filled(columns.toInt(), '---')),
    for (final row in grid.skip(1)) line(row),
  ].join('\n');
}

/// [text] fenced by more backticks than any of its lines begins with.
String _fenced(String text, String language) {
  var longest = 2;
  for (final run in RegExp('`{3,}').allMatches(text)) {
    longest = run.end - run.start > longest ? run.end - run.start : longest;
  }
  final fence = '`' * (longest + 1);
  return '$fence$language\n$text\n$fence';
}

/// Every line of [text] after [prefix], an empty one after [empty].
String _prefixed(String text, String prefix, String empty) => [
  for (final line in text.split('\n'))
    if (line.isEmpty) empty else '$prefix$line',
].join('\n');

/// The formats around a run of text, the outermost first.
const _outerMarks = ['href', 'bold', 'italic', 'strikethrough'];

/// The formats of a run's text itself, each written alone.
const _innerMarks = {
  'code',
  inlineMathKey,
  rubyKey,
  'underline',
  'superscript',
  'subscript',
};

/// A run's text with the formats of [delta], as Markdown; line breaks as a
/// backslash ending the line, or none where [breaks] is false.
String _writeDelta(Object? delta, {bool breaks = true}) {
  final runs = _normalDelta(delta);
  final out = StringBuffer();
  // The formats open, the outermost first, a link by its target.
  final open = <(String, Object?)>[];
  var pending = '';
  var lineStart = true;
  for (final run in runs) {
    final text = run['insert'];
    if (text is! String) {
      throw const _Unwritable();
    }
    final attributes = switch (run['attributes']) {
      final Map<String, Object?> attributes => attributes,
      _ => const <String, Object?>{},
    };
    if (attributes.keys.any(
      (key) => !_outerMarks.contains(key) && !_innerMarks.contains(key),
    )) {
      throw const _Unwritable();
    }
    final inner = [
      for (final key in _innerMarks)
        if (attributes[key] != null) key,
    ];
    if (inner.length > 1) {
      throw const _Unwritable();
    }
    if (!breaks && text.contains('\n')) {
      throw const _Unwritable();
    }
    final blank = text.trim().isEmpty && inner.isEmpty;
    final wanted = blank
        ? [...open]
        : [
            for (final key in _outerMarks)
              if (attributes[key] case final value? when value != false)
                (key, value),
          ];
    var common = 0;
    while (common < open.length &&
        common < wanted.length &&
        open[common] == wanted[common]) {
      common++;
    }
    final lead = blank ? text : RegExp(r'^\s*').stringMatch(text)!;
    final trail = blank ? '' : RegExp(r'\s*$').stringMatch(text)!;
    final core = blank
        ? ''
        : text.substring(lead.length, text.length - trail.length);
    for (final mark in open.sublist(common).reversed) {
      out.write(_closing(mark));
    }
    open.removeRange(common, open.length);
    out
      ..write(_breaks(pending))
      ..write(_breaks(lead));
    if (pending.isNotEmpty || lead.isNotEmpty) {
      lineStart = '$pending$lead'.endsWith('\n') || (lineStart && out.isEmpty);
    }
    for (final mark in wanted.sublist(common)) {
      out.write(_opening(mark));
      open.add(mark);
    }
    if (core.isNotEmpty) {
      out.write(
        _inner(core, inner.firstOrNull, attributes, lineStart: lineStart),
      );
      lineStart = core.endsWith('\n');
    }
    pending = trail;
  }
  for (final mark in open.reversed) {
    out.write(_closing(mark));
  }
  out.write(_breaks(pending));
  return out.toString();
}

/// [text]'s line breaks as Markdown's: a backslash ending the line.
String _breaks(String text) => text.replaceAll('\n', '\\\n');

String _opening((String, Object?) mark) => switch (mark.$1) {
  'href' => '[',
  'bold' => '**',
  'italic' => '*',
  _ => '~~',
};

String _closing((String, Object?) mark) => switch (mark) {
  ('href', final String target) => '](${_linkTarget(target)})',
  ('href', _) => throw const _Unwritable(),
  ('bold', _) => '**',
  ('italic', _) => '*',
  _ => '~~',
};

/// [target] as a link's, in angle brackets where it holds a space or a
/// bracket.
String _linkTarget(String target) {
  if (target.contains(RegExp(r'[<>\n]'))) {
    throw const _Unwritable();
  }
  return target.contains(RegExp(r'[\s()]')) ? '<$target>' : target;
}

/// The text of one run, written in its own format [mark].
String _inner(
  String text,
  String? mark,
  Map<String, Object?> attributes, {
  required bool lineStart,
}) {
  switch (mark) {
    case null:
      return text
          .split('\n')
          .indexed
          .map(
            (line) => _escaped(line.$2, lineStart: lineStart || line.$1 > 0),
          )
          .join('\\\n');
    case 'code':
      if (text.contains('\n')) {
        throw const _Unwritable();
      }
      var longest = 0;
      for (final run in RegExp('`+').allMatches(text)) {
        longest = run.end - run.start > longest ? run.end - run.start : longest;
      }
      final ticks = '`' * (longest + 1);
      final padded = text.startsWith('`') || text.endsWith('`')
          ? ' $text '
          : text;
      return '$ticks$padded$ticks';
    case inlineMathKey:
      if (text.contains(RegExp(r'[$\n]'))) {
        throw const _Unwritable();
      }
      return '\$$text\$';
    case rubyKey:
      final reading = attributes[rubyKey];
      if (reading is! String ||
          '$text$reading'.contains(RegExp(r'[{}|\n]')) ||
          reading.trim() != reading ||
          reading.isEmpty) {
        throw const _Unwritable();
      }
      return '{$text|$reading}';
    default:
      if (text.contains(RegExp('[<\n]'))) {
        throw const _Unwritable();
      }
      final tag = switch (mark) {
        'underline' => 'u',
        'superscript' => 'sup',
        _ => 'sub',
      };
      return '<$tag>$text</$tag>';
  }
}

/// [text] with what Markdown would read as its own escaped by a backslash;
/// [lineStart]: it starts a line, where a number with a full stop, `#`, `-`,
/// `+`, `=` and `>` begin something else.
String _escaped(String text, {required bool lineStart}) {
  var escaped = text.replaceAllMapped(
    RegExp(r'[\\`*_\[\]<>{}|~$&!]'),
    (match) => '\\${match[0]}',
  );
  if (lineStart) {
    escaped = escaped
        .replaceFirstMapped(
          RegExp(r'^(\s*\d+)([.)])'),
          (m) => '${m[1]}\\${m[2]}',
        )
        .replaceFirstMapped(
          RegExp(r'^(\s*)([-+#=])'),
          (m) => '${m[1]}\\${m[2]}',
        );
  }
  return escaped;
}

/// The plain text of [delta].
String _plainOf(Object? delta) => [
  if (delta is List<Object?>)
    for (final operation in delta)
      if (operation case {'insert': final String text}) text,
].join();

// ─── Reading ────────────────────────────────────────────────────────────────

List<Map<String, Object?>> _readBlocks(String markdown) {
  final document = md.Document(
    encodeHtml: false,
    extensionSet: md.ExtensionSet(
      const [
        _CalloutSyntax(),
        md.FencedCodeBlockSyntax(),
        md.TableSyntax(),
        md.UnorderedListWithCheckboxSyntax(),
        md.OrderedListWithCheckboxSyntax(),
        md.FootnoteDefSyntax(),
      ],
      [
        _TextMarkSyntax('u'),
        _TextMarkSyntax('sup'),
        _TextMarkSyntax('sub'),
        _HtmlSyntax(),
        _RubySyntax(),
        _InlineMathSyntax(),
        md.StrikethroughSyntax(),
      ],
    ),
  );
  return _blocksOf(document.parse(markdown.replaceAll('\r\n', '\n')));
}

const _url = 'url';

List<Map<String, Object?>> _blocksOf(List<md.Node> nodes) => [
  for (final node in nodes) ..._blockOf(node),
];

List<Map<String, Object?>> _blockOf(md.Node node) {
  if (node is md.Text) {
    // HTML on lines of its own.
    if (node.text.trim() == '<br>') {
      return [_textBlock('paragraph', const [])];
    }
    if (node.text.trim().isEmpty) {
      return const [];
    }
    throw RichMarkdownRefused('HTML is not kept: ${_shortened(node.text)}');
  }
  if (node is! md.Element) {
    throw RichMarkdownRefused('Unknown Markdown: ${node.textContent}');
  }
  final tag = node.tag;
  final children = node.children ?? const <md.Node>[];
  switch (tag) {
    case 'p':
      if (children case [final md.Element image] when image.tag == 'img') {
        return [_image(image)];
      }
      return [_textBlock('paragraph', _deltaOf(children))];
    case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
      return [
        _textBlock(
          'heading',
          _deltaOf(children),
          data: {'level': int.parse(tag.substring(1))},
        ),
      ];
    case 'blockquote':
      final (delta, rest) = _leadingText(children);
      return [_textBlock('quote', delta, children: _blocksOf(rest))];
    case 'ul' || 'ol':
      final start = int.tryParse(node.attributes['start'] ?? '');
      return [
        for (final (index, item) in children.whereType<md.Element>().indexed)
          _listItem(
            item,
            ordered: tag == 'ol',
            start: index == 0 ? start : null,
          ),
      ];
    case 'pre':
      final code = switch (children) {
        [final md.Element code] when code.tag == 'code' => code,
        _ => throw const RichMarkdownRefused('Malformed code.'),
      };
      final info = code.attributes['class']?.replaceFirst('language-', '');
      final text = code.textContent.replaceFirst(RegExp(r'\n$'), '');
      return [_fencedBlock(text, info)];
    case 'hr':
      return [
        {'type': 'divider'},
      ];
    case 'table':
      return [_tableOf(node)];
    case _CalloutSyntax.tag:
      final blocks = _blocksOf(children);
      return [
        {
          'type': calloutBlockType,
          'data': {
            calloutKindKey: node.attributes[calloutKindKey],
            if (node.attributes[calloutTitleKey] case final title?
                when title.isNotEmpty)
              calloutTitleKey: title,
            if (node.attributes[calloutFoldedKey] == 'true')
              calloutFoldedKey: true,
          },
          'children': blocks.isEmpty
              ? [_textBlock('paragraph', const [])]
              : blocks,
        },
      ];
    case 'section' || 'sup' when node.attributes.containsKey('class'):
      throw const RichMarkdownRefused('Footnotes are not kept.');
    default:
      throw RichMarkdownRefused('<$tag> is not kept.');
  }
}

Map<String, Object?> _textBlock(
  String type,
  List<Map<String, Object?>> delta, {
  Map<String, Object?> data = const {},
  List<Map<String, Object?>> children = const [],
}) => {
  'type': type,
  'data': {...data, 'delta': delta},
  if (children.isNotEmpty) 'children': children,
};

/// The text [nodes] begin with, as a delta, and the blocks after it: a list
/// item's or a quote's, held directly or in a first paragraph.
(List<Map<String, Object?>>, List<md.Node>) _leadingText(List<md.Node> nodes) {
  final inline = nodes.takeWhile((node) => !_isBlock(node)).toList();
  final rest = nodes.skip(inline.length).toList();
  if (inline.isNotEmpty) {
    return (_deltaOf(inline), rest);
  }
  if (rest case [final md.Element first, ...] when first.tag == 'p') {
    if (first.children case [final md.Element only] when only.tag == 'img') {
      return (const [], rest);
    }
    return (_deltaOf(first.children ?? const []), rest.skip(1).toList());
  }
  return (const [], rest);
}

const _blockTags = {
  'p',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'blockquote',
  'ul',
  'ol',
  'pre',
  'hr',
  'table',
  _CalloutSyntax.tag,
};

bool _isBlock(md.Node node) =>
    node is md.Element && _blockTags.contains(node.tag);

Map<String, Object?> _listItem(
  md.Element item, {
  required bool ordered,
  required int? start,
}) {
  var nodes = item.children ?? const <md.Node>[];
  bool? checked;
  // A task's box, before its text or in its first paragraph.
  bool? boxOf(List<md.Node> nodes) => switch (nodes) {
    [final md.Element input, ...] when input.tag == 'input' =>
      input.attributes['checked'] == 'true',
    _ => null,
  };
  if (item.attributes['class'] == 'task-list-item') {
    if (boxOf(nodes) case final box?) {
      checked = box;
      nodes = nodes.skip(1).toList();
    } else if (nodes case [final md.Element first, ...]
        when first.tag == 'p' && boxOf(first.children ?? const []) != null) {
      checked = boxOf(first.children!);
      nodes = [
        md.Element(first.tag, first.children!.skip(1).toList()),
        ...nodes.skip(1),
      ];
    }
  }
  final (delta, rest) = _leadingText(_withoutLeadingSpace(nodes));
  final children = _blocksOf(rest);
  if (checked != null) {
    return _textBlock(
      'todo_list',
      delta,
      data: {'checked': checked},
      children: children,
    );
  }
  return _textBlock(
    ordered ? 'numbered_list' : 'bulleted_list',
    delta,
    data: {if (ordered && start != null && start != 1) 'number': start},
    children: children,
  );
}

/// [nodes] without the space a task's box leaves before its text.
List<md.Node> _withoutLeadingSpace(List<md.Node> nodes) => switch (nodes) {
  [final md.Text first, ...] when first.text.startsWith(' ') => [
    md.Text(first.text.substring(1)),
    ...nodes.skip(1),
  ],
  [final md.Element p, ...] when p.tag == 'p' => [
    md.Element(p.tag, _withoutLeadingSpace(p.children ?? const [])),
    ...nodes.skip(1),
  ],
  _ => nodes,
};

Map<String, Object?> _image(md.Element image) {
  final source = image.attributes['src'] ?? '';
  final alt = image.attributes['alt'] ?? '';
  final link = Uri.tryParse(source);
  final video = switch (link) {
    Uri(host: 'www.youtube.com' || 'youtube.com' || 'm.youtube.com') =>
      link.queryParameters['v'],
    Uri(host: 'youtu.be') => link.pathSegments.firstOrNull,
    _ => null,
  };
  if (video != null && video.isNotEmpty) {
    final start = int.tryParse(
      (link!.queryParameters['t'] ?? '').replaceFirst(RegExp(r's$'), ''),
    );
    return {
      'type': youtubeBlockType,
      'data': {
        youtubeVideoKey: video,
        if (start != null && start > 0) youtubeStartKey: start,
        if (alt.isNotEmpty) youtubeCaptionKey: alt,
      },
    };
  }
  if (source.isEmpty) {
    throw const RichMarkdownRefused('An image without its address.');
  }
  return {
    'type': 'image',
    'data': {_url: source, 'align': 'center'},
  };
}

Map<String, Object?> _fencedBlock(String text, String? info) {
  switch (info) {
    case _mathFence:
      return {
        'type': mathBlockType,
        'data': {mathFormulaKey: text},
      };
    case _jsonFence:
      final Object? json;
      try {
        json = jsonDecode(text);
      } on FormatException catch (error) {
        throw RichMarkdownRefused(
          'A `$_jsonFence` block that is no JSON: ${error.message}',
        );
      }
      if (json
          case {'type': final String _} && final Map<String, Object?> block) {
        return block;
      }
      throw const RichMarkdownRefused(
        'A `$_jsonFence` block must hold one block, an object with its '
        '"type".',
      );
    default:
      final language = codeLanguageOf(info);
      return {
        'type': codeBlockType,
        'data': {
          'delta': [
            if (text.isNotEmpty) {'insert': text},
          ],
          codeLanguageKey: ?language,
        },
      };
  }
}

Map<String, Object?> _tableOf(md.Element table) {
  List<List<md.Element>> rowsIn(String section) => [
    for (final part in table.children ?? const <md.Node>[])
      if (part is md.Element && part.tag == section)
        for (final row in part.children ?? const <md.Node>[])
          if (row is md.Element && row.tag == 'tr')
            (row.children ?? const <md.Node>[])
                .whereType<md.Element>()
                .toList(),
  ];
  final rows = [...rowsIn('thead'), ...rowsIn('tbody')];
  final columns = rows.firstOrNull?.length ?? 0;
  if (columns == 0) {
    throw const RichMarkdownRefused('A table without columns.');
  }
  return {
    'type': 'table',
    'data': {'colsLen': columns, 'rowsLen': rows.length},
    'children': [
      for (var column = 0; column < columns; column++)
        for (var row = 0; row < rows.length; row++)
          {
            'type': 'table/cell',
            'data': {'colPosition': column, 'rowPosition': row},
            'children': [
              _textBlock(
                'paragraph',
                column < rows[row].length
                    ? _deltaOf(rows[row][column].children ?? const [])
                    : const [],
              ),
            ],
          },
    ],
  };
}

/// The runs of text [nodes] hold within a line, merged where their formats
/// are the same.
List<Map<String, Object?>> _deltaOf(List<md.Node> nodes) {
  final runs = <Map<String, Object?>>[];
  void add(String text, Map<String, Object?> attributes) {
    if (text.isEmpty) {
      return;
    }
    runs.add({
      'insert': text,
      if (attributes.isNotEmpty) 'attributes': {...attributes},
    });
  }

  void visit(md.Node node, Map<String, Object?> attributes) {
    switch (node) {
      case md.Text(:final text):
        // A line break within a paragraph is a space, as Markdown shows it.
        add(text.replaceAll('\n', ' '), attributes);
      case md.Element(tag: 'br'):
        add('\n', attributes);
      case md.Element(tag: 'code'):
        add(node.textContent, {...attributes, 'code': true});
      case md.Element(:final tag, :final children?)
          when _formatOf.containsKey(tag):
        for (final child in children) {
          visit(child, {...attributes, _formatOf[tag]!: true});
        }
      case md.Element(tag: 'a', :final children):
        final target = node.attributes['href'] ?? '';
        for (final child in children ?? const <md.Node>[]) {
          visit(child, {...attributes, 'href': Uri.decodeFull(target)});
        }
      case md.Element(:final tag) when const {'u', 'sup', 'sub'}.contains(tag):
        add(node.textContent, {
          ...attributes,
          switch (tag) {
            'u' => 'underline',
            'sup' => 'superscript',
            _ => 'subscript',
          }: true,
        });
      case md.Element(tag: _InlineMathSyntax.tag):
        add(node.textContent, {...attributes, inlineMathKey: true});
      case md.Element(tag: _RubySyntax.tag):
        add(node.textContent, {
          ...attributes,
          rubyKey: node.attributes[_RubySyntax.readingKey],
        });
      case md.Element(tag: 'img'):
        throw const RichMarkdownRefused(
          'An image within a line of text: give it a paragraph of its own.',
        );
      case md.Element(tag: 'input'):
        throw const RichMarkdownRefused('A checkbox outside a task list.');
      case md.Element(:final tag):
        throw RichMarkdownRefused('<$tag> is not kept.');
      default:
        throw RichMarkdownRefused('Unknown Markdown: ${node.textContent}');
    }
  }

  for (final node in nodes) {
    visit(node, const {});
  }
  return _normalDelta(runs);
}

const _formatOf = {'strong': 'bold', 'em': 'italic', 'del': 'strikethrough'};

String _shortened(String text) {
  final line = text.trim().split('\n').first;
  return line.length > 60 ? '${line.substring(0, 60)}…' : line;
}

/// A callout as Obsidian writes one: `> [!kind]` with a title after it,
/// folded with a `-`, its blocks quoted below. Our kinds alone.
class const _CalloutSyntax() extends md.AlertBlockSyntax {
  static const tag = 'halkyon-callout';

  static final _start = RegExp(
    r'^\s{0,3}>\s{0,3}\[!([a-zA-Z]+)\]([-+]?)(?:[ \t]+(.*?))?\s*$',
  );

  @override
  RegExp get pattern => _start;

  @override
  bool canParse(md.BlockParser parser) {
    final kind = _start.firstMatch(parser.current.content)?.group(1);
    return kind != null && calloutKinds.contains(kind.toLowerCase());
  }

  @override
  md.Node parse(md.BlockParser parser) {
    final start = _start.firstMatch(parser.current.content)!;
    parser.advance();
    final lines = parseChildLines(parser);
    final children = md.BlockParser(
      lines,
      parser.document,
    ).parseLines(parentSyntax: this);
    return md.Element(tag, children)
      ..attributes[calloutKindKey] = start.group(1)!.toLowerCase()
      ..attributes[calloutTitleKey] = start.group(3) ?? ''
      ..attributes[calloutFoldedKey] = '${start.group(2) == '-'}';
  }
}

/// `<u>`, `<sup>` or `<sub>` around text alone.
class _TextMarkSyntax(final String _tag) extends md.InlineSyntax {
  this : super('<$_tag>([^<]*)</$_tag>');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.text(_tag, match[1]!));
    return true;
  }
}

/// Any other HTML within a line, refused rather than kept as text.
class _HtmlSyntax() extends md.InlineSyntax {
  this : super('<(?![a-zA-Z][a-zA-Z0-9+.-]*:)(?![^>@]*@)/?[a-zA-Z][^>]*>');

  @override
  bool onMatch(md.InlineParser parser, Match match) =>
      throw RichMarkdownRefused('HTML is not kept: ${match[0]}');
}

/// Text above text: `{漢字|かんじ}`.
class _RubySyntax() extends md.InlineSyntax {
  this : super(r'\{([^{}|\n]+)\|([^{}|\n]+)\}');

  static const tag = 'halkyon-ruby';
  static const readingKey = 'reading';

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(
      md.Element.text(tag, match[1]!)..attributes[readingKey] = match[2]!,
    );
    return true;
  }
}

/// A formula within a line, between dollars that hold no space inside
/// them, the closing one before no digit: `$5 and $10` stays text.
class _InlineMathSyntax() extends md.InlineSyntax {
  this : super(r'\$(?!\s)([^$\n]+?)(?<!\s)\$(?!\d)', startCharacter: 0x24);

  static const tag = 'halkyon-math';

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.text(tag, match[1]!));
    return true;
  }
}

// ─── Comparing ──────────────────────────────────────────────────────────────

Map<String, Object?> _data(Map<String, Object?> block) =>
    switch (block['data']) {
      final Map<String, Object?> data => data,
      _ => const {},
    };

List<Map<String, Object?>> _children(Map<String, Object?> block) =>
    switch (block['children']) {
      final List<Object?> children => children.cast<Map<String, Object?>>(),
      _ => const [],
    };

/// [delta]'s runs, empty ones left out, formats that say nothing too, those
/// next to each other with the same formats as one.
List<Map<String, Object?>> _normalDelta(Object? delta) {
  final runs = <Map<String, Object?>>[];
  for (final operation in delta is List<Object?> ? delta : const <Object?>[]) {
    if (operation is! Map<String, Object?>) {
      throw const _Unwritable();
    }
    final insert = operation['insert'];
    if (insert is String && insert.isEmpty) {
      continue;
    }
    final attributes = {
      if (operation['attributes'] case final Map<String, Object?> attributes)
        for (final MapEntry(:key, :value) in attributes.entries)
          if (value != null && value != false) key: value,
    };
    final last = runs.lastOrNull;
    if (insert is String &&
        last != null &&
        last['insert'] is String &&
        _canonical(last['attributes'] ?? const {}) == _canonical(attributes)) {
      runs.last = {...last, 'insert': '${last['insert']}$insert'};
      continue;
    }
    runs.add({
      'insert': insert,
      if (attributes.isNotEmpty) 'attributes': attributes,
    });
  }
  return runs;
}

/// Whether [a] and [b] are the same block, as the editor shows them: what
/// the editor fills in itself (sizes of tables, an image centred, a list's
/// numbers counted on) aside.
bool _same(Map<String, Object?> a, Map<String, Object?> b) =>
    _canonical(_normalBlock(a)) == _canonical(_normalBlock(b));

const _tableSizes = {
  'colDefaultWidth',
  'rowDefaultHeight',
  'colMinimumWidth',
  'colsHeight',
};

Map<String, Object?> _normalBlock(Map<String, Object?> block) {
  final type = block['type'];
  final data = <String, Object?>{
    for (final MapEntry(:key, :value) in _data(block).entries)
      if (value != null &&
          !(key == 'delta' && value is List && value.isEmpty) &&
          !(type == 'table' && _tableSizes.contains(key)) &&
          !(type == 'table/cell' && (key == 'width' || key == 'height')) &&
          !(type == 'image' && key == 'align' && value == 'center') &&
          !(type == 'numbered_list' && key == 'number') &&
          !(type == calloutBlockType &&
              ((key == calloutFoldedKey && value == false) ||
                  (key == calloutTitleKey && value == ''))))
        key: key == 'delta' ? _normalDelta(value) : value,
  };
  final children = _children(block);
  return {
    'type': type,
    if (data.isNotEmpty) 'data': data,
    if (children.isNotEmpty) 'children': children.map(_normalBlock).toList(),
  };
}

/// [json] as text, its maps' keys in order and whole decimals as integers.
String _canonical(Object? json) => jsonEncode(_sorted(json));

Object? _sorted(Object? json) => switch (json) {
  final Map<String, Object?> map => {
    for (final key in map.keys.toList()..sort()) key: _sorted(map[key]),
  },
  final List<Object?> list => list.map(_sorted).toList(),
  final double number when number == number.roundToDouble() => number.toInt(),
  _ => json,
};
