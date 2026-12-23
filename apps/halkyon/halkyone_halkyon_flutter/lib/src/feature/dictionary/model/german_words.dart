import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/spaced_words.dart';

/// The particles German separates from their verbs, which end a main
/// clause (`Ich rufe dich morgen an`: anrufen), with the spoken short forms
/// of her- and hin- (`rein`, `raus`, `runter`).
const _particles = {
  'ab', 'an', 'auf', 'aus', 'bei', 'bereit', 'dabei', 'dar', 'davon', //
  'durch', 'ein', 'empor', 'entgegen', 'entlang', 'fern', 'fest', 'fort', //
  'frei', 'gegenüber', 'heim', 'her', 'herab', 'heran', 'herauf', //
  'heraus', 'herbei', 'herein', 'herüber', 'herum', 'herunter', 'hervor', //
  'hin', 'hinab', 'hinauf', 'hinaus', 'hinein', 'hinüber', 'hinunter', //
  'hinzu', 'hoch', 'kennen', 'los', 'mit', 'nach', 'nieder', 'raus', //
  'rein', 'runter', 'statt', 'teil', 'über', 'um', 'unter', 'vor', //
  'voran', 'voraus', 'vorbei', 'vorüber', 'weg', 'weiter', 'wieder', 'zu', //
  'zurecht', 'zurück', 'zusammen',
};

/// A word as German text writes it, and where a clause ends.
final _word = RegExp(r"[\p{L}\p{M}]+(?:['’\-][\p{L}\p{M}]+)*", unicode: true);
final _clauseEnd = RegExp('[.,;:!?…–—()"„“”«»]');

/// Each clause of [sentence] that ends in a separable particle: its words
/// before it that may be its verb (from where they start), and the
/// particle with where it starts. A capitalised word is a noun unless it
/// opens the clause (`Er stellt das Essen ab`: no abessen), where the verb
/// of a question stands (`Rufst du mich an?`).
Iterable<({List<Match> before, Match particle})> _separated(
  String sentence,
) sync* {
  var from = 0;
  for (final end in [
    for (final match in _clauseEnd.allMatches(sentence)) match.start,
    sentence.length,
  ]) {
    final words = _word.allMatches(sentence.substring(from, end)).toList();
    final offset = from;
    from = end + 1;
    if (words.length < 2 ||
        !_particles.contains(words.last[0]!.toLowerCase())) {
      continue;
    }
    // The matches are of the clause alone: moved to the sentence's places.
    final inSentence = [
      for (final word in words)
        _word.matchAsPrefix(sentence, offset + word.start)!,
    ];
    yield (
      before: [
        for (final (index, word) in inSentence.indexed)
          if (index < inSentence.length - 1 &&
              (index == 0 || !_capitalised(word[0]!)))
            word,
      ],
      particle: inSentence.last,
    );
  }
}

/// Whether [word] starts with a capital letter.
bool _capitalised(String word) => word[0] != word[0].toLowerCase();

/// The key of a separated verb's form, its particle joined before it as a
/// subordinate clause writes it (`rufe` … `an`: `anrufe`), which the
/// dictionary has among the verb's forms.
String _joined(Match particle, Match verb) =>
    '${particle[0]!}${verb[0]!}'.toLowerCase();

/// Every key a dictionary is asked for to cut German [sentence]: each word
/// as it stands ([spacedSentenceKeys]), and where a clause ends in a
/// separable particle, each word before it that may be its verb with the
/// particle joined on.
Set<String> germanSentenceKeys(String sentence) => {
  ...spacedSentenceKeys(sentence),
  for (final (:before, :particle) in _separated(sentence))
    for (final verb in before) _joined(particle, verb),
};

/// German [sentence] cut into its words ([spacedSentenceParts]), a
/// separated verb (`rufe` … `an`) offered as the verb it is a form of
/// (anrufen) beside its stem and its particle, as the longer words running
/// over a word are ([SentencePart.wider]): only an entry that is a verb,
/// as Wiktionary's part of speech says.
List<SentencePart> germanSentenceParts(
  String sentence,
  Map<String, List<DictionaryItem>> found,
) {
  // Where each separated verb's stem and particle start, with the verb.
  final verbs = <int, List<SentencePart>>{};
  for (final (:before, :particle) in _separated(sentence)) {
    for (final stem in before) {
      final entries = [
        for (final item in found[_joined(particle, stem)] ?? const [])
          // Joined, a word of another kind may be a word too: ab and er
          // are no aber.
          if (item is DictionaryWord && item.partOfSpeech == 'verb') item,
      ];
      if (entries.isEmpty) {
        continue;
      }
      final verb = SentencePart(
        text: '${stem[0]!} … ${particle[0]!}',
        start: stem.start,
        entries: entries,
      );
      (verbs[stem.start] ??= []).add(verb);
      (verbs[particle.start] ??= []).add(verb);
    }
  }
  return [
    for (final part in spacedSentenceParts(sentence, found))
      if (verbs[part.start] case final wider? when part.isWord)
        SentencePart(
          text: part.text,
          start: part.start,
          entries: part.entries,
          steps: part.steps,
          wider: [...wider, ...part.wider].take(widerWords).toList(),
        )
      else
        part,
  ];
}
