import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';

/// Every vowel's four tone marks, by the vowel.
const _toneMarks = {
  'a': ['ā', 'á', 'ǎ', 'à'],
  'e': ['ē', 'é', 'ě', 'è'],
  'i': ['ī', 'í', 'ǐ', 'ì'],
  'o': ['ō', 'ó', 'ǒ', 'ò'],
  'u': ['ū', 'ú', 'ǔ', 'ù'],
  'ü': ['ǖ', 'ǘ', 'ǚ', 'ǜ'],
};

/// A syllable typed with its tone's number (`ni3`, `lv4`, `nu:3`; 5 or 0
/// for the neutral tone): its letters and the number.
final _numbered = RegExp('([A-Za-zÜü:]+)([0-5])');

/// [text] with each syllable typed with its tone's number written with its
/// tone mark (`ni3hao3` → `nǐhǎo`): the mark on a or e, on the o of ou,
/// else on the last vowel; ü typed as v or u:; the neutral tone unmarked.
/// Pinyin as dictionaries print it, from a keyboard without its marks.
String withToneMarks(String text) => text.replaceAllMapped(_numbered, (match) {
  final letters = match[1]!
      .replaceAll('u:', 'ü')
      .replaceAll('U:', 'Ü')
      .replaceAll('v', 'ü')
      .replaceAll('V', 'Ü');
  final tone = int.parse(match[2]!);
  if (tone == 0 || tone == 5) {
    return letters;
  }
  final lower = letters.toLowerCase();
  final at = switch (lower) {
    _ when lower.contains('a') => lower.indexOf('a'),
    _ when lower.contains('e') => lower.indexOf('e'),
    _ when lower.contains('ou') => lower.indexOf('o'),
    _ => lower.lastIndexOf(RegExp('[iouü]')),
  };
  if (at < 0) {
    return letters;
  }
  final vowel = letters[at];
  final marked = _toneMarks[vowel.toLowerCase()]![tone - 1];
  return letters.replaceRange(
    at,
    at + 1,
    vowel == vowel.toUpperCase() ? marked.toUpperCase() : marked,
  );
});

/// Turns pinyin typed with tone numbers into pinyin with tone marks as it
/// is typed ([withToneMarks]): `ni3` becomes `nǐ` once the 3 is typed, the
/// caret where the person types. Text the device's own input is composing
/// is left to it.
class const PinyinInputFormatter() extends TextInputFormatter {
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
    final before = withToneMarks(text.substring(0, caret));
    final after = withToneMarks(text.substring(caret));
    if (before + after == text) {
      return newValue;
    }
    return TextEditingValue(
      text: before + after,
      selection: TextSelection.collapsed(offset: before.length),
    );
  }
}

/// [pinyin] as pinyin is compared: with tone marks ([withToneMarks]),
/// lower case, without spaces, apostrophes, hyphens or commas (`Xué xí`,
/// `xue2xi2` → `xuéxí`; a saying's `màn , jiù` → `mànjiù`).
String pinyinKey(String pinyin) => withToneMarks(
  pinyin.trim(),
).toLowerCase().replaceAll(RegExp(r"[\s'’·,，-]+"), '');

/// The readings a card's pinyin field gives, one or several (`xíng,
/// háng`), as compared ([pinyinKey]).
Set<String> givenPinyin(String field) => {
  for (final reading in field.split(_readingsApart))
    if (pinyinKey(reading).isNotEmpty) pinyinKey(reading),
};

/// What separates the readings of a pinyin field: a comma written straight
/// after a reading (`xíng, háng`), a semicolon, a slash or an enumeration
/// comma. A comma with a space before it is a saying's own, as CC-CEDICT
/// writes its punctuation between spaces (`bù pà màn , jiù pà zhàn`): the
/// whole saying is its one reading.
final _readingsApart = RegExp(r'(?<!\s)[,，]|[;；/／、]');

/// Whether [reading], of a word in [language] (BCP 47), is pinyin: the word
/// is Chinese (`zh`, in any script or region), and its reading Latin
/// letters, with or without tone marks, whatever their case (CC-CEDICT
/// capitalises names: `Ōu zhōu`), and no kana or Han characters. A
/// Japanese word's romaji (`Tōkyō`, `toukyou`) is none.
bool isPinyin(String reading, {required String? language}) {
  final lower = reading.trim().toLowerCase();
  return primaryLanguageOf(language) == 'zh' &&
      lower.isNotEmpty &&
      _pinyin.hasMatch(lower);
}

/// Pinyin in lower case, as [isPinyin] reads it.
final _pinyin = RegExp(r"^[a-züāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜ\s'’·,，:-]+$");
