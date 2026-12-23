/// A passage of a web source that content is tied to: a card or a note made
/// beside a page in the reading companion (Halkyon's ADR 0047, D3). The web
/// source is named by its `pdf_source` row's id, the page by its address,
/// and the passage by what was selected, up to [maxQuoteLength] characters.
typedef WebPassageRef = ({String webId, String address, String quote});

/// How many characters (Unicode code points) of a passage are kept.
const maxQuoteLength = 1000;

/// The passage [quote] of the page at [address] in web source [webId], its
/// whitespace folded and cut at [maxQuoteLength] characters.
WebPassageRef webPassage({
  required String webId,
  required String address,
  required String quote,
}) {
  final folded = quote.replaceAll(RegExp(r'\s+'), ' ').trim();
  final runes = folded.runes;
  return (
    webId: webId,
    address: address,
    quote: runes.length <= maxQuoteLength
        ? folded
        : String.fromCharCodes(runes.take(maxQuoteLength)),
  );
}

/// [ref] as content payloads store it: `{"source", "address", "quote"}`.
Map<String, Object?> webPassageRefToJson(WebPassageRef ref) => {
  'source': ref.webId,
  'address': ref.address,
  'quote': ref.quote,
};

/// The passage [json] names, as [webPassageRefToJson] wrote it; null for
/// null. Throws a [FormatException] for anything else, an address that
/// isn't on the web among it: the link back opens it.
WebPassageRef? webPassageRefFromJson(Object? json) => switch (json) {
  null => null,
  {
    'source': final String webId,
    'address': final String address,
    'quote': final String quote,
  }
      when isWebAddress(address) =>
    (webId: webId, address: address, quote: quote),
  _ => throw const FormatException('A malformed passage of a web source.'),
};

/// Whether [address] is a page on the web: http or https, with a host.
bool isWebAddress(String address) {
  final uri = Uri.tryParse(address);
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty;
}

/// The link back to [ref]'s passage: its address with a text fragment
/// (`#:~:text=…`), which scrolls to the passage and marks it, in Chromium
/// and in Firefox from 131 on; the address alone without a passage. A long
/// passage is marked from its first words to its last, text without spaces
/// (Japanese, Chinese) from its first characters to its last.
///
/// A string, not a [Uri]: parsing would unescape the dash, which a text
/// fragment reads as context.
String passageLink(WebPassageRef ref) {
  final page = Uri.parse(ref.address).removeFragment();
  final quote = ref.quote.trim();
  if (quote.isEmpty) {
    return '$page';
  }
  final String directive;
  final words = quote.split(' ');
  if (words.length > 1) {
    directive = words.length <= _wordsWhole
        ? _escaped(quote)
        : '${_escaped(words.take(_wordsEachEnd).join(' '))},'
              '${_escaped(words.skip(words.length - _wordsEachEnd).join(' '))}';
  } else {
    final runes = quote.runes.toList();
    directive = runes.length <= _charactersWhole
        ? _escaped(quote)
        : '${_escaped(String.fromCharCodes(runes.take(_charactersEachEnd)))},'
              '${_escaped(String.fromCharCodes(runes.skip(runes.length - _charactersEachEnd)))}';
  }
  return '$page#:~:text=$directive';
}

/// A passage of up to this many words is marked whole.
const _wordsWhole = 8;

/// A longer one by this many words at either end.
const _wordsEachEnd = 4;

/// Text without spaces of up to this many characters is marked whole.
const _charactersWhole = 24;

/// Longer, by this many characters at either end.
const _charactersEachEnd = 10;

/// [text] escaped for a text fragment: percent-encoded, with the dash, which
/// the syntax uses for context, escaped too.
String _escaped(String text) =>
    Uri.encodeComponent(text).replaceAll('-', '%2D');
