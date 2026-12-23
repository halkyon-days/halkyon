/// [text] in lower case as frequency lists and people typing compare
/// words: `ß` as `ss` and a word-final `ς` as `σ`, as Unicode's case
/// folding does (Python's `str.casefold`, which wordfreq's lists are made
/// with).
String casefold(String text) =>
    text.toLowerCase().replaceAll('ß', 'ss').replaceAll('ς', 'σ');

/// [text] case-folded ([casefold]) and without its accents: what people
/// type without a keyboard for the language (`strasse` for `Straße`,
/// `spiti` for `σπίτι`, `cafe` for `café`). Letters of the Latin and Greek
/// alphabets only; others stay as they are.
String withoutAccents(String text) {
  final folded = casefold(text);
  final out = StringBuffer();
  for (final rune in folded.runes) {
    final char = String.fromCharCode(rune);
    out.write(_bare[char] ?? char);
  }
  return out.toString();
}

/// German's umlauts written out (`ae`, `oe`, `ue`), as typed on keyboards
/// without them; null for a word without one.
String? umlautsWrittenOut(String text) {
  final folded = casefold(text);
  if (!folded.contains(RegExp('[äöü]'))) {
    return null;
  }
  return folded
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue');
}

/// Each accented letter (lower case) and its bare one.
final _bare = {
  for (final (accented, bare) in const [
    ('àáâãäåāăą', 'a'),
    ('çćĉċč', 'c'),
    ('ďđ', 'd'),
    ('èéêëēĕėęě', 'e'),
    ('ĝğġģ', 'g'),
    ('ĥħ', 'h'),
    ('ìíîïĩīĭįı', 'i'),
    ('ĵ', 'j'),
    ('ķ', 'k'),
    ('ĺļľŀł', 'l'),
    ('ñńņňŉ', 'n'),
    ('òóôõöøōŏő', 'o'),
    ('ŕŗř', 'r'),
    ('śŝşšș', 's'),
    ('ţťŧț', 't'),
    ('ùúûüũūŭůűų', 'u'),
    ('ŵ', 'w'),
    ('ýÿŷ', 'y'),
    ('źżž', 'z'),
    ('άἀἁἄἅὰᾶ', 'α'),
    ('έἐἑἔἕὲ', 'ε'),
    ('ήἠἡἤἥὴῆ', 'η'),
    ('ίϊΐἰἱἴἵὶῖ', 'ι'),
    ('όὀὁὄὅὸ', 'ο'),
    ('ύϋΰὐὑὔὕὺῦ', 'υ'),
    ('ώὠὡὤὥὼῶ', 'ω'),
    ('ῥ', 'ρ'),
  ])
    for (final char in accented.split('')) char: bare,
};
