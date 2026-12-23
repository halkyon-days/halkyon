/// The letters (jamo) a Hangul syllable is written with, in order: the
/// consonant it opens with, its vowel, and the consonant or cluster it
/// closes with, if any (닭: ㄷ, ㅏ, ㄺ); [text] itself when it is no Hangul
/// syllable. As the letters stand alone (Unicode's compatibility jamo),
/// which the stroke files draw.
List<String> hangulLetters(String text) {
  if (text.runes.length != 1) {
    return [text];
  }
  final code = text.runes.first - 0xAC00;
  if (code < 0 || code >= 11172) {
    return [text];
  }
  final closing = code % 28;
  return [
    _opening[code ~/ (21 * 28)],
    _vowels[(code ~/ 28) % 21],
    if (closing > 0) _closing[closing - 1],
  ];
}

/// The consonants a syllable opens with, in Unicode's order.
const _opening = [
  'ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ', //
  'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
];

/// The vowels, in Unicode's order.
const _vowels = [
  'ㅏ', 'ㅐ', 'ㅑ', 'ㅒ', 'ㅓ', 'ㅔ', 'ㅕ', 'ㅖ', 'ㅗ', 'ㅘ', //
  'ㅙ', 'ㅚ', 'ㅛ', 'ㅜ', 'ㅝ', 'ㅞ', 'ㅟ', 'ㅠ', 'ㅡ', 'ㅢ', 'ㅣ',
];

/// The consonants and clusters a syllable closes with, in Unicode's order.
const _closing = [
  'ㄱ', 'ㄲ', 'ㄳ', 'ㄴ', 'ㄵ', 'ㄶ', 'ㄷ', 'ㄹ', 'ㄺ', 'ㄻ', //
  'ㄼ', 'ㄽ', 'ㄾ', 'ㄿ', 'ㅀ', 'ㅁ', 'ㅂ', 'ㅄ', 'ㅅ', 'ㅆ', //
  'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
];

/// Whether [text] holds a character of a script whose strokes are drawn:
/// Han characters, kana, Hangul. Words of alphabets written as they are
/// typed (German, Greek, English) are not.
bool hasDrawnScript(String text) => _drawn.hasMatch(text);

final _drawn = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}]',
  unicode: true,
);
