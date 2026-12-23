import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:re_highlight/languages/bash.dart';
import 'package:re_highlight/languages/c.dart';
import 'package:re_highlight/languages/cpp.dart';
import 'package:re_highlight/languages/csharp.dart';
import 'package:re_highlight/languages/css.dart';
import 'package:re_highlight/languages/dart.dart';
import 'package:re_highlight/languages/dockerfile.dart';
import 'package:re_highlight/languages/elixir.dart';
import 'package:re_highlight/languages/go.dart';
import 'package:re_highlight/languages/haskell.dart';
import 'package:re_highlight/languages/java.dart';
import 'package:re_highlight/languages/javascript.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/languages/julia.dart';
import 'package:re_highlight/languages/kotlin.dart';
import 'package:re_highlight/languages/latex.dart';
import 'package:re_highlight/languages/lua.dart';
import 'package:re_highlight/languages/markdown.dart';
import 'package:re_highlight/languages/matlab.dart';
import 'package:re_highlight/languages/perl.dart';
import 'package:re_highlight/languages/php.dart';
import 'package:re_highlight/languages/powershell.dart';
import 'package:re_highlight/languages/python.dart';
import 'package:re_highlight/languages/r.dart';
import 'package:re_highlight/languages/ruby.dart';
import 'package:re_highlight/languages/rust.dart';
import 'package:re_highlight/languages/scala.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/languages/swift.dart';
import 'package:re_highlight/languages/typescript.dart';
import 'package:re_highlight/languages/xml.dart';
import 'package:re_highlight/languages/yaml.dart';
import 'package:re_highlight/re_highlight.dart';

/// What a piece of code is, which gives it its colour.
enum CodeToken() {
  /// What is said to who reads the code.
  comment,

  /// A word of the language's own.
  keyword,

  /// Text, and what is written like it.
  string,

  /// A number.
  number,

  /// A type, or a class.
  type,

  /// A function's name where it is made, or a heading.
  function,

  /// What speaks about the code: an annotation, a directive.
  meta,

  /// A name that isn't a function's: an attribute, a property.
  name,
}

/// A piece of code and what it is.
typedef CodePiece = ({int start, int end, CodeToken token});

/// The pieces of [text] that have a colour, as it is written in [language],
/// in their order and apart (Halkyon's ADR 0062, D8): none for a language
/// unknown here, or for code longer than a block is written.
List<CodePiece> codeTokens(String text, String? language) {
  // HTML is read by the grammar of XML, which knows both.
  final grammar = language == 'html' ? 'xml' : language;
  if (!_grammars.containsKey(grammar) || text.length > TextLimits.code) {
    return const [];
  }
  final pieces = _Pieces();
  try {
    _highlight.highlight(code: text, language: grammar!).render(pieces);
  } on Object {
    // The grammars are regular expressions written for JavaScript: code one
    // of them stumbles over is shown plain.
    return const [];
  }
  return pieces.at == text.length ? pieces.found : const [];
}

/// [pieces] of [before] where they are in [after], until it is read anew:
/// those before and behind what changed stay with their text, one changed
/// within grows or shrinks.
List<CodePiece> movedTokens(
  List<CodePiece> pieces,
  String before,
  String after,
) {
  final shorter = before.length < after.length ? before.length : after.length;
  var from = 0;
  while (from < shorter && before.codeUnitAt(from) == after.codeUnitAt(from)) {
    from++;
  }
  var same = 0;
  while (same < shorter - from &&
      before.codeUnitAt(before.length - 1 - same) ==
          after.codeUnitAt(after.length - 1 - same)) {
    same++;
  }
  final to = before.length - same;
  final by = after.length - before.length;
  return [
    for (final piece in pieces)
      if (piece.end <= from)
        piece
      else if (piece.start >= to)
        (start: piece.start + by, end: piece.end + by, token: piece.token)
      else if (piece.start < from && piece.end > to)
        (start: piece.start, end: piece.end + by, token: piece.token)
      else if (piece.start < from)
        (start: piece.start, end: from, token: piece.token)
      else if (piece.end > to)
        (start: to + by, end: piece.end + by, token: piece.token),
  ];
}

/// Gathers the pieces a grammar found.
class _Pieces() implements HighlightRenderer {
  final found = <CodePiece>[];

  /// How much of the text has come.
  int at = 0;

  /// What the scopes open now are, each with what it is within.
  final _open = <CodeToken?>[];

  @override
  void openNode(DataNode node) {
    final within = _open.lastOrNull;
    final scope = node.scope;
    _open.add(
      within == CodeToken.comment || scope == null
          ? within
          : _tokenOf(scope, within),
    );
  }

  @override
  void closeNode(DataNode node) => _open.removeLast();

  @override
  void addText(String text) {
    final start = at;
    at += text.length;
    if (_open.lastOrNull case final token? when text.isNotEmpty) {
      if (found.lastOrNull
          case (
            start: final first,
            :final end,
            token: final last,
          )
          when end == start && last == token) {
        found.last = (start: first, end: at, token: token);
      } else {
        found.add((start: start, end: at, token: token));
      }
    }
  }

  static CodeToken? _tokenOf(String scope, CodeToken? within) {
    for (final name in [scope, scope.split('.').first]) {
      if (_tokens.containsKey(name)) {
        return _tokens[name];
      }
    }
    return within;
  }
}

/// What highlight.js's scopes are; those not here are what they are within,
/// and null stands for plain text.
const _tokens = <String, CodeToken?>{
  'comment': CodeToken.comment,
  'quote': CodeToken.comment,
  'deletion': CodeToken.comment,
  'keyword': CodeToken.keyword,
  'literal': CodeToken.keyword,
  'variable.language': CodeToken.keyword,
  'selector-tag': CodeToken.keyword,
  'name': CodeToken.keyword,
  'string': CodeToken.string,
  'regexp': CodeToken.string,
  'char': CodeToken.string,
  'addition': CodeToken.string,
  'link': CodeToken.string,
  'code': CodeToken.string,
  'formula': CodeToken.string,
  'number': CodeToken.number,
  'symbol': CodeToken.number,
  'bullet': CodeToken.number,
  'type': CodeToken.type,
  'built_in': CodeToken.type,
  'title.class': CodeToken.type,
  'title.class.inherited': CodeToken.type,
  'title': CodeToken.function,
  'section': CodeToken.function,
  'meta': CodeToken.meta,
  'template-tag': CodeToken.meta,
  'attr': CodeToken.name,
  'attribute': CodeToken.name,
  'property': CodeToken.name,
  'variable': CodeToken.name,
  'template-variable': CodeToken.name,
  'selector-id': CodeToken.name,
  'selector-class': CodeToken.name,
  'selector-attr': CodeToken.name,
  'selector-pseudo': CodeToken.name,
  'subst': null,
  'operator': null,
  'punctuation': null,
};

final Highlight _highlight = () {
  final highlight = Highlight();
  _grammars.forEach(highlight.registerLanguage);
  return highlight;
}();

/// The grammars code is read by, highlight.js's: of every language offered.
final Map<String, Mode> _grammars = {
  'bash': langBash,
  'c': langC,
  'cpp': langCpp,
  'csharp': langCsharp,
  'css': langCss,
  'dart': langDart,
  'dockerfile': langDockerfile,
  'elixir': langElixir,
  'go': langGo,
  'haskell': langHaskell,
  'java': langJava,
  'javascript': langJavascript,
  'json': langJson,
  'julia': langJulia,
  'kotlin': langKotlin,
  'latex': langLatex,
  'lua': langLua,
  'markdown': langMarkdown,
  'matlab': langMatlab,
  'perl': langPerl,
  'php': langPhp,
  'powershell': langPowershell,
  'python': langPython,
  'r': langR,
  'ruby': langRuby,
  'rust': langRust,
  'scala': langScala,
  'sql': langSql,
  'swift': langSwift,
  'typescript': langTypescript,
  'xml': langXml,
  'yaml': langYaml,
};
