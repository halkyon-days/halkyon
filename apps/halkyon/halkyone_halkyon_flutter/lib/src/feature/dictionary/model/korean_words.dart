import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';

/// A Korean word as text writes it between spaces: Hangul and other
/// letters, a noun with its particles attached (`집에서`).
final _word = RegExp(r'[\p{L}\p{M}]+', unicode: true);

/// The particles and the copula's endings Korean attaches to a word, the
/// longest first (decided 2026-10-14: Korean's own grammar, no analyser;
/// a verb's endings are among its forms in the dictionary).
const koreanParticles = [
  '에서부터',
  '으로부터',
  '이라고는',
  '에게서',
  '한테서',
  '으로서',
  '으로써',
  '으로는',
  '에서는',
  '에서도',
  '에게는',
  '까지는',
  '부터는',
  '이라고',
  '이에요',
  '입니다',
  '이었다',
  '이었어',
  '이지만',
  '처럼',
  '같이',
  '보다',
  '부터',
  '까지',
  '에서',
  '에게',
  '한테',
  '께서',
  '하고',
  '이랑',
  '이나',
  '이다',
  '이야',
  '예요',
  '였다',
  '라고',
  '으로',
  '에는',
  '에도',
  '은',
  '는',
  '이',
  '가',
  '을',
  '를',
  '의',
  '에',
  '도',
  '만',
  '로',
  '와',
  '과',
  '랑',
  '나',
  '야',
  '요',
];

/// The words a Korean word written as [word] may be: itself, and itself
/// without each particle or ending it ends with ([koreanParticles]).
List<({String stem, String particle})> _readings(String word) => [
  (stem: word, particle: ''),
  for (final particle in koreanParticles)
    if (word.length > particle.length && word.endsWith(particle))
      (
        stem: word.substring(0, word.length - particle.length),
        particle: particle,
      ),
];

/// Every key a dictionary is asked for to cut [sentence], Korean, into
/// words: each word between spaces as it stands and without each particle
/// it may end with.
Set<String> koreanSentenceKeys(String sentence) => {
  for (final match in _word.allMatches(sentence))
    for (final (:stem, particle: _) in _readings(match[0]!)) stem.toLowerCase(),
};

/// [sentence], Korean, cut into words, as [found] has them by their keys
/// ([koreanSentenceKeys]): each word between spaces as it stands if the
/// dictionary has it, else without the longest particle that leaves a word
/// (the particle staying text); what lies between stays text.
List<SentencePart> koreanSentenceParts(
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
    for (final (:stem, particle: _) in _readings(match[0]!)) {
      final entries = _entriesOf(found[stem.toLowerCase()]);
      if (entries.isEmpty) {
        continue;
      }
      plainUntil(match.start);
      parts.add(
        SentencePart(
          text: stem,
          start: match.start,
          entries: entries,
        ),
      );
      plainFrom = match.start + stem.length;
      break;
    }
  }
  plainUntil(sentence.length);
  return parts;
}

/// The keys a dictionary is asked for to look up [text], a stretch of a
/// Korean line chosen by hand, as one word: it and it without its
/// particles, if it is one word.
Set<String> koreanStretchKeys(String text) => switch (_word.allMatches(text)) {
  final words when words.length == 1 && words.first[0] == text.trim() => {
    for (final (:stem, particle: _) in _readings(text.trim()))
      stem.toLowerCase(),
  },
  _ => const {},
};

/// [text], a stretch of a Korean line chosen by hand from [start], as one
/// word, as [found] has it by its [koreanStretchKeys].
SentencePart koreanStretchPart(
  String text,
  int start,
  Map<String, List<DictionaryItem>> found,
) {
  if (koreanStretchKeys(text).isEmpty) {
    return SentencePart(text: text, start: start);
  }
  for (final (:stem, particle: _) in _readings(text.trim())) {
    final entries = _entriesOf(found[stem.toLowerCase()]);
    if (entries.isNotEmpty) {
      return SentencePart(
        text: text,
        start: start,
        entries: entries,
      );
    }
  }
  return SentencePart(text: text, start: start);
}

List<DictionaryWord> _entriesOf(List<DictionaryItem>? items) => [
  for (final item in items ?? const <DictionaryItem>[])
    if (item is DictionaryWord) item,
];
