import 'package:flutter/services.dart';

/// [text] with its katakana as hiragana (`タベル` is `たべる`), the
/// long-vowel mark and everything else as it is: two readings are the same
/// when this makes them equal.
String katakanaToHiragana(String text) => String.fromCharCodes([
  for (final code in text.runes)
    // ァ (U+30A1) to ヶ (U+30F6) lie 0x60 above ぁ to ゖ.
    if (code >= 0x30A1 && code <= 0x30F6) code - 0x60 else code,
]);

/// Romaji, as people type it, and the kana it stands for; Hepburn, Kunrei
/// and the ways keyboards spell small kana (`xya`, `ltu`).
const _romaji = {
  // Three letters.
  'kya': 'きゃ', 'kyu': 'きゅ', 'kyo': 'きょ',
  'gya': 'ぎゃ', 'gyu': 'ぎゅ', 'gyo': 'ぎょ',
  'sha': 'しゃ', 'shu': 'しゅ', 'sho': 'しょ', 'shi': 'し', 'she': 'しぇ',
  'sya': 'しゃ', 'syu': 'しゅ', 'syo': 'しょ',
  'cha': 'ちゃ', 'chu': 'ちゅ', 'cho': 'ちょ', 'chi': 'ち', 'che': 'ちぇ',
  'tya': 'ちゃ', 'tyu': 'ちゅ', 'tyo': 'ちょ',
  'tsu': 'つ', 'dzu': 'づ', 'nya': 'にゃ', 'nyu': 'にゅ', 'nyo': 'にょ',
  'hya': 'ひゃ', 'hyu': 'ひゅ', 'hyo': 'ひょ',
  'bya': 'びゃ', 'byu': 'びゅ', 'byo': 'びょ',
  'pya': 'ぴゃ', 'pyu': 'ぴゅ', 'pyo': 'ぴょ',
  'mya': 'みゃ', 'myu': 'みゅ', 'myo': 'みょ',
  'rya': 'りゃ', 'ryu': 'りゅ', 'ryo': 'りょ',
  'jya': 'じゃ', 'jyu': 'じゅ', 'jyo': 'じょ',
  'zya': 'じゃ', 'zyu': 'じゅ', 'zyo': 'じょ',
  'dya': 'ぢゃ', 'dyu': 'ぢゅ', 'dyo': 'ぢょ',
  'xya': 'ゃ', 'xyu': 'ゅ', 'xyo': 'ょ', 'lya': 'ゃ', 'lyu': 'ゅ', 'lyo': 'ょ',
  'xtu': 'っ', 'ltu': 'っ',
  // Two letters.
  'ka': 'か', 'ki': 'き', 'ku': 'く', 'ke': 'け', 'ko': 'こ',
  'ga': 'が', 'gi': 'ぎ', 'gu': 'ぐ', 'ge': 'げ', 'go': 'ご',
  'sa': 'さ', 'si': 'し', 'su': 'す', 'se': 'せ', 'so': 'そ',
  'za': 'ざ', 'zi': 'じ', 'zu': 'ず', 'ze': 'ぜ', 'zo': 'ぞ',
  'ja': 'じゃ', 'ji': 'じ', 'ju': 'じゅ', 'je': 'じぇ', 'jo': 'じょ',
  'ta': 'た', 'ti': 'ち', 'tu': 'つ', 'te': 'て', 'to': 'と',
  'da': 'だ', 'di': 'ぢ', 'du': 'づ', 'de': 'で', 'do': 'ど',
  'na': 'な', 'ni': 'に', 'nu': 'ぬ', 'ne': 'ね', 'no': 'の',
  'ha': 'は', 'hi': 'ひ', 'hu': 'ふ', 'fu': 'ふ', 'he': 'へ', 'ho': 'ほ',
  'fa': 'ふぁ', 'fi': 'ふぃ', 'fe': 'ふぇ', 'fo': 'ふぉ',
  'ba': 'ば', 'bi': 'び', 'bu': 'ぶ', 'be': 'べ', 'bo': 'ぼ',
  'pa': 'ぱ', 'pi': 'ぴ', 'pu': 'ぷ', 'pe': 'ぺ', 'po': 'ぽ',
  'ma': 'ま', 'mi': 'み', 'mu': 'む', 'me': 'め', 'mo': 'も',
  'ya': 'や', 'yu': 'ゆ', 'yo': 'よ',
  'ra': 'ら', 'ri': 'り', 'ru': 'る', 're': 'れ', 'ro': 'ろ',
  'la': 'ら', 'li': 'り', 'lu': 'る', 'le': 'れ', 'lo': 'ろ',
  'wa': 'わ', 'wi': 'うぃ', 'we': 'うぇ', 'wo': 'を',
  'va': 'ゔぁ', 'vi': 'ゔぃ', 'vu': 'ゔ', 've': 'ゔぇ', 'vo': 'ゔぉ',
  "n'": 'ん', 'n’': 'ん',
  'xa': 'ぁ', 'xi': 'ぃ', 'xu': 'ぅ', 'xe': 'ぇ', 'xo': 'ぉ',
  // One letter.
  'a': 'あ', 'i': 'い', 'u': 'う', 'e': 'え', 'o': 'お', '-': 'ー',
};

/// [text] with the romaji typed in it turned into hiragana as far as they
/// spell kana (`taberu` is `たべる`): a doubled consonant is a small っ
/// (`kitte`), `n` before a consonant ん. A doubled `n` before a vowel or
/// `y` is ん and the n-row, as Hepburn writes it (`onna` is おんな,
/// `konnichiwa` こんにちは); ん before a vowel is `n'` (`kin'en`), or `nn`
/// typed once more (`konnnichiha`), as keyboards spell it. What can still
/// become more kana is left as typed (`tab` is `たb`, a last `n` or `nn`
/// stays), unless [finished]. Kana and anything else stay as they are.
String romajiToHiragana(String text, {bool finished = false}) {
  final out = StringBuffer();
  final lower = text.toLowerCase();
  var i = 0;
  while (i < lower.length) {
    final rest = lower.substring(i);
    if (rest.startsWith('nn')) {
      final after = rest.length > 2 ? rest[2] : null;
      if (after == null && !finished) {
        // The next letter decides: おんな or おんあ.
        out.write(text.substring(i));
        break;
      }
      out.write('ん');
      // Before a vowel or y the second n starts the next kana.
      i += after != null && 'aiueoy'.contains(after) ? 1 : 2;
      continue;
    }
    String? kana;
    var length = 0;
    for (final size in const [3, 2, 1]) {
      if (rest.length >= size && _romaji[rest.substring(0, size)] != null) {
        kana = _romaji[rest.substring(0, size)];
        length = size;
        break;
      }
    }
    if (kana != null) {
      out.write(kana);
      i += length;
      continue;
    }
    final char = rest[0];
    final next = rest.length > 1 ? rest[1] : null;
    if ((char == 'n' && next != null && !"aiueoyn'’".contains(next)) ||
        (char == 'm' && next != null && 'bpm'.contains(next))) {
      // ん before another consonant, written m before b, p and m as
      // Hepburn does (`shimbun`, `tempura`).
      out.write('ん');
      i++;
    } else if (next == char && 'bcdfghjkmpqrstvwxyz'.contains(char)) {
      // A doubled consonant: a small っ, the second starting the next kana.
      out.write('っ');
      i++;
    } else if (char == 't' && next == 'c') {
      // っち, as Hepburn writes it: "matcha".
      out.write('っ');
      i++;
    } else if (char == 'n' && next == null && finished) {
      out.write('ん');
      i++;
    } else {
      out.write(text[i]);
      i++;
    }
  }
  return out.toString();
}

/// Turns romaji into hiragana as they are typed, for answers in kana on a
/// keyboard without Japanese: what can't be kana yet stays as typed, and
/// the caret stays where the person types, also in the middle. Text being
/// composed by the device's own Japanese input is left to it.
class const KanaInputFormatter() extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    final text = newValue.text;
    final caret = newValue.selection.isValid && newValue.selection.isCollapsed
        ? newValue.selection.baseOffset.clamp(0, text.length)
        : text.length;
    // What is before the caret and after it, each on its own: the romaji
    // typed is right before the caret, and the caret goes after its kana.
    final before = romajiToHiragana(text.substring(0, caret));
    final after = romajiToHiragana(text.substring(caret));
    if (before + after == text) {
      return newValue;
    }
    return TextEditingValue(
      text: before + after,
      selection: TextSelection.collapsed(offset: before.length),
    );
  }
}

/// The ways [typed] may be read as kana, finished: long vowels with
/// macrons spelt both ways (`ō` as `ou` and as `oo`), so `tōkyō` reads
/// とうきょう and `ōkii` おおきい; katakana as hiragana, without spaces.
Set<String> typedReadings(String typed) => {
  for (final long in const [
    {'ā': 'aa', 'ī': 'ii', 'ū': 'uu', 'ē': 'ei', 'ō': 'ou'},
    {'ā': 'aa', 'ī': 'ii', 'ū': 'uu', 'ē': 'ee', 'ō': 'oo'},
  ])
    readingKey(
      romajiToHiragana(
        [for (final char in typed.split('')) long[char] ?? char].join(),
        finished: true,
      ),
    ),
};

/// [reading] as readings are compared: in hiragana, without spaces.
String readingKey(String reading) =>
    katakanaToHiragana(reading).replaceAll(RegExp(r'\s+'), '');

/// The readings a card's reading field gives, one or several (`いく、ゆく`),
/// as compared ([readingKey]).
Set<String> givenReadings(String field) => {
  for (final reading in field.split(RegExp('[、,，;；/／]')))
    if (readingKey(reading).isNotEmpty) readingKey(reading),
};
