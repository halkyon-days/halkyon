/// Katakana in [text] as hiragana (`テレビ` is `てれび`); everything else,
/// the long-vowel mark `ー` too, as it is.
String toHiragana(String text) => String.fromCharCodes([
  for (final code in text.runes)
    // ァ (U+30A1) to ヶ (U+30F6) lie 0x60 above ぁ to ゖ.
    if (code >= 0x30A1 && code <= 0x30F6) code - 0x60 else code,
]);

/// Two kana read as one sound, in Hepburn romanisation.
const _pairs = {
  'きゃ': 'kya', 'きゅ': 'kyu', 'きょ': 'kyo',
  'ぎゃ': 'gya', 'ぎゅ': 'gyu', 'ぎょ': 'gyo',
  'しゃ': 'sha', 'しゅ': 'shu', 'しょ': 'sho', 'しぇ': 'she',
  'じゃ': 'ja', 'じゅ': 'ju', 'じょ': 'jo', 'じぇ': 'je',
  'ちゃ': 'cha', 'ちゅ': 'chu', 'ちょ': 'cho', 'ちぇ': 'che',
  'ぢゃ': 'ja', 'ぢゅ': 'ju', 'ぢょ': 'jo',
  'にゃ': 'nya', 'にゅ': 'nyu', 'にょ': 'nyo',
  'ひゃ': 'hya', 'ひゅ': 'hyu', 'ひょ': 'hyo',
  'びゃ': 'bya', 'びゅ': 'byu', 'びょ': 'byo',
  'ぴゃ': 'pya', 'ぴゅ': 'pyu', 'ぴょ': 'pyo',
  'みゃ': 'mya', 'みゅ': 'myu', 'みょ': 'myo',
  'りゃ': 'rya', 'りゅ': 'ryu', 'りょ': 'ryo',
  // Sounds of loanwords, written in katakana.
  'ふぁ': 'fa', 'ふぃ': 'fi', 'ふぇ': 'fe', 'ふぉ': 'fo',
  'てぃ': 'ti', 'でぃ': 'di', 'とぅ': 'tu', 'どぅ': 'du',
  'うぃ': 'wi', 'うぇ': 'we', 'うぉ': 'wo',
  'ゔぁ': 'va', 'ゔぃ': 'vi', 'ゔぇ': 've', 'ゔぉ': 'vo',
  'つぁ': 'tsa', 'つぃ': 'tsi', 'つぇ': 'tse', 'つぉ': 'tso',
  'でゅ': 'dyu', 'てゅ': 'tyu', 'ふゅ': 'fyu', 'いぇ': 'ye',
};

/// One kana, in Hepburn romanisation.
const _single = {
  'あ': 'a',
  'い': 'i',
  'う': 'u',
  'え': 'e',
  'お': 'o',
  'か': 'ka',
  'き': 'ki',
  'く': 'ku',
  'け': 'ke',
  'こ': 'ko',
  'が': 'ga',
  'ぎ': 'gi',
  'ぐ': 'gu',
  'げ': 'ge',
  'ご': 'go',
  'さ': 'sa',
  'し': 'shi',
  'す': 'su',
  'せ': 'se',
  'そ': 'so',
  'ざ': 'za',
  'じ': 'ji',
  'ず': 'zu',
  'ぜ': 'ze',
  'ぞ': 'zo',
  'た': 'ta',
  'ち': 'chi',
  'つ': 'tsu',
  'て': 'te',
  'と': 'to',
  'だ': 'da',
  'ぢ': 'ji',
  'づ': 'zu',
  'で': 'de',
  'ど': 'do',
  'な': 'na',
  'に': 'ni',
  'ぬ': 'nu',
  'ね': 'ne',
  'の': 'no',
  'は': 'ha',
  'ひ': 'hi',
  'ふ': 'fu',
  'へ': 'he',
  'ほ': 'ho',
  'ば': 'ba',
  'び': 'bi',
  'ぶ': 'bu',
  'べ': 'be',
  'ぼ': 'bo',
  'ぱ': 'pa',
  'ぴ': 'pi',
  'ぷ': 'pu',
  'ぺ': 'pe',
  'ぽ': 'po',
  'ま': 'ma',
  'み': 'mi',
  'む': 'mu',
  'め': 'me',
  'も': 'mo',
  'や': 'ya',
  'ゆ': 'yu',
  'よ': 'yo',
  'ら': 'ra',
  'り': 'ri',
  'る': 'ru',
  'れ': 're',
  'ろ': 'ro',
  'わ': 'wa',
  'ゐ': 'i',
  'ゑ': 'e',
  'を': 'o',
  'ん': 'n',
  'ゔ': 'vu',
  'ぁ': 'a',
  'ぃ': 'i',
  'ぅ': 'u',
  'ぇ': 'e',
  'ぉ': 'o',
  'ゃ': 'ya',
  'ゅ': 'yu',
  'ょ': 'yo',
  'ゎ': 'wa',
};

/// [kana] in Hepburn romanisation, as people type it: long vowels doubled
/// (`とうきょう` is `toukyou`, `カード` is `kaado`), a small っ doubling the
/// next consonant (`きって` is `kitte`), ん as `n`. What isn't kana stays as
/// it is.
String toRomaji(String kana) {
  final text = toHiragana(kana);
  final out = StringBuffer();
  var doubleNext = false;
  for (var i = 0; i < text.length; i++) {
    final pair = i + 1 < text.length ? text.substring(i, i + 2) : null;
    if (text[i] == 'っ') {
      doubleNext = true;
      continue;
    }
    if (text[i] == 'ー') {
      // The vowel before, again.
      final written = out.toString();
      final vowel = RegExp('[aeiou]').allMatches(written).lastOrNull;
      if (vowel != null) {
        out.write(vowel[0]);
      }
      continue;
    }
    final (sound, length) = switch (_pairs[pair]) {
      final both? => (both, 2),
      _ => (_single[text[i]] ?? text[i], 1),
    };
    if (doubleNext) {
      // っち is "tchi", as Hepburn writes it.
      out.write(sound.startsWith('ch') ? 't' : sound[0]);
      doubleNext = false;
    }
    out.write(sound);
    i += length - 1;
  }
  return out.toString();
}

/// [romaji] with long vowels written once, as people often type a word
/// they know (`toukyou` as `tokyo`, `kaado` as `kado`); null when that
/// changes nothing.
String? withShortVowels(String romaji) {
  final short = romaji
      .replaceAll('ou', 'o')
      .replaceAll('oo', 'o')
      .replaceAll('uu', 'u')
      .replaceAll('aa', 'a')
      .replaceAll('ii', 'i')
      .replaceAll('ee', 'e');
  return short == romaji ? null : short;
}

/// [text] with full-width Latin letters, digits and signs (`Ｔシャツ`,
/// `３Ｄ`) as the ordinary ones people type, and the ideographic space as
/// a space.
String halfWidth(String text) => String.fromCharCodes([
  for (final code in text.runes)
    // ！ (U+FF01) to ～ (U+FF5E) lie 0xFEE0 above ! to ~.
    if (code >= 0xFF01 && code <= 0xFF5E)
      code - 0xFEE0
    else if (code == 0x3000)
      0x20
    else
      code,
]);
