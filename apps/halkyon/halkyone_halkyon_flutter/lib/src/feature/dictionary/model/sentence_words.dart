import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/japanese_deinflection.dart';

/// A part of a sentence: a word a dictionary has, as it stands there
/// ([text], from [start]), with the entries it may be, the likeliest first,
/// and how it is conjugated ([steps], when its [entries] list it in another
/// form); or text between words, without entries. [wider] are the longer
/// words running over it into its neighbours, the longest first: what the
/// cut may have missed (decided 2026-10-13: もう tapped in a line cut as
/// もう and ろく also offers 耄碌, もうろく).
final class const SentencePart({
  required final String text,
  required final int start,
  final List<DictionaryWord> entries = const [],
  final List<String> steps = const [],
  final List<SentencePart> wider = const [],
}) with Equatable {
  /// Whether a dictionary has it.
  bool get isWord => entries.isNotEmpty;

  @override
  List<Object?> get props => [text, start, entries, steps, wider];
}

/// How many longer words a word offers at most.
const widerWords = 4;

/// The longest a word of a sentence is taken to be, in characters.
const longestWord = 12;

/// Every key a dictionary is asked for to cut [sentence] into words: from
/// each place a word may start, each stretch up to [longestWord] long that
/// holds nothing a word can't (a space, punctuation), as it stands and as
/// every word it may be a form of.
Set<String> sentenceKeys(String sentence) {
  final characters = sentence.runes.toList();
  return {
    for (var start = 0; start < characters.length; start++)
      if (inJapaneseWord(characters[start]))
        for (
          var end = start + 1;
          end <= characters.length &&
              end - start <= longestWord &&
              inJapaneseWord(characters[end - 1]);
          end++
        )
          for (final form in deinflect(
            String.fromCharCodes(characters.sublist(start, end)),
          ))
            form.text,
  };
}

/// [sentence] cut into words, as [found] has them by their keys (what a
/// dictionary gave for [sentenceKeys]): from the start, each time the
/// longest stretch that is a word, as it stands or as a form of one whose
/// class fits, then on after it; what no word starts with stays text.
///
/// The longest match is what a reader's tap on a word looks up too
/// (Yomichan's way), and doesn't know grammar: 今日は is taken as one word
/// (こんにちは) even where it is 今日 and は.
List<SentencePart> sentenceParts(
  String sentence,
  Map<String, List<DictionaryItem>> found,
) {
  final characters = sentence.runes.toList();
  final parts = <SentencePart>[];
  var plainFrom = 0;
  var start = 0;
  // The offset of each character in UTF-16 units, as Dart's strings count.
  final offsets = <int>[0];
  for (final character in characters) {
    offsets.add(offsets.last + (character > 0xFFFF ? 2 : 1));
  }
  void plainUntil(int end) {
    if (end > plainFrom) {
      parts.add(
        SentencePart(
          text: String.fromCharCodes(characters.sublist(plainFrom, end)),
          start: offsets[plainFrom],
        ),
      );
    }
  }

  // Every word starting at each place, worked out once.
  final at = <int, List<JapaneseWord>>{};
  List<JapaneseWord> wordsAt(int from) =>
      at[from] ??= inJapaneseWord(characters[from])
      ? _wordsAt(characters, from, found)
      : const [];
  final wordStarts = <int>[];
  while (start < characters.length) {
    final word = _pick(wordsAt(start));
    if (word == null) {
      start++;
      continue;
    }
    plainUntil(start);
    wordStarts.add(start);
    parts.add(
      SentencePart(
        text: String.fromCharCodes(
          characters.sublist(start, start + word.length),
        ),
        start: offsets[start],
        entries: word.entries,
        steps: word.steps,
      ),
    );
    start += word.length;
    plainFrom = start;
  }
  plainUntil(characters.length);
  // Each word's longer words: those starting at or before it and ending at
  // or after it, larger than it.
  var next = 0;
  return [
    for (final part in parts)
      if (!part.isWord)
        part
      else
        () {
          final from = wordStarts[next++];
          final to = from + part.text.runes.length;
          final wider = <({int from, JapaneseWord word})>[
            for (
              var other = from;
              other >= 0 && from - other < longestWord;
              other--
            )
              for (final word in wordsAt(other))
                if (other + word.length >= to &&
                    (other < from || other + word.length > to))
                  (from: other, word: word),
          ]..sort((a, b) => b.word.length.compareTo(a.word.length));
          final seen = <String>{};
          return SentencePart(
            text: part.text,
            start: part.start,
            entries: part.entries,
            steps: part.steps,
            wider: [
              for (final (:from, :word) in wider)
                if (seen.add(
                  String.fromCharCodes(
                    characters.sublist(from, from + word.length),
                  ),
                ))
                  SentencePart(
                    text: String.fromCharCodes(
                      characters.sublist(from, from + word.length),
                    ),
                    start: offsets[from],
                    entries: word.entries,
                    steps: word.steps,
                  ),
            ].take(widerWords).toList(),
          );
        }(),
  ];
}

/// A word found in Japanese text: how many characters (code points) it
/// takes, the entries it may be, the likeliest first, how it is conjugated,
/// and whether it is written in kana alone.
typedef JapaneseWord = ({
  int length,
  List<DictionaryWord> entries,
  List<String> steps,
  bool kana,
});

/// Of the words starting at a place, the longest, except that kana of up
/// to three characters that is no common word gives way to a shorter one
/// that is: が and まだ rather than がま (a cattail) and だ. A longer kana
/// word stands even when uncommon (decided 2026-10-13): もうろく (耄碌), not
/// もう and ろく; ichi.moe's segmenter likewise counts long kana words by
/// their length before their commonness.
JapaneseWord? _pick(List<JapaneseWord> words) {
  JapaneseWord? uncommon;
  for (final word in words) {
    if (word.kana &&
        word.length <= 3 &&
        !word.entries.any((entry) => entry.labels.contains('common'))) {
      uncommon ??= word;
      continue;
    }
    return word;
  }
  return uncommon;
}

/// Every word starting at [start], the longest first.
List<JapaneseWord> _wordsAt(
  List<int> characters,
  int start,
  Map<String, List<DictionaryItem>> found,
) {
  var longest = 0;
  while (start + longest < characters.length &&
      longest < longestWord &&
      inJapaneseWord(characters[start + longest])) {
    longest++;
  }
  return [
    for (var length = longest; length > 0; length--)
      ?japaneseWordOf(characters, start, length, found),
  ];
}

/// The word [length] characters (code points) long at [start] of
/// [characters], as [found] has it by its keys, as it stands or as a form of
/// a word whose class fits; null when the dictionary has none. Its keys are
/// the stretch's [deinflect]ions.
JapaneseWord? japaneseWordOf(
  List<int> characters,
  int start,
  int length,
  Map<String, List<DictionaryItem>> found,
) {
  final text = String.fromCharCodes(characters.sublist(start, start + length));
  final kana = !text.runes.any(_isKanji);
  final candidates =
      <({DictionaryWord entry, List<String> steps, int order})>[];
  final seen = <DictionaryRef>{};
  for (final form in deinflect(text)) {
    final key = form.text.toLowerCase();
    for (final (index, item) in (found[key] ?? const []).indexed) {
      if (item is! DictionaryWord ||
          !form.fits([for (final sense in item.senses) ...sense.pos]) ||
          kana && !_writtenAs(item, key, conjugated: form.steps.isNotEmpty) ||
          !seen.add(item.ref)) {
        continue;
      }
      candidates.add((
        entry: item,
        steps: form.steps,
        // As it stands before a form of it, the fewest steps first; a
        // word written as the text is before one only read so, kana
        // before kanji for kana; then the dictionary's order.
        order:
            form.steps.length * 10000 +
            (item.headword == key ? 0 : 1000) +
            (kana && !_usuallyKana(item) ? 500 : 0) +
            index,
      ));
    }
  }
  if (candidates.isEmpty) {
    return null;
  }
  candidates.sort((a, b) => a.order.compareTo(b.order));
  return (
    length: length,
    entries: [for (final each in candidates) each.entry],
    steps: candidates.first.steps,
    kana: kana,
  );
}

/// The keys a dictionary is asked for to look up [text], a stretch of a
/// line chosen by hand, as one word: it as it stands and every word it may
/// be a form of.
Set<String> stretchKeys(String text) => {
  if (text.runes.every(inJapaneseWord))
    for (final form in deinflect(text)) form.text,
};

/// [text], a stretch of a line chosen by hand from [start] (decided
/// 2026-10-13: by characters, so also part of a word the cut took longer,
/// 今日 out of 今日は), as one word, as [found] has it by its
/// [stretchKeys]: the entries it may be, as it stands or as a form of one;
/// none when it is no word the dictionary has, or holds what no word does.
SentencePart stretchPart(
  String text,
  int start,
  Map<String, List<DictionaryItem>> found,
) {
  final characters = text.runes.toList();
  final word = characters.isNotEmpty && characters.every(inJapaneseWord)
      ? japaneseWordOf(characters, 0, characters.length, found)
      : null;
  return SentencePart(
    text: text,
    start: start,
    entries: word?.entries ?? const [],
    steps: word?.steps ?? const [],
  );
}

/// Whether [entry], found by [key] for text written in kana alone, is a
/// word written so: a word of kana as itself, or a word usually written in
/// kana (JMdict's `uk`) by its reading; a word written in kanji only by its
/// reading as it stands, never conjugated. Kana is mostly particles and
/// endings: by any of their readings, ね would be 値 (price), がま a toad,
/// and はもう the volitional of 食む.
bool _writtenAs(
  DictionaryWord entry,
  String key, {
  required bool conjugated,
}) => entry.headword.runes.any(_isKanji)
    ? entry.reading == key && (_usuallyKana(entry) || !conjugated)
    : key == entry.headword || key == entry.reading;

bool _usuallyKana(DictionaryWord entry) =>
    entry.senses.firstOrNull?.misc.contains('uk') ?? false;

bool _isKanji(int character) =>
    (character >= 0x3400 && character <= 0x9FFF) ||
    (character >= 0xF900 && character <= 0xFAFF) ||
    (character >= 0x20000 && character <= 0x3134F) ||
    character == 0x3005;

/// Whether a word may hold [character]: not a space, punctuation or a
/// symbol, nor Latin letters or digits, which a Japanese dictionary's keys
/// hold as romaji and meanings.
bool inJapaneseWord(int character) =>
    // Hiragana and katakana with their marks (but ・), and the prolonged
    // sound mark.
    (character >= 0x3041 && character <= 0x30FF && character != 0x30FB) ||
    // CJK ideographs, their extensions and 々.
    (character >= 0x3400 && character <= 0x9FFF) ||
    (character >= 0xF900 && character <= 0xFAFF) ||
    (character >= 0x20000 && character <= 0x3134F) ||
    character == 0x3005 ||
    // Half-width katakana.
    (character >= 0xFF66 && character <= 0xFF9F);
