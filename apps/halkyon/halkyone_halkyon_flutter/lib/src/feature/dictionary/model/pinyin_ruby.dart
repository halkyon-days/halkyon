import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/furigana.dart';

/// [text] (a Chinese word as a sentence has it) in pieces, each character
/// with its syllable of [reading] (pinyin, a syllable to a character, as
/// the dictionary gives it: `xué xí`), shown above it; the whole word with
/// the whole reading when they don't pair up one to one (a letter or a
/// number in the word).
List<RubyPiece> pinyinRuby(String text, String? reading) {
  if (reading == null || reading.trim().isEmpty) {
    return [(text: text, reading: null)];
  }
  final characters = text.runes.toList();
  final syllables = reading.trim().split(RegExp(r'\s+'));
  if (syllables.length != characters.length) {
    return [(text: text, reading: reading)];
  }
  return [
    for (final (index, character) in characters.indexed)
      (text: String.fromCharCode(character), reading: syllables[index]),
  ];
}
