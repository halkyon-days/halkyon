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

/// A stretch of a citation, set in italics or not, or a link.
final class const CitationRun(
  /// The text.
  final String text, {

  /// Whether it is set in italics: a title, as the style asks.
  final bool italic = false,

  /// The web address it opens, whole however [text] shows it; null for
  /// text.
  final String? link,
}) with Equatable {
  @override
  List<Object?> get props => [text, italic, link];
}

/// [source] cited in [style]: its authors, date, title, what it is a part
/// of, its publisher and its link, in the style's order and punctuation;
/// nothing when it has none of these. Its ISBN isn't part of it, as no style
/// cites one: it goes on a line of its own.
///
/// A work of its own has its title in italics. A part of something (an
/// article, a chapter, a page) has the whole's title in italics and its own
/// set apart: plain in APA, in quotation marks in MLA and Chicago. The link
/// ends it, as each style puts one: APA's with no period after it, MLA's
/// without `https://`.
///
/// What is missing is left out, but for a missing year, which APA and
/// Chicago write as "n.d.". A date with its month is put in the style's
/// order ("2023, June 21", "21 June 2023", "June 21, 2023"), however it was
/// written. Authors written as already cited (with `&` or "et al.") stay as
/// written.
///
/// A source with none of these parts but the citation a file brought
/// ([Source.raw]) is cited from the parts read from it ([_readRaw]), or
/// shown as written where they can't be, its link after it.
List<CitationRun> formatCitation(Source source, CitationStyle style) {
  final cited =
      source.authors.trim().isNotEmpty ||
      source.year.trim().isNotEmpty ||
      source.title.trim().isNotEmpty ||
      source.container.trim().isNotEmpty ||
      source.publisher.trim().isNotEmpty;
  final raw = source.raw.trim();
  if (cited || raw.isEmpty) {
    return _format(source, style);
  }
  if (_readRaw(raw) case (:final parts, :final url)) {
    return _format(
      Source(
        kind: source.kind,
        authors: parts.authors,
        year: parts.year,
        title: parts.title,
        container: parts.container,
        publisher: parts.publisher,
        url: source.url.trim().isNotEmpty ? source.url : url,
      ),
      style,
      authorsAsWritten: parts.authorsAsWritten,
    );
  }
  final citation = _Citation().._add(raw);
  final url = source.url.trim();
  if (url.isNotEmpty && !raw.contains(url)) {
    citation.link(url);
  }
  return citation.runs;
}

List<CitationRun> _format(
  Source source,
  CitationStyle style, {
  bool authorsAsWritten = false,
}) {
  final citation = _Citation();
  final names = source.authors.trim();
  final authors = switch (style) {
    _ when names.isEmpty => '',
    _ when authorsAsWritten || _asCited.hasMatch(names) => names,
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
    final year => _date(year, style),
  };
  final url = source.url.trim();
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
      if (url.isNotEmpty) {
        citation.link(url);
      }
    case CitationStyle.mla || CitationStyle.chicago:
      citation.part([CitationRun(authors)]);
      if (title.isNotEmpty) {
        if (isPart) {
          citation.quoted(title);
        } else {
          citation.part([CitationRun(title, italic: true)]);
        }
      }
      final mla = style == CitationStyle.mla;
      citation.part([
        CitationRun(container, italic: true),
        CitationRun(publisher),
        CitationRun(year),
        // MLA's link is the last thing its last part names.
        if (mla && url.isNotEmpty) _linkRun(url, withoutScheme: true),
      ]);
      if (!mla && url.isNotEmpty) {
        citation.part([_linkRun(url)]);
      }
  }
  return citation.runs;
}

/// [url] as a citation shows it, opening it where it is a web address;
/// [withoutScheme] leaves out its `https://`, as MLA does.
CitationRun _linkRun(String url, {bool withoutScheme = false}) {
  final uri = Uri.tryParse(url);
  final web = uri != null && (uri.isScheme('https') || uri.isScheme('http'));
  if (!web) {
    return CitationRun(url);
  }
  return CitationRun(
    withoutScheme ? url.replaceFirst(RegExp('^https?://'), '') : url,
    link: url,
  );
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
      _add(piece.text, italic: piece.italic, link: piece.link);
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

  /// Adds [url] as APA ends a citation with it: with no period after it.
  void link(String url) {
    _separate();
    final run = _linkRun(url);
    _add(run.text, link: run.link);
  }

  void _separate() {
    if (runs.isNotEmpty) {
      _add(' ');
    }
  }

  void _add(String text, {bool italic = false, String? link}) {
    // A link is a run of its own, and nothing joins it.
    if (runs.lastOrNull case final last?
        when last.italic == italic && last.link == null && link == null) {
      runs.last = CitationRun(last.text + text, italic: italic);
    } else {
      runs.add(CitationRun(text, italic: italic, link: link));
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

/// [written], a date with its month, in [style]'s order: APA's "2023, June
/// 21", MLA's "21 June 2023" (its months shortened as it shortens them),
/// Chicago's "June 21, 2023", without the day where it has none. Read in
/// English or German, as "June 21, 2023", "21 June 2023", "21. Juni 2023",
/// "June, 2023", "Jun. 2023", "2023, June 21" or ISO 8601's "2023-06-21";
/// anything else, a year alone too, stays as written.
String _date(String written, CitationStyle style) {
  final date = _readDate(written);
  if (date == null) {
    return written;
  }
  final (:year, :month, :day) = date;
  final name = _monthNames[month - 1];
  return switch (style) {
    CitationStyle.apa => day == null ? '$year, $name' : '$year, $name $day',
    CitationStyle.mla =>
      day == null
          ? '${_mlaMonths[month - 1]} $year'
          : '$day ${_mlaMonths[month - 1]} $year',
    CitationStyle.chicago => day == null ? '$name $year' : '$name $day, $year',
  };
}

typedef _Date = ({int year, int month, int? day});

_Date? _readDate(String written) {
  final text = written.trim();
  _Date? date(String year, String? month, String? day) {
    final monthNumber = month == null ? null : _monthOf(month);
    final dayNumber = day == null ? null : int.parse(day);
    if (monthNumber == null ||
        (dayNumber != null && (dayNumber < 1 || dayNumber > 31))) {
      return null;
    }
    return (year: int.parse(year), month: monthNumber, day: dayNumber);
  }

  const word = r'(\p{L}+\.?)';
  if (RegExp(r'^(\d{4})-(\d{2})(?:-(\d{2}))?$').firstMatch(text)
      case final iso?) {
    final month = int.parse(iso[2]!);
    if (month < 1 || month > 12) {
      return null;
    }
    return date(iso[1]!, _monthNames[month - 1], iso[3]);
  }
  for (final (pattern, year, month, day) in [
    // 21 June 2023, 21. Juni 2023
    (r'^(\d{1,2})\.?\s+' + word + r',?\s+(\d{4})$', 3, 2, 1),
    // June 21, 2023
    (
      '^$word'
          r'\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})$',
      3,
      1,
      2,
    ),
    // June, 2023
    (
      '^$word'
          r'\s*,?\s+(\d{4})$',
      2,
      1,
      null,
    ),
    // 2023, June 21
    (r'^(\d{4}),?\s+' + word + r'(?:\s+(\d{1,2}))?$', 1, 2, 3),
  ]) {
    if (RegExp(pattern, unicode: true).firstMatch(text) case final match?) {
      return date(match[year]!, match[month], day == null ? null : match[day]);
    }
  }
  return null;
}

/// The month [word] names, 1 for January, in English or German, written out
/// or shortened; null for any other word.
int? _monthOf(String word) {
  final name = word.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
  for (final (index, names) in _monthWords.indexed) {
    if (names.contains(name)) {
      return index + 1;
    }
  }
  return null;
}

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// The months as MLA's works cited shorten them.
const _mlaMonths = [
  'Jan.',
  'Feb.',
  'Mar.',
  'Apr.',
  'May',
  'June',
  'July',
  'Aug.',
  'Sept.',
  'Oct.',
  'Nov.',
  'Dec.',
];

const _monthWords = [
  {'january', 'jan', 'januar', 'jänner'},
  {'february', 'feb', 'februar'},
  {'march', 'mar', 'märz', 'maerz', 'mär', 'mrz'},
  {'april', 'apr'},
  {'may', 'mai'},
  {'june', 'jun', 'juni'},
  {'july', 'jul', 'juli'},
  {'august', 'aug'},
  {'september', 'sep', 'sept'},
  {'october', 'oct', 'oktober', 'okt'},
  {'november', 'nov'},
  {'december', 'dec', 'dezember', 'dez'},
];

/// The parts read from a citation a file brought.
typedef _RawParts = ({
  String authors,
  String year,
  String title,
  String container,
  String publisher,

  /// Whether the authors are cited as written: where they may be more than
  /// one name, or an organisation's, which splitting would garble.
  bool authorsAsWritten,
});

/// The parts of [raw], a citation as APA and Harvard write one: "Barr, A.
/// (June, 2023). Title. What it is in, or its publisher.", the period after
/// the date or not, its link (with "Available at:", "Retrieved from" and an
/// access date around it) taken out as `url`. What follows the title is what
/// it is a part of where it holds a number (a journal's volume and pages),
/// else its publisher. Null where it isn't written so.
({_RawParts parts, String url})? _readRaw(String raw) {
  var text = raw.trim();
  var url = '';
  final links = RegExp(r'https?://[^\s<>]+').allMatches(text).toList();
  if (links.isNotEmpty) {
    final last = links.last;
    final link = last[0]!.replaceFirst(RegExp(r'[.,;]+$'), '');
    final after = text
        .substring(last.start + link.length)
        .replaceAll(_accessed, '')
        .trim();
    // Anything but an access date after the link isn't read.
    if (after.replaceAll(RegExp(r'[.\s]'), '').isNotEmpty) {
      return null;
    }
    url = link;
    text = text.substring(0, last.start).replaceFirst(_beforeLink, '').trim();
  }
  text = text.replaceAll(_accessed, '').trim();
  final match = RegExp(
    r'^(.+?)\s*\(([^()]*\d{4}[^()]*|n\.\s?d\.?)\)\.?\s+(.+)$',
  ).firstMatch(text);
  if (match == null) {
    return null;
  }
  final authors = match[1]!.trim().replaceFirst(RegExp(r'[,;]$'), '');
  final year = match[2]!.trim();
  final rest = match[3]!.trim();
  final titled = RegExp(r'^(.+?[.?!])(?:\s+(.*))?$').firstMatch(rest);
  final title = (titled?[1] ?? rest).replaceFirst(RegExp(r'\.$'), '').trim();
  final after = (titled?[2] ?? '').trim().replaceFirst(RegExp(r'\.$'), '');
  final isPart = after.contains(RegExp(r'\d'));
  final commas = ','.allMatches(authors).length;
  return (
    parts: (
      authors: authors,
      year: RegExp(r'^n\.\s?d\.?$').hasMatch(year) ? '' : year,
      title: title,
      container: isPart ? after : '',
      publisher: isPart ? '' : after,
      // "Barr, A." is one name, inverted; "World Health Organization" or
      // "Smith, J. and Jones, K." may not be.
      authorsAsWritten:
          commas != 1 ||
          RegExp(r'\b(?:and|und)\b', caseSensitive: false).hasMatch(authors),
    ),
    url: url,
  );
}

/// An access date in brackets: "(Accessed: 3 May 2024)", "[abgerufen am
/// 3. Mai 2024]".
final _accessed = RegExp(
  r'\s*[(\[]\s*(?:accessed|abgerufen|zugegriffen)[^)\]]*[)\]]\.?',
  caseSensitive: false,
);

/// The words that lead up to a link at a citation's end.
final _beforeLink = RegExp(
  r'(?:available\s+(?:at|from)|verfügbar\s+unter|abgerufen\s+(?:von|unter)|'
  r'retrieved(?:\s+[^,]*,)?\s+from|url)\s*:?\s*$',
  caseSensitive: false,
);
