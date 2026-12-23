import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';

/// A word of a language written with spaces between its words (German,
/// Greek, English): letters and their marks, joined by an apostrophe or a
/// hyphen within it (`don't`, `E-Mail`).
final _word = RegExp(r"[\p{L}\p{M}]+(?:['’\-][\p{L}\p{M}]+)*", unicode: true);

/// The key a dictionary finds [word] by: lower case, with a typographic
/// apostrophe as a plain one, as the dictionary's forms are written.
String _keyOf(String word) => word.toLowerCase().replaceAll('’', "'");

/// Every key a dictionary is asked for to cut [sentence], in a language
/// written with spaces between its words, into words: each word as it
/// stands, in lower case. The dictionary knows each word's forms (`aß`
/// finds `essen`), so nothing is worked out here.
Set<String> spacedSentenceKeys(String sentence) => {
  for (final match in _word.allMatches(sentence)) _keyOf(match[0]!),
};

/// [sentence], in a language written with spaces between its words, cut
/// into its words, as [found] has them by their keys
/// ([spacedSentenceKeys]); what lies between them, and words no entry has,
/// stay text.
List<SentencePart> spacedSentenceParts(
  String sentence,
  Map<String, List<DictionaryItem>> found,
) {
  final parts = <SentencePart>[];
  var plainFrom = 0;
  void plainUntil(int end) {
    if (end > plainFrom) {
      parts.add(
        SentencePart(
          text: sentence.substring(plainFrom, end),
          start: plainFrom,
        ),
      );
    }
  }

  for (final match in _word.allMatches(sentence)) {
    final entries = _entriesOf(match[0]!, found);
    if (entries.isEmpty) {
      continue;
    }
    plainUntil(match.start);
    parts.add(
      SentencePart(text: match[0]!, start: match.start, entries: entries),
    );
    plainFrom = match.end;
  }
  plainUntil(sentence.length);
  return parts;
}

/// The keys a dictionary is asked for to look up [text], a stretch of a
/// line chosen by hand, as one word: none when it holds more than one
/// (dictionaries find text a word at a time).
Set<String> spacedStretchKeys(String text) => switch (_word.allMatches(text)) {
  final words when words.length == 1 && words.first[0] == text.trim() => {
    _keyOf(text.trim()),
  },
  _ => const {},
};

/// [text], a stretch of a line chosen by hand from [start], as one word, as
/// [found] has it by its [spacedStretchKeys]; no entries when it is no word
/// the dictionary has.
SentencePart spacedStretchPart(
  String text,
  int start,
  Map<String, List<DictionaryItem>> found,
) => SentencePart(
  text: text,
  start: start,
  entries: spacedStretchKeys(text).isEmpty
      ? const []
      : _entriesOf(text.trim(), found),
);

/// The entries [word] may be, as [found] has them: those written as it
/// stands first (German's noun `Essen` before its verb `essen`), then those
/// written so in another case (`Haus` at a sentence's start), then those
/// it is a form of, each in the dictionary's order.
List<DictionaryWord> _entriesOf(
  String word,
  Map<String, List<DictionaryItem>> found,
) {
  final key = _keyOf(word);
  final entries = [
    for (final item in found[key] ?? const <DictionaryItem>[])
      if (item is DictionaryWord) item,
  ];
  int order(DictionaryWord entry) => entry.headword == word
      ? 0
      : entry.headword.toLowerCase() == key
      ? 1
      : 2;
  final ordered = [...entries.indexed]
    ..sort((a, b) {
      final byForm = order(a.$2).compareTo(order(b.$2));
      return byForm != 0 ? byForm : a.$1.compareTo(b.$1);
    });
  return [for (final (_, entry) in ordered) entry];
}
