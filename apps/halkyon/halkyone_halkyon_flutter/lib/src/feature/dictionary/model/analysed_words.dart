import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/japanese_deinflection.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/ve_words.dart';

// Japanese cut on the device as Jisho.org cuts it (ADR 0012, decided
// 2026-10-15): MeCab's tokens with IPADIC, grouped into words by Ve's rules
// (`ve_words.dart`), each word then found in the dictionary as
// `sentence_words.dart` finds a stretch: as it stands or as a form of a word
// whose class fits. Unlike the longest match, it knows grammar: 今日は is 今日
// and は, がまだ が and まだ.

/// Every key a dictionary is asked for to cut [sentence], which MeCab and
/// Ve's rules cut into [words]: each stretch from a token's start to a
/// token's end, up to [longestWord] characters holding only what a word may,
/// as it stands and as every word it may be a form of; and each word's
/// dictionary form with the words that may be a form of.
Set<String> analysedSentenceKeys(String sentence, List<VeWord> words) {
  final text = _Text(sentence, words);
  return {
    for (final (index, from) in text.starts.indexed)
      for (final to in text.ends.skip(index))
        if (to - from <= longestWord && text.inWord(from, to))
          for (final form in deinflect(text.stretch(from, to))) form.text,
    for (final word in words)
      if (word.lemma != word.surface && _isWord(word.lemma))
        for (final form in deinflect(word.lemma)) form.text,
  };
}

/// [sentence] cut into the [words] MeCab and Ve's rules found, as [found]
/// has them by their keys ([analysedSentenceKeys]): each word as it stands
/// or as a form of a word, else by its dictionary form (静かな by 静か), else
/// cut into the longest words it holds from token to token (二十五歳 into 二十,
/// 五 and 歳); what no word is stays text. Each word offers the longer
/// words running over it into its neighbours (携帯 and 電話, which MeCab
/// cuts apart, both offer 携帯電話).
List<SentencePart> analysedSentenceParts(
  String sentence,
  List<VeWord> words,
  Map<String, List<DictionaryItem>> found,
) {
  final text = _Text(sentence, words);
  JapaneseWord? wordAt(int from, int to) =>
      to - from <= longestWord && text.inWord(from, to)
      ? japaneseWordOf(text.characters, from, to - from, found)
      : null;

  final taken = <({int from, int to, JapaneseWord word})>[];
  for (final word in words) {
    final from = text.at(word.start);
    final to = text.at(word.end);
    if (wordAt(from, to) case final whole?) {
      taken.add((from: from, to: to, word: whole));
      continue;
    }
    final lemma = word.lemma.runes.toList();
    final byLemma = word.lemma != word.surface && _isWord(word.lemma)
        ? japaneseWordOf(lemma, 0, lemma.length, found)
        : null;
    if (byLemma != null) {
      taken.add((from: from, to: to, word: byLemma));
      continue;
    }
    // The longest words it holds, from token to token.
    final tokens = word.tokens;
    var first = 0;
    while (first < tokens.length) {
      final start = text.at(tokens[first].start);
      var next = first + 1;
      for (var last = tokens.length; last > first; last--) {
        final end = text.at(tokens[last - 1].end);
        if (wordAt(start, end) case final inner?) {
          taken.add((from: start, to: end, word: inner));
          next = last;
          break;
        }
      }
      first = next;
    }
  }

  final parts = <SentencePart>[];
  var plainFrom = 0;
  void plainUntil(int end) {
    if (end > plainFrom) {
      parts.add(
        SentencePart(
          text: text.stretch(plainFrom, end),
          start: text.offsets[plainFrom],
        ),
      );
    }
  }

  for (final (:from, :to, :word) in taken) {
    plainUntil(from);
    final wider = <({int from, int to, JapaneseWord word})>[
      for (final start in text.starts)
        if (start <= from && from - start < longestWord)
          for (final end in text.ends)
            if (end >= to && (start < from || end > to))
              if (wordAt(start, end) case final longer?)
                (from: start, to: end, word: longer),
    ]..sort((a, b) => (b.to - b.from).compareTo(a.to - a.from));
    final seen = <String>{};
    parts.add(
      SentencePart(
        text: text.stretch(from, to),
        start: text.offsets[from],
        entries: word.entries,
        steps: word.steps,
        wider: [
          for (final longer in wider)
            if (seen.add(text.stretch(longer.from, longer.to)))
              SentencePart(
                text: text.stretch(longer.from, longer.to),
                start: text.offsets[longer.from],
                entries: longer.word.entries,
                steps: longer.word.steps,
              ),
        ].take(widerWords).toList(),
      ),
    );
    plainFrom = to;
  }
  plainUntil(text.characters.length);
  return parts;
}

/// Whether [text] holds only what a word may.
bool _isWord(String text) =>
    text.isNotEmpty && text.runes.every(inJapaneseWord);

/// A sentence's characters (code points) and its tokens' bounds among them.
final class _Text(String sentence, List<VeWord> words) {
  this {
    for (final character in characters) {
      offsets.add(offsets.last + (character > 0xFFFF ? 2 : 1));
    }
    _at = {for (final (index, offset) in offsets.indexed) offset: index};
    for (final word in words) {
      for (final token in word.tokens) {
        starts.add(at(token.start));
        ends.add(at(token.end));
      }
    }
  }

  final List<int> characters = sentence.runes.toList();

  /// Each character's offset in UTF-16 units, as Dart's strings count, and
  /// the end's.
  final offsets = <int>[0];

  /// Where each token starts and ends, in characters, in the sentence's
  /// order.
  final starts = <int>[];
  final ends = <int>[];

  late final Map<int, int> _at;

  /// The character at [offset] in UTF-16 units.
  int at(int offset) => _at[offset]!;

  String stretch(int from, int to) =>
      String.fromCharCodes(characters.sublist(from, to));

  /// Whether the characters from [from] to [to] are all of a word.
  bool inWord(int from, int to) {
    for (var at = from; at < to; at++) {
      if (!inJapaneseWord(characters[at])) {
        return false;
      }
    }
    return true;
  }
}
