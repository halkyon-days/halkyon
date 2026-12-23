import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/chinese_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/german_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/korean_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/spaced_words.dart';

/// How text in a language is cut into the words a dictionary has: at its
/// spaces (German, Greek, English and most others: `spaced_words.dart`), or,
/// for a language writing none between its words, by the longest words the
/// dictionary has from each place (Japanese with its conjugations,
/// `sentence_words.dart`; Chinese, which doesn't inflect,
/// `chinese_words.dart`; decided 2026-10-14). Korean is cut at its spaces,
/// its particles taken off a word the dictionary lacks as it stands
/// (`korean_words.dart`); German at its spaces, a verb whose particle ends
/// the clause found with it (`german_words.dart`).
enum WordCutting() {
  /// At the spaces, each word looked up as it stands.
  spaces,

  /// At the spaces, a verb's separated particle joined on (German).
  spacesGerman,

  /// At the spaces, a word's particles taken off where it needs (Korean).
  spacesKorean,

  /// By the dictionary's longest words, conjugations worked out (Japanese).
  longestJapanese,

  /// By the dictionary's longest words, as they stand (Chinese).
  longestChinese;

  /// How [language] (a BCP 47 tag, `de`, `ja`) is cut.
  static WordCutting of(String language) =>
      switch (language.split('-').first.toLowerCase()) {
        'ja' => longestJapanese,
        'zh' || 'yue' => longestChinese,
        'ko' => spacesKorean,
        'de' => spacesGerman,
        _ => spaces,
      };

  /// The keys a dictionary is asked for to cut [sentence] into words.
  Set<String> keysOf(String sentence) => switch (this) {
    spaces => spacedSentenceKeys(sentence),
    spacesGerman => germanSentenceKeys(sentence),
    spacesKorean => koreanSentenceKeys(sentence),
    longestJapanese => sentenceKeys(sentence),
    longestChinese => chineseSentenceKeys(sentence),
  };

  /// [sentence] cut into words, as [found] has them by their [keysOf].
  List<SentencePart> partsOf(
    String sentence,
    Map<String, List<DictionaryItem>> found,
  ) => switch (this) {
    spaces => spacedSentenceParts(sentence, found),
    spacesGerman => germanSentenceParts(sentence, found),
    spacesKorean => koreanSentenceParts(sentence, found),
    longestJapanese => sentenceParts(sentence, found),
    longestChinese => chineseSentenceParts(sentence, found),
  };

  /// The keys a dictionary is asked for to look up [text], a stretch of a
  /// line chosen by hand, as one word.
  Set<String> stretchKeysOf(String text) => switch (this) {
    spaces || spacesGerman => spacedStretchKeys(text),
    spacesKorean => koreanStretchKeys(text),
    longestJapanese => stretchKeys(text),
    longestChinese => chineseStretchKeys(text),
  };

  /// [text], a stretch chosen by hand from [start], as one word, as [found]
  /// has it by its [stretchKeysOf].
  SentencePart stretchPartOf(
    String text,
    int start,
    Map<String, List<DictionaryItem>> found,
  ) => switch (this) {
    spaces || spacesGerman => spacedStretchPart(text, start, found),
    spacesKorean => koreanStretchPart(text, start, found),
    longestJapanese => stretchPart(text, start, found),
    longestChinese => chineseStretchPart(text, start, found),
  };
}
