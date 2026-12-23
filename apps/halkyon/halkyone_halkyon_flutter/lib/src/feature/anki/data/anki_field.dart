import 'package:halkyone_content/rich_text.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parseFragment;

// Anki keeps a note's fields as HTML, with sounds as `[sound:name]` markers
// and cloze deletions as `{{c1::answer::hint}}`. Here a field becomes the
// editor's blocks: lines (`<br>`, `<div>`, `<p>`), lists, the formatting the
// editor has (bold, italic, underline, strikethrough, code), images and
// sounds. Other elements keep their text and lose their looks (a colour, a
// font); a ruby keeps its reading as furigana on its text. Nothing is
// fetched: an image from the web stays one, which the app doesn't show.

/// Which side of a cloze note a field is turned into.
enum ClozeSide() {
  /// Not a cloze note: deletions stay as written.
  none,

  /// The question: each deletion hidden, as `[…]` or `[hint]`.
  front,

  /// The answer: each deletion shown, in bold.
  back,
}

/// The media files [html] refers to, by their names in the package.
Set<String> ankiMediaNames(String html) => {
  for (final match in _sound.allMatches(html)) match[1]!.trim(),
  for (final image in parseFragment(html).querySelectorAll('img'))
    if (image.attributes['src'] case final source?
        when source.isNotEmpty && !_isWeb(source))
      source,
};

/// [fields], Anki fields one after another, as rich content: each field's
/// blocks in order. [assetOf] gives the asset row of a media file the fields
/// refer to; a file without one is left out.
RichContent ankiContent(
  Iterable<String> fields, {
  required String? Function(String name) assetOf,
  ClozeSide cloze = ClozeSide.none,
}) {
  final blocks = [
    for (final field in fields) ..._Field(assetOf, cloze).blocks(field),
  ];
  return blocks.isEmpty
      ? RichContent.empty()
      : RichContent({
          'document': {'type': 'page', 'children': blocks},
        });
}

final _sound = RegExp(r'\[sound:([^\]]+)\]');
final _deletion = RegExp(r'\{\{c\d+::(.*?)(?:::(.*?))?\}\}', dotAll: true);
final _whitespace = RegExp(r'\s+');
final _badPercent = RegExp('%(?![0-9A-Fa-f]{2})');

bool _isWeb(String source) => RegExp(
  '^(https?:)?//',
  caseSensitive: false,
).hasMatch(source);

/// The inline elements the editor has a format for.
const _formats = {
  'b': 'bold',
  'strong': 'bold',
  'i': 'italic',
  'em': 'italic',
  'u': 'underline',
  's': 'strikethrough',
  'strike': 'strikethrough',
  'del': 'strikethrough',
  'code': 'code',
};

/// Elements that start and end a line.
const _blockElements = {
  'div',
  'p',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'blockquote',
  'pre',
  'tr',
  'table',
  'section',
  'article',
  'header',
  'footer',
  'figure',
  'hr',
};

/// Elements whose content is no text.
const _skipped = {'script', 'style', 'head', 'title', 'template'};

/// One field turned into blocks.
class _Field(
  final String? Function(String name) _assetOf,
  final ClozeSide _cloze,
) {
  /// Where blocks go now: the top level, or a list item's children.
  late List<Map<String, Object?>> _target = _blocks;
  final _blocks = <Map<String, Object?>>[];
  var _line = <Map<String, Object?>>[];
  var _attributes = <String, Object?>{};

  /// The block type the current line becomes.
  var _type = 'paragraph';

  List<Map<String, Object?>> blocks(String html) {
    final marked = switch (_cloze) {
      ClozeSide.none => html,
      // Before parsing: a deletion may span formatting.
      ClozeSide.front => html.replaceAllMapped(
        _deletion,
        (match) => '[${match[2] ?? '…'}]',
      ),
      ClozeSide.back => html.replaceAllMapped(
        _deletion,
        (match) => '<b>${match[1]}</b>',
      ),
    };
    _visit(parseFragment(marked).nodes);
    _endLine();
    return _blocks;
  }

  void _visit(Iterable<dom.Node> nodes) {
    for (final node in nodes) {
      switch (node) {
        case dom.Text():
          _text(node.text);
        case dom.Element():
          _element(node);
      }
    }
  }

  void _element(dom.Element element) {
    final name = element.localName ?? '';
    if (_skipped.contains(name)) {
      return;
    }
    if (name == 'br') {
      _endLine(keepEmpty: true);
    } else if (name == 'img') {
      _image(element.attributes['src'] ?? '');
    } else if (name == 'ul' || name == 'ol') {
      _list(element, name == 'ol' ? 'numbered_list' : 'bulleted_list');
    } else if (name == 'ruby') {
      _ruby(element);
    } else if (name == 'rt') {
      // A reading without its ruby, in parentheses after what it reads.
      _text('(${element.text})');
    } else if (name == 'rp') {
      // The parentheses a ruby shows where rubies aren't; ours are above.
    } else if (_formats[name] case final format?) {
      final outer = _attributes;
      _attributes = {..._attributes, format: true};
      _visit(element.nodes);
      _attributes = outer;
    } else if (name == 'pre' && _isCode(element)) {
      _endLine();
      _code(element);
    } else if (_blockElements.contains(name)) {
      _endLine();
      _visit(element.nodes);
      _endLine();
    } else {
      _visit(element.nodes);
    }
  }

  /// Whether [pre] is code of its own: text alone, on lines of its own. One
  /// holding files or furigana, or in a list, stays lines of text.
  bool _isCode(dom.Element pre) =>
      _type == 'paragraph' &&
      pre.text.trim().isNotEmpty &&
      pre.querySelector('img, ruby, ul, ol, table') == null &&
      !_sound.hasMatch(pre.text);

  /// Preformatted text as a block of code (ADR 0062, D7), its lines as
  /// written, in the language its class names (`language-python`).
  void _code(dom.Element pre) {
    final classes = [
      pre,
      ...pre.querySelectorAll('code'),
    ].expand((element) => element.classes);
    final language = classes
        .where((name) => name.startsWith('language-'))
        .firstOrNull
        ?.substring('language-'.length);
    for (final br in pre.querySelectorAll('br')) {
      br.replaceWith(dom.Text('\n'));
    }
    _target.add({
      'type': codeBlockType,
      'data': {
        codeLanguageKey: ?codeLanguageOf(language),
        'delta': [
          {
            'insert': pre.text
                .replaceFirst(RegExp(r'^\n'), '')
                .replaceFirst(RegExp(r'\s+$'), ''),
          },
        ],
      },
    });
  }

  /// A ruby: each base text with its reading (`<rt>`) as furigana on it,
  /// keeping what it is marked with inside (`<b>` on a cloze's answer); the
  /// parentheses for where rubies aren't shown (`<rp>`) left out.
  void _ruby(dom.Element ruby) {
    final base = <dom.Node>[];
    for (final node in ruby.nodes) {
      if (node is dom.Element && node.localName == 'rt') {
        final reading = node.text.trim();
        final outer = _attributes;
        if (reading.isNotEmpty) {
          _attributes = {..._attributes, rubyKey: reading};
        }
        _visit(base);
        _attributes = outer;
        base.clear();
      } else if (node is! dom.Element || node.localName != 'rp') {
        base.add(node);
      }
    }
    _visit(base);
  }

  void _list(dom.Element list, String type) {
    _endLine();
    for (final item in list.children) {
      if (item.localName != 'li') {
        _visit([item]);
        continue;
      }
      _type = type;
      final block = <String, Object?>{'type': type};
      final outer = _target;
      // The item's own text, then what is nested in it as its children.
      final nested = item.children.where(
        (child) => child.localName == 'ul' || child.localName == 'ol',
      );
      _visit(item.nodes.where((node) => !nested.contains(node)));
      block['data'] = {'delta': _line};
      _line = [];
      _type = 'paragraph';
      _target.add(block);
      if (nested.isNotEmpty) {
        final children = <Map<String, Object?>>[];
        _target = children;
        for (final sublist in nested) {
          _list(sublist, sublist.localName == 'ol' ? 'numbered_list' : type);
        }
        _target = outer;
        if (children.isNotEmpty) {
          block['children'] = children;
        }
      }
    }
    _type = 'paragraph';
  }

  void _text(String text) {
    var at = 0;
    for (final match in _sound.allMatches(text)) {
      _insert(text.substring(at, match.start));
      _file('audio', match[1]!.trim());
      at = match.end;
    }
    _insert(text.substring(at));
  }

  /// Adds [text] to the line, its whitespace collapsed as HTML shows it.
  void _insert(String text) {
    var collapsed = text.replaceAll(_whitespace, ' ');
    if (_line.isEmpty) {
      collapsed = collapsed.trimLeft();
    } else if (collapsed.startsWith(' ') &&
        (_line.last['insert']! as String).endsWith(' ')) {
      collapsed = collapsed.substring(1);
    }
    if (collapsed.isEmpty) {
      return;
    }
    if (_line.isNotEmpty && _sameAttributes(_line.last, _attributes)) {
      _line.last = {
        ..._line.last,
        'insert': '${_line.last['insert']}$collapsed',
      };
    } else {
      _line.add({
        'insert': collapsed,
        if (_attributes.isNotEmpty) 'attributes': {..._attributes},
      });
    }
  }

  bool _sameAttributes(
    Map<String, Object?> op,
    Map<String, Object?> attributes,
  ) {
    final theirs = op['attributes'] as Map<String, Object?>? ?? const {};
    return theirs.length == attributes.length &&
        theirs.keys.every((key) => attributes[key] == theirs[key]);
  }

  void _image(String source) {
    if (source.isEmpty) {
      return;
    }
    if (_isWeb(source)) {
      _endLine();
      _target.add({
        'type': 'image',
        'data': {'url': source, 'align': 'center'},
      });
    } else {
      _file('image', source);
    }
  }

  /// A block of the person's file named [name] in the package; left out when
  /// the file isn't among theirs.
  void _file(String type, String name) {
    final assetId = _assetOf(name) ?? _assetOf(_decoded(name));
    if (assetId == null) {
      return;
    }
    _endLine();
    _target.add({
      'type': type,
      'data': {
        'url': assetUrl(assetId),
        if (type == 'image') 'align': 'center',
      },
    });
  }

  /// [name] percent-decoded, as older Anki versions wrote some file names.
  String _decoded(String name) {
    if (!name.contains('%') || _badPercent.hasMatch(name)) {
      return name;
    }
    try {
      return Uri.decodeComponent(name);
    } on FormatException {
      return name;
    }
  }

  /// Ends the line as a block of its own; an empty one only for a line
  /// break that asks for it, and never at the start.
  void _endLine({bool keepEmpty = false}) {
    if (_line.isNotEmpty) {
      final last = _line.last;
      final text = (last['insert']! as String).trimRight();
      if (text.isEmpty) {
        _line.removeLast();
      } else {
        _line.last = {...last, 'insert': text};
      }
    }
    if (_line.isEmpty && !(keepEmpty && _target.isNotEmpty)) {
      return;
    }
    _target.add({
      'type': _type,
      'data': {'delta': _line},
    });
    _line = [];
  }
}

/// Anki's furigana in [html] (`日本語[にほんご]を 勉強[べんきょう]`) as HTML
/// ruby, which [ankiContent] reads as readings: the text before the
/// brackets back to a space or a tag, as Anki's own filters take it, the
/// space before it dropped. A sound (`[sound:…]`) stays as it is.
String ankiBracketsToRuby(String html) => html.replaceAllMapped(
  RegExp(r' ?([^ >]+?)\[(.+?)\]'),
  (match) => match[2]!.startsWith('sound:')
      ? match[0]!
      : '<ruby>${match[1]}<rt>${match[2]}</rt></ruby>',
);

/// The names of the fields [templates] (a note type's question and answer
/// formats) show through Anki's furigana filters: `furigana`, `kanji` or
/// `kana` among the filters before a field's name (`{{furigana:Reading}}`,
/// `{{text:kana:Reading}}`).
Set<String> ankiFuriganaFieldNames(Iterable<String> templates) => {
  for (final template in templates)
    for (final match in RegExp(r'\{\{([^{}]+)\}\}').allMatches(template))
      if (match[1]!.split(':') case [...final filters, final name]
          when filters.any(const {'furigana', 'kanji', 'kana'}.contains))
        name.trim(),
};
