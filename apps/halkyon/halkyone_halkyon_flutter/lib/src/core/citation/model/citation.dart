import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';

/// How sources are cited, as the device chose (decided 2026-10-07), with
/// the address of the style's own guide to it.
enum CitationStyle(final String guide) {
  /// APA, 7th edition: "Brown, P. C. (2014). *Title*. Publisher."
  apa('https://apastyle.apa.org/style-grammar-guidelines/references'),

  /// MLA, 9th edition: "Brown, Peter C. *Title*. Publisher, 2014."
  mla('https://style.mla.org/works-cited/'),

  /// Chicago, 18th edition, notes and bibliography: "Brown, Peter C.
  /// *Title*. Publisher, 2014."
  chicago('https://www.chicagomanualofstyle.org/tools_citationguide.html'),
}

/// A stretch of a citation, set in italics or not.
final class const CitationRun(
  /// The text.
  final String text, {

  /// Whether it is set in italics: a title, as the style asks.
  final bool italic = false,
}) with Equatable {
  @override
  List<Object?> get props => [text, italic];
}

/// [source] cited in [style]: its authors, year, title, what it is a part
/// of and its publisher, in the style's order and punctuation; nothing when
/// it has none of these. Its ISBN and link aren't part of it: they go on
/// lines of their own.
///
/// A work of its own has its title in italics. A part of something (an
/// article, a chapter, a page) has the whole's title in italics and its own
/// set apart: plain in APA, in quotation marks in MLA and Chicago.
///
/// What is missing is left out, but for a missing year, which APA and
/// Chicago write as "n.d.". Authors written as already cited (with `&` or
/// "et al.") stay as written.
List<CitationRun> formatCitation(Source source, CitationStyle style) {
  final citation = _Citation();
  final names = source.authors.trim();
  final authors = switch (style) {
    _ when names.isEmpty => '',
    _ when _asCited.hasMatch(names) => names,
    CitationStyle.apa => _apaAuthors(_names(names)),
    CitationStyle.mla => _mlaAuthors(_names(names)),
    CitationStyle.chicago => _chicagoAuthors(_names(names)),
  };
  final video = source.kind == SourceKind.video;
  // A video is cited as APA cites one, "[Video]" after its title, and as a
  // part of YouTube where nothing else is named.
  final title = switch (source.title.trim()) {
    final title when video && title.isNotEmpty && style == CitationStyle.apa =>
      '$title [Video]',
    final title => title,
  };
  final container = switch (source.container.trim()) {
    '' when video => 'YouTube',
    final container => container,
  };
  final publisher = source.publisher.trim();
  final isPart = container.isNotEmpty;
  final year = switch (source.year.trim()) {
    // An entry of names alone is still being written.
    ''
        when style != CitationStyle.mla &&
            (title.isNotEmpty ||
                container.isNotEmpty ||
                publisher.isNotEmpty) =>
      'n.d.',
    final year => year,
  };
  switch (style) {
    case CitationStyle.apa:
      // Without authors, the title takes their place.
      if (authors.isNotEmpty) {
        citation.part([CitationRun(authors)]);
      } else if (title.isNotEmpty) {
        citation.part([CitationRun(title, italic: !isPart)]);
      }
      if (year.isNotEmpty) {
        citation.part([CitationRun('($year)')]);
      }
      if (authors.isNotEmpty && title.isNotEmpty) {
        citation.part([CitationRun(title, italic: !isPart)]);
      }
      citation
        ..part([CitationRun(container, italic: true)])
        ..part([CitationRun(publisher)]);
    case CitationStyle.mla || CitationStyle.chicago:
      citation.part([CitationRun(authors)]);
      if (title.isNotEmpty) {
        if (isPart) {
          citation.quoted(title);
        } else {
          citation.part([CitationRun(title, italic: true)]);
        }
      }
      citation.part([
        CitationRun(container, italic: true),
        CitationRun(publisher),
        CitationRun(year),
      ]);
  }
  return citation.runs;
}

/// Authors written as already cited: a list joined by `&`, or cut short
/// with "et al.".
final _asCited = RegExp(r'&|\bet al\b', caseSensitive: false);

/// A citation as it is put together: parts separated by a space, each
/// closed with a period unless it ends with a mark of its own.
class _Citation() {
  final runs = <CitationRun>[];

  /// Adds the [pieces] that aren't empty as one part, separated by commas:
  /// "*Journal*, Press, 2020."
  void part(List<CitationRun> pieces) {
    final written = pieces.where((piece) => piece.text.isNotEmpty).toList();
    if (written.isEmpty) {
      return;
    }
    _separate();
    for (final (index, piece) in written.indexed) {
      if (index > 0) {
        _add(', ');
      }
      _add(piece.text, italic: piece.italic);
    }
    if (!_endsWithMark(runs.last.text)) {
      _add('.');
    }
  }

  /// Adds [text] in quotation marks, its period inside them.
  void quoted(String text) {
    _separate();
    _add('“$text${_endsWithMark(text) ? '' : '.'}”');
  }

  void _separate() {
    if (runs.isNotEmpty) {
      _add(' ');
    }
  }

  void _add(String text, {bool italic = false}) {
    if (runs.lastOrNull case final last? when last.italic == italic) {
      runs.last = CitationRun(last.text + text, italic: italic);
    } else {
      runs.add(CitationRun(text, italic: italic));
    }
  }
}

bool _endsWithMark(String text) =>
    text.endsWith('.') || text.endsWith('?') || text.endsWith('!');

/// A person's name, split as the styles need it.
typedef _Name = ({List<String> given, String family, String suffix});

/// The names in [authors]: one per line or separated by `;`, each in its
/// natural order ("Jonathan Gregory Pevsner") or inverted ("Pevsner,
/// Jonathan Gregory"). A single word is a name of its own, as an
/// organisation's.
List<_Name> _names(String authors) => [
  for (final name in authors.split(RegExp('[\n;]')))
    if (name.trim() case final name when name.isNotEmpty) _name(name),
];

_Name _name(String text) {
  final parts = text.split(',').map((part) => part.trim()).toList();
  if (parts.length > 1) {
    // "Martin Luther King, Jr." is in its natural order.
    if (parts.length == 2 && _isSuffix(parts[1])) {
      final name = _natural(_words(parts[0]));
      return (
        given: name.given,
        family: name.family,
        suffix: _suffix(parts[1]),
      );
    }
    return (
      given: _words(parts[1]),
      family: parts[0],
      suffix: parts.length > 2 ? _suffix(parts.sublist(2).join(', ')) : '',
    );
  }
  return _natural(_words(text));
}

_Name _natural(List<String> words) {
  if (words.length > 1 && _isSuffix(words.last)) {
    final name = _natural(words.sublist(0, words.length - 1));
    return (
      given: name.given,
      family: name.family,
      suffix: _suffix(words.last),
    );
  }
  if (words.length < 2) {
    return (given: const [], family: words.join(), suffix: '');
  }
  // "van", "de" and the like belong to the family name, but never the
  // first word: that one is given.
  var first = words.length - 1;
  while (first > 1 && _particles.contains(words[first - 1].toLowerCase())) {
    first--;
  }
  return (
    given: words.sublist(0, first),
    family: words.sublist(first).join(' '),
    suffix: '',
  );
}

List<String> _words(String text) =>
    text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();

bool _isSuffix(String word) => _suffixes.contains(word.toLowerCase());

/// [word] as a suffix is written: "Jr.", "Sr.", "III".
String _suffix(String word) => switch (word.toLowerCase()) {
  'jr' || 'jr.' => 'Jr.',
  'sr' || 'sr.' => 'Sr.',
  final other when _suffixes.contains(other) => other.toUpperCase(),
  _ => word,
};

const _suffixes = {'jr', 'jr.', 'sr', 'sr.', 'ii', 'iii', 'iv', 'v'};

const _particles = {
  'van',
  'von',
  'der',
  'den',
  'de',
  'del',
  'della',
  'di',
  'da',
  'das',
  'dos',
  'du',
  'la',
  'le',
  'lo',
  'ten',
  'ter',
  'op',
  'bin',
  'ibn',
  'al',
  'st',
  'st.',
};

/// "Family, Given Middle, Jr.", or the family name alone without a given
/// one.
String _inverted(_Name name, {String Function(String word)? given}) => [
  name.family,
  if (name.given.isNotEmpty) name.given.map(given ?? (word) => word).join(' '),
  if (name.suffix.isNotEmpty) name.suffix,
].join(', ');

/// "Given Middle Family Jr."
String _naturalOrder(_Name name) => [
  ...name.given,
  name.family,
  name.suffix,
].where((word) => word.isNotEmpty).join(' ');

/// A given name as APA's initial: "J.", "J.-P." for "Jean-Paul"; one
/// written with a period already stays.
String _initial(String word) => word.endsWith('.')
    ? word
    : word
          .split('-')
          .where((part) => part.isNotEmpty)
          .map(
            (part) => '${String.fromCharCode(part.runes.first).toUpperCase()}.',
          )
          .join('-');

/// APA lists up to 20 names, "&" before the last; from 21 on the first 19,
/// an ellipsis and the last.
String _apaAuthors(List<_Name> names) {
  final cited = [for (final name in names) _inverted(name, given: _initial)];
  return switch (cited) {
    [] => '',
    [final one] => one,
    _ when cited.length > 20 => '${cited.take(19).join(', ')}, … ${cited.last}',
    _ => '${cited.take(cited.length - 1).join(', ')}, & ${cited.last}',
  };
}

/// MLA inverts the first name only, joins two with "and", and cuts three or
/// more short with "et al.".
String _mlaAuthors(List<_Name> names) => switch (names) {
  [final one] => _inverted(one),
  [final first, final second] =>
    '${_inverted(first)}, and ${_naturalOrder(second)}',
  [final first, ...] => '${_inverted(first)}, et al.',
  [] => '',
};

/// Chicago inverts the first name only and lists up to six, "and" before
/// the last; from seven on the first three and "et al.".
String _chicagoAuthors(List<_Name> names) {
  if (names.isEmpty) {
    return '';
  }
  final cited = [
    _inverted(names.first),
    for (final name in names.skip(1)) _naturalOrder(name),
  ];
  return switch (cited) {
    [final one] => one,
    [final first, final second] => '$first, and $second',
    _ when cited.length > 6 => '${cited.take(3).join(', ')}, et al.',
    _ => '${cited.take(cited.length - 1).join(', ')}, and ${cited.last}',
  };
}
