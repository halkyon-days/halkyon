import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';

/// The longest a Chinese word of a sentence is taken to be, in characters:
/// CC-CEDICT's longer entries are idioms and names of four to eight.
const longestChineseWord = 8;

/// Every key a dictionary is asked for to cut [sentence], Chinese, into
/// words: from each Han character, each run of Han characters up to
/// [longestChineseWord] long. Chinese doesn't inflect, so a word is looked
/// up only as it stands.
Set<String> chineseSentenceKeys(String sentence) {
  final characters = sentence.runes.toList();
  return {
    for (var start = 0; start < characters.length; start++)
      if (_isHan(characters[start]))
        for (
          var end = start + 1;
          end <= characters.length &&
              end - start <= longestChineseWord &&
              _isHan(characters[end - 1]);
          end++
        )
          String.fromCharCodes(characters.sublist(start, end)),
  };
}

/// [sentence], Chinese, cut into words, as [found] has them by their keys
/// ([chineseSentenceKeys]): from the start, each time the longest run of
/// characters that is a word, then on after it; what no word starts with
/// stays text. Each word knows the longer words running over it into its
/// neighbours ([SentencePart.wider]), which the longest match may have
/// missed.
List<SentencePart> chineseSentenceParts(
  String sentence,
  Map<String, List<DictionaryItem>> found,
) {
  final characters = sentence.runes.toList();
  final offsets = <int>[0];
  for (final character in characters) {
    offsets.add(offsets.last + (character > 0xFFFF ? 2 : 1));
  }
  String text(int from, int length) =>
      String.fromCharCodes(characters.sublist(from, from + length));
  final at = <int, List<({int length, List<DictionaryWord> entries})>>{};
  List<({int length, List<DictionaryWord> entries})> wordsAt(int from) =>
      at[from] ??= [
        for (var length = longestChineseWord; length > 0; length--)
          if (from + length <= characters.length &&
              characters.sublist(from, from + length).every(_isHan))
            if (_entries(found[text(from, length)]) case final entries
                when entries.isNotEmpty)
              (length: length, entries: entries),
      ];

  final parts = <SentencePart>[];
  var plainFrom = 0;
  var start = 0;
  void plainUntil(int end) {
    if (end > plainFrom) {
      parts.add(
        SentencePart(
          text: text(plainFrom, end - plainFrom),
          start: offsets[plainFrom],
        ),
      );
    }
  }

  while (start < characters.length) {
    final word = wordsAt(start).firstOrNull;
    if (word == null) {
      start++;
      continue;
    }
    plainUntil(start);
    final to = start + word.length;
    final wider = <({int from, int length, List<DictionaryWord> entries})>[
      for (
        var other = start;
        other >= 0 && start - other < longestChineseWord;
        other--
      )
        for (final candidate in wordsAt(other))
          if (other + candidate.length >= to &&
              (other < start || other + candidate.length > to))
            (
              from: other,
              length: candidate.length,
              entries: candidate.entries,
            ),
    ]..sort((a, b) => b.length.compareTo(a.length));
    parts.add(
      SentencePart(
        text: text(start, word.length),
        start: offsets[start],
        entries: word.entries,
        wider: [
          for (final longer in wider.take(widerWords))
            SentencePart(
              text: text(longer.from, longer.length),
              start: offsets[longer.from],
              entries: longer.entries,
            ),
        ],
      ),
    );
    start = to;
    plainFrom = start;
  }
  plainUntil(characters.length);
  return parts;
}

/// The keys a dictionary is asked for to look up [text], a stretch of a
/// Chinese line chosen by hand, as one word: it, if it is Han characters.
Set<String> chineseStretchKeys(String text) => {
  if (text.isNotEmpty && text.runes.every(_isHan)) text,
};

/// [text], a stretch of a Chinese line chosen by hand from [start], as one
/// word, as [found] has it by its [chineseStretchKeys].
SentencePart chineseStretchPart(
  String text,
  int start,
  Map<String, List<DictionaryItem>> found,
) => SentencePart(
  text: text,
  start: start,
  entries: chineseStretchKeys(text).isEmpty ? const [] : _entries(found[text]),
);

List<DictionaryWord> _entries(List<DictionaryItem>? items) => [
  for (final item in items ?? const <DictionaryItem>[])
    if (item is DictionaryWord) item,
];

/// Whether [character] is a Han character (or 〇, the zero).
bool _isHan(int character) =>
    (character >= 0x3400 && character <= 0x4DBF) ||
    (character >= 0x4E00 && character <= 0x9FFF) ||
    (character >= 0xF900 && character <= 0xFAFF) ||
    (character >= 0x20000 && character <= 0x3134F) ||
    character == 0x3007;
