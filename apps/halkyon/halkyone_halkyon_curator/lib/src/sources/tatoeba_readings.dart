import 'dart:convert';

/// A transcription of one of Tatoeba's sentences: its `text` in Tatoeba's
/// way of writing it, and whether someone wrote or checked it (`reviewed`)
/// rather than Tatoeba making it alone (MeCab's furigana, the automatic
/// pinyin).
typedef Transcription = ({String text, bool reviewed});

/// A reading over a part of a sentence: from its start to its end (UTF-16 code
/// units, as Dart's strings count), and what it reads.
typedef Ruby = (int start, int end, String reading);

/// The scripts Tatoeba transcribes a language into that give readings over
/// it: furigana over Japanese (`Hrkt`), pinyin over Mandarin (`Latn`).
const _rubyScripts = {'jpn': 'Hrkt', 'cmn': 'Latn'};

/// Tatoeba's transcriptions of one language by their sentence's ID
/// (Tatoeba's `<code>_transcriptions.tsv`: id, language, script, the user
/// who wrote or last checked it, empty for none, and the text), only those
/// in the script that gives readings over it.
Future<Map<int, Transcription>> readTatoebaTranscriptions(
  Stream<String> lines,
) async {
  final transcriptions = <int, Transcription>{};
  await for (final line in lines) {
    final fields = line.split('\t');
    if (fields.length < 5 || _rubyScripts[fields[1]] != fields[2]) {
      continue;
    }
    if (int.tryParse(fields[0]) case final id?) {
      transcriptions[id] = (
        text: fields.sublist(4).join('\t'),
        reviewed: fields[3].isNotEmpty,
      );
    }
  }
  return transcriptions;
}

/// The readings [transcription] gives over [sentence] in [language] (a BCP
/// 47 tag): furigana for Japanese, from Tatoeba's `[漢字|かん|じ]` (one
/// reading for each character where there are as many, else one for all);
/// pinyin with tone marks for Chinese, each of Tatoeba's words over as
/// many of the sentence's Han characters as it has syllables. Null for
/// another language, a transcription of another sentence or one that
/// doesn't count up, and one without any reading.
List<Ruby>? rubyOf(String language, String sentence, String transcription) {
  final ruby = switch (language.split('-').first.toLowerCase()) {
    'ja' => _furigana(sentence, transcription),
    'zh' => _pinyin(sentence, transcription),
    _ => null,
  };
  return ruby == null || ruby.isEmpty ? null : ruby;
}

final _bracket = RegExp(r'\[([^\[\]|]+)((?:\|[^\[\]|]*)+)\]');

List<Ruby>? _furigana(String sentence, String transcription) {
  final ruby = <Ruby>[];
  final plain = StringBuffer();
  var at = 0;
  for (final match in _bracket.allMatches(transcription)) {
    plain.write(transcription.substring(at, match.start));
    final base = match[1]!;
    final readings = match[2]!.substring(1).split('|');
    final characters = base.runes.map(String.fromCharCode).toList();
    if (readings.length == characters.length) {
      for (final (i, character) in characters.indexed) {
        if (readings[i].isNotEmpty) {
          ruby.add((
            plain.length,
            plain.length + character.length,
            readings[i],
          ));
        }
        plain.write(character);
      }
    } else {
      ruby.add((plain.length, plain.length + base.length, readings.join()));
      plain.write(base);
    }
    at = match.end;
  }
  plain.write(transcription.substring(at));
  return plain.toString() == sentence ? ruby : null;
}

final _han = RegExp(r'\p{Script=Han}', unicode: true);

final _syllable = RegExp('([a-zü]+(?::[a-z]*)?)([1-5])', caseSensitive: false);

List<Ruby>? _pinyin(String sentence, String transcription) {
  // Where each Han character of the sentence is.
  final characters = [
    for (final match in _han.allMatches(sentence)) (match.start, match.end),
  ];
  final ruby = <Ruby>[];
  var next = 0;
  for (final word in transcription.split(RegExp(r'\s+'))) {
    final syllables = [
      for (final match in _syllable.allMatches(word))
        _marked(match[1]!.toLowerCase(), int.parse(match[2]!)),
    ];
    if (syllables.isEmpty) {
      continue;
    }
    if (next + syllables.length > characters.length) {
      return null;
    }
    ruby.add((
      characters[next].$1,
      characters[next + syllables.length - 1].$2,
      syllables.join(),
    ));
    next += syllables.length;
  }
  return next == characters.length ? ruby : null;
}

const _toneMarks = {
  'a': 'āáǎà',
  'e': 'ēéěè',
  'i': 'īíǐì',
  'o': 'ōóǒò',
  'u': 'ūúǔù',
  'ü': 'ǖǘǚǜ',
};

/// [syllable] with [tone] marked: on its a or e, the o of ou, else its
/// last vowel; none for the neutral tone (5). `u:` and `v` are ü.
String _marked(String syllable, int tone) {
  final letters = syllable.replaceAll('u:', 'ü').replaceAll('v', 'ü');
  if (tone == 5) {
    return letters;
  }
  final vowel = letters.contains('a')
      ? letters.indexOf('a')
      : letters.contains('e')
      ? letters.indexOf('e')
      : letters.contains('ou')
      ? letters.indexOf('o')
      : letters.lastIndexOf(RegExp('[aeiouü]'));
  if (vowel < 0) {
    return letters;
  }
  return letters.replaceRange(
    vowel,
    vowel + 1,
    _toneMarks[letters[vowel]]![tone - 1],
  );
}

/// A dictionary file's [lines] (without their line ends) with readings over its examples: each
/// example with a Tatoeba ID among [transcriptions] whose readings fit its
/// sentence gets them as `ruby` (`[start, end, reading]` each), and
/// `rubyUnreviewed` where no one wrote or checked them. The header and
/// every other line pass as they were, each ended.
Stream<String> withTatoebaReadings(
  Stream<String> lines,
  Map<int, Transcription> transcriptions,
) async* {
  String? language;
  await for (final line in lines) {
    if (language == null) {
      final header = jsonDecode(line) as Map<String, Object?>;
      language = header['language']! as String;
      yield '$line\n';
      continue;
    }
    if (line.isEmpty) {
      continue;
    }
    final entry = jsonDecode(line) as Map<String, Object?>;
    var changed = false;
    Map<String, Object?> withRuby(Map<String, Object?> example) {
      final id = switch (example['tatoeba']) {
        final int id => id,
        final String id => int.tryParse(id),
        _ => null,
      };
      final transcription = transcriptions[id];
      if (transcription == null) {
        return example;
      }
      final sentence = example[language];
      if (sentence is! String) {
        return example;
      }
      final ruby = rubyOf(language!, sentence, transcription.text);
      if (ruby == null) {
        return example;
      }
      changed = true;
      return {
        ...example,
        'ruby': [
          for (final (start, end, reading) in ruby) [start, end, reading],
        ],
        if (!transcription.reviewed) 'rubyUnreviewed': true,
      };
    }

    final body = entry['entry'];
    if (body is! Map<String, Object?> || body['senses'] is! List) {
      yield '$line\n';
      continue;
    }
    final senses = [
      for (final sense in body['senses']! as List)
        if (sense case {'examples': final List<Object?> examples})
          {
            ...sense as Map<String, Object?>,
            'examples': [
              for (final example in examples)
                if (example is Map<String, Object?>)
                  withRuby(example)
                else
                  example,
            ],
          }
        else
          sense,
    ];
    yield changed
        ? '${jsonEncode({
            ...entry,
            'entry': {...body, 'senses': senses},
          })}\n'
        : '$line\n';
  }
}
