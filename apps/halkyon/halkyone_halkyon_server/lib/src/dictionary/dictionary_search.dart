/// What a search for [query] in a dictionary of [language] looks for: the
/// query as typed, in lower case, trimmed, with full-width letters
/// (`Ｔシャツ`) as people type them. In Japanese also with katakana as
/// hiragana; long vowels with macrons written out the ways the keys hold
/// them (`tōkyō` as `toukyou`, `ōkii` as `ookii`) and once (`tokyo`, a
/// loose key); ん typed as `n'` or `nn` (`kin'en`, `honnya`) as the keys'
/// `n`. Empty for nothing to look for.
///
/// Everything else specific to a language is in the keys, which the curator
/// made. Romaji in the Kunrei style (`si`, `tu`) isn't turned into Hepburn:
/// meanings would turn with it (`time` into `chime`).
List<String> queryVariants(String language, String query) {
  final typed = _halfWidth(
    query,
  ).trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  if (typed.isEmpty) {
    return const [];
  }
  return {
    typed,
    if (language == 'ja') ...[
      _toHiragana(typed),
      for (final long in _longVowels) _withoutMacrons(typed, long),
      typed
          .replaceAll(RegExp("['’]"), '')
          .replaceAllMapped(RegExp('nn(?=[aiueoy])'), (_) => 'n'),
    ],
  }.toList();
}

/// [text] for a LIKE pattern: its wildcards and the escape character
/// itself escaped, and the bars between keys taken out.
String likeEscaped(String text) => text
    .replaceAll(r'\', r'\\')
    .replaceAll('%', r'\%')
    .replaceAll('_', r'\_')
    .replaceAll('|', ' ');

/// The first [length] characters of [key], as Unicode counts them (a
/// character beyond 16 bits, 𠮟, is one); all of it when shorter. A search
/// key's `start1` to `start3`, and what a query looks them up by.
String keyStart(String key, int length) =>
    String.fromCharCodes(key.runes.take(length));

/// [values] between bars, as a dictionary entry's labels and search keys
/// are kept, for LIKE to find one whole (`%|eat|%`) or by its start.
String barred(Iterable<String> values) =>
    '|${[for (final value in values) value.replaceAll('|', ' ')].join('|')}|';

String _toHiragana(String text) => String.fromCharCodes([
  for (final code in text.runes)
    if (code >= 0x30A1 && code <= 0x30F6) code - 0x60 else code,
]);

/// How a long vowel with a macron is spelt in the keys: ō as `ou`
/// (とうきょう), as `oo` (おおきい, コーヒー's ー), or once (loose keys);
/// ē as `ei` (せんせい) or `ee`.
const _longVowels = [
  {'ā': 'aa', 'ī': 'ii', 'ū': 'uu', 'ē': 'ei', 'ō': 'ou'},
  {'ā': 'aa', 'ī': 'ii', 'ū': 'uu', 'ē': 'ee', 'ō': 'oo'},
  {'ā': 'a', 'ī': 'i', 'ū': 'u', 'ē': 'e', 'ō': 'o'},
];

String _withoutMacrons(String text, Map<String, String> long) => [
  for (final char in text.split('')) long[char] ?? char,
].join();

/// [text] with full-width Latin letters, digits and signs as the ordinary
/// ones, as the curator writes the keys.
String _halfWidth(String text) => String.fromCharCodes([
  for (final code in text.runes)
    // ！ (U+FF01) to ～ (U+FF5E) lie 0xFEE0 above ! to ~.
    if (code >= 0xFF01 && code <= 0xFF5E)
      code - 0xFEE0
    else if (code == 0x3000)
      0x20
    else
      code,
]);
