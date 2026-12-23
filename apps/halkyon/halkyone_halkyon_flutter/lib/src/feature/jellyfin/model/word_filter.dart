import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/word_levels.dart';

/// Which of a video's words to list by whether the studyset holds them.
enum WordsShown() {
  /// Those it lacks: what is left to learn from the video.
  fresh,

  /// Those it holds already.
  held,

  /// All of them.
  all,
}

/// What kind of word a word is, by its first sense's grammar (JMdict's
/// codes): the classes a learner sorts words by.
enum WordClass() {
  noun,
  verb,
  adjective,
  adverb,
  expression,
  other,
}

/// The class of [word], by its first sense: `n…` and pronouns nouns, `v…`
/// verbs, `adj-…` adjectives, `adv…` adverbs, `exp` expressions.
WordClass wordClassOf(DictionaryWord word) {
  // Wiktionary names it in full, for the whole entry.
  if (word.partOfSpeech case final pos?) {
    return switch (pos) {
      'noun' || 'pronoun' => WordClass.noun,
      'verb' => WordClass.verb,
      'adjective' => WordClass.adjective,
      'adverb' => WordClass.adverb,
      'phrase' => WordClass.expression,
      _ => WordClass.other,
    };
  }
  final pos = word.senses.firstOrNull?.pos ?? const <String>[];
  bool any(bool Function(String code) test) => pos.any(test);
  if (any((code) => code == 'exp')) {
    return WordClass.expression;
  }
  if (any((code) => code.startsWith('v') && code != 'vs' && code != 'vs-s') &&
      !any((code) => code == 'n')) {
    return WordClass.verb;
  }
  if (any((code) => code.startsWith('adj'))) {
    return WordClass.adjective;
  }
  if (any((code) => code.startsWith('adv'))) {
    return WordClass.adverb;
  }
  if (any((code) => code == 'n' || code.startsWith('n-') || code == 'pn')) {
    return WordClass.noun;
  }
  return WordClass.other;
}

/// Which of a video's words its list shows (decided 2026-10-13): by
/// whether the studyset holds them, by level ([levels], JLPT's or HSK's,
/// [levelOf]; null for words without one; none chosen, any) and by
/// [classes] (none chosen, any).
final class const WordFilter({
  final WordsShown shown = WordsShown.fresh,
  final Set<int?> levels = const {},
  final Set<WordClass> classes = const {},
}) with Equatable {
  /// Whether it narrows the list beyond what it shows at first.
  bool get narrows =>
      shown == WordsShown.held || levels.isNotEmpty || classes.isNotEmpty;

  /// Whether [word] is listed, the studyset holding it or not ([held]).
  bool admits(DictionaryWord word, {required bool held}) =>
      switch (shown) {
        WordsShown.fresh => !held,
        WordsShown.held => held,
        WordsShown.all => true,
      } &&
      (levels.isEmpty || levels.contains(levelOf(word))) &&
      (classes.isEmpty || classes.contains(wordClassOf(word)));

  WordFilter copyWith({
    WordsShown? shown,
    Set<int?>? levels,
    Set<WordClass>? classes,
  }) => WordFilter(
    shown: shown ?? this.shown,
    levels: levels ?? this.levels,
    classes: classes ?? this.classes,
  );

  @override
  List<Object?> get props => [shown, levels, classes];
}
