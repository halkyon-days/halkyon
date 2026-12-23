import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';

/// Who wrote Tatoeba's sentences.
const tatoebaSentencesCredit = Credit(
  name: 'Tatoeba',
  by: 'Tatoeba contributors',
  license: 'CC-BY-2.0-FR',
  url: 'https://tatoeba.org/en/terms_of_use',
);

/// Tatoeba's code (ISO 639-3) of a language by its BCP 47 tag, for the
/// languages with dictionaries beside Japanese.
String? tatoebaCode(String language) =>
    switch (language.split('-').first.toLowerCase()) {
      'de' => 'deu',
      'el' => 'ell',
      'en' => 'eng',
      'ko' => 'kor',
      'zh' => 'cmn',
      _ => null,
    };

/// How many of Tatoeba's sentences an entry takes at most.
const tatoebaPerEntry = 3;

/// Each sentence's translations by its id (Tatoeba's
/// `<code>-<code>_links.tsv`: a sentence's id and its translation's).
Future<Map<int, List<int>>> readTatoebaLinks(Stream<String> lines) async {
  final links = <int, List<int>>{};
  await for (final line in lines) {
    final fields = line.split('\t');
    if (fields.length < 2) {
      continue;
    }
    if ((int.tryParse(fields[0]), int.tryParse(fields[1])) case (
      final from?,
      final to?,
    )) {
      (links[from] ??= []).add(to);
    }
  }
  return links;
}

/// The sentences of one language by their id (Tatoeba's
/// `<code>_sentences.tsv`: id, language, text), only those [wanted] says.
Future<Map<int, String>> readTatoebaSentences(
  Stream<String> lines, {
  bool Function(int id)? wanted,
}) async {
  final sentences = <int, String>{};
  await for (final line in lines) {
    final first = line.indexOf('\t');
    final second = first < 0 ? -1 : line.indexOf('\t', first + 1);
    if (second < 0) {
      continue;
    }
    final id = int.tryParse(line.substring(0, first));
    if (id != null && (wanted == null || wanted(id))) {
      sentences[id] = line.substring(second + 1);
    }
  }
  return sentences;
}

/// The lines of [dictionary] (a dictionary file, gzipped when its name ends
/// in `.gz`), as a stream.
Stream<String> _linesOf(File dictionary) {
  final bytes = dictionary.openRead();
  return (dictionary.path.endsWith('.gz')
          ? bytes.transform(gzip.decoder)
          : bytes)
      .transform(utf8.decoder)
      .transform(const LineSplitter());
}

/// [dictionary]'s lines with sentences of Tatoeba as examples of its
/// entries: each of [sentences] (in the dictionary's language) with a
/// translation among [translations] (in its meaning language, by [links])
/// goes to the entries its words find by their text keys, up to
/// [tatoebaPerEntry] for each: those using the word as its headword writes
/// it first (Haus rather than zu Hause; 学习 rather than 學習 in simplified
/// characters), then those nearest seven words long, the shortest then; they come first in the entry's first sense, the word as
/// it stands there beside (the app sets it in bold), as JMdict's examples
/// are. The words of a sentence are found as the app finds them in a line
/// of subtitles: at the spaces, Korean's particles taken off where needed,
/// and Chinese by the longest keys. The header credits Tatoeba. The
/// dictionary is read twice, so it is never held whole.
Stream<String> withTatoebaExamples(
  File dictionary, {
  required Map<int, String> sentences,
  required Map<int, String> translations,
  required Map<int, List<int>> links,
}) async* {
  Map<String, Object?>? header;
  // The entries each text key finds, by their place in the file, and their
  // headwords in lower case.
  final byKey = <String, List<int>>{};
  final headwords = <String>[];
  await for (final line in _linesOf(dictionary)) {
    if (header == null) {
      header = jsonDecode(line) as Map<String, Object?>;
      continue;
    }
    final entry = jsonDecode(line) as Map<String, Object?>;
    headwords.add((entry['headword']! as String).toLowerCase());
    for (final key
        in (entry['textKeys'] as List?)?.cast<String>() ?? const <String>[]) {
      (byKey[key.toLowerCase()] ??= []).add(headwords.length - 1);
    }
  }
  if (header == null) {
    return;
  }
  final language = header['language']! as String;
  final glossLanguage = header['glossLanguage']! as String;
  final wordsOf = switch (language.split('-').first) {
    'zh' => (String sentence) => _longestWords(sentence, byKey),
    'ko' => (String sentence) => _koreanWords(sentence, byKey),
    _ => _spacedWords,
  };
  final best = <int, List<({int id, int score, String form})>>{};
  for (final MapEntry(key: id, value: sentence) in sentences.entries) {
    if (!(links[id] ?? const []).any(translations.containsKey)) {
      continue;
    }
    final words = wordsOf(sentence);
    final length = (words.length - 7).abs() * 1000 + sentence.length;
    final seen = <int>{};
    for (final (:key, :text) in words) {
      for (final entry in byKey[key] ?? const <int>[]) {
        if (!seen.add(entry)) {
          continue;
        }
        final score =
            length + (text.toLowerCase() == headwords[entry] ? 0 : 100000);
        final kept = (best[entry] ??= [])
          ..add((id: id, score: score, form: text))
          ..sort(
            (a, b) => a.score != b.score
                ? a.score.compareTo(b.score)
                : a.id.compareTo(b.id),
          );
        if (kept.length > tatoebaPerEntry) {
          kept.removeLast();
        }
      }
    }
  }
  yield '${jsonEncode({
    ...header,
    'credits': [...(header['credits']! as List), if (best.isNotEmpty) tatoebaSentencesCredit.toJson()],
  })}\n';
  // The header (-1), then each entry by its place.
  var place = -1;
  await for (final line in _linesOf(dictionary)) {
    if (place++ < 0) {
      continue;
    }
    final kept = best[place - 1];
    final entry = kept == null
        ? null
        : jsonDecode(line) as Map<String, Object?>;
    final body = entry?['entry'] as Map<String, Object?>?;
    final senses = [
      for (final sense in (body?['senses'] as List? ?? const []))
        Map<String, Object?>.of(sense as Map<String, Object?>),
    ];
    if (entry == null || body == null || kept == null || senses.isEmpty) {
      yield '$line\n';
      continue;
    }
    senses.first['examples'] = [
      for (final (:id, score: _, :form) in kept)
        {
          'text': form,
          language: sentences[id],
          glossLanguage: [for (final other in links[id]!) ?translations[other]]
              .first,
          'tatoeba': id,
        },
      ...(senses.first['examples'] as List? ?? const []),
    ];
    yield '${jsonEncode({
      ...entry,
      'entry': {...body, 'senses': senses},
    })}\n';
  }
}

/// A word of a sentence: the key it is found by, and the text it is there.
typedef _Word = ({String key, String text});

final _letters = RegExp(
  r"[\p{L}\p{M}]+(?:['’\-][\p{L}\p{M}]+)*",
  unicode: true,
);

/// A language written with spaces: each word, lower case.
List<_Word> _spacedWords(String sentence) => [
  for (final match in _letters.allMatches(sentence))
    (key: match[0]!.toLowerCase().replaceAll('’', "'"), text: match[0]!),
];

/// Korean: each word between spaces as it stands if a key finds it, else
/// without the longest particle or ending that leaves one.
List<_Word> _koreanWords(String sentence, Map<String, List<int>> byKey) => [
  for (final match in _letters.allMatches(sentence))
    ?[
          match[0]!,
          for (final particle in koreanParticles)
            if (match[0]!.length > particle.length &&
                match[0]!.endsWith(particle))
              match[0]!.substring(0, match[0]!.length - particle.length),
        ]
        .where(byKey.containsKey)
        .map((word) => (key: word, text: word))
        .firstOrNull,
];

/// Chinese: from the start, each time the longest run of up to eight
/// characters a key finds, then on after it.
List<_Word> _longestWords(String sentence, Map<String, List<int>> byKey) {
  final characters = sentence.runes.toList();
  final words = <_Word>[];
  var start = 0;
  while (start < characters.length) {
    var length = 8;
    for (; length > 0; length--) {
      if (start + length <= characters.length &&
          byKey.containsKey(
            String.fromCharCodes(characters.sublist(start, start + length)),
          )) {
        break;
      }
    }
    if (length == 0) {
      start++;
      continue;
    }
    final text = String.fromCharCodes(
      characters.sublist(start, start + length),
    );
    words.add((key: text, text: text));
    start += length;
  }
  return words;
}

/// The particles and the copula's endings Korean attaches to a word, the
/// longest first, as the app takes them off (`korean_words.dart`).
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
