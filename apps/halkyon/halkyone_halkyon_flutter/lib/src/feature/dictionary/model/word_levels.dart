import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';

/// The levels a language's words are graded by, as the dictionary and
/// the Watch screen's filter name them: the JLPT's for Japanese (N5
/// first), HSK's for Chinese (1 first, 7 for 7 to 9), KRDict's for Korean
/// (초급 first), none for the others.
enum WordLevels() {
  jlpt,
  hsk,
  korean,
  none;

  /// [language]'s (a BCP 47 tag).
  static WordLevels of(String language) =>
      switch (language.split('-').first.toLowerCase()) {
        'ja' => jlpt,
        'zh' => hsk,
        'ko' => korean,
        _ => none,
      };

  /// Its levels, easiest first.
  List<int> get levels => switch (this) {
    jlpt => const [5, 4, 3, 2, 1],
    hsk => const [1, 2, 3, 4, 5, 6, 7],
    korean => const [1, 2, 3],
    none => const [],
  };

  /// What it calls [level] (`N5`, `HSK 7–9`).
  String nameOf(int level) => switch (this) {
    jlpt => 'N$level',
    hsk when level == 7 => 'HSK 7–9',
    korean => koreanLevelTagName(level),
    _ => 'HSK $level',
  };

  /// Its own name, heading its levels.
  String get name => switch (this) {
    jlpt => 'JLPT',
    korean => 'KRDict',
    _ => 'HSK',
  };
}

/// [word]'s level, JLPT's, HSK's or KRDict's: a word has only one of them.
int? levelOf(DictionaryWord word) => word.jlpt ?? word.hsk ?? word.koreanLevel;
