import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/gloss_keys.dart';
import 'package:halkyone_halkyon_curator/src/japanese/kana.dart';
import 'package:halkyone_halkyon_curator/src/json_array_stream.dart';
import 'package:halkyone_halkyon_curator/src/sources/jlpt.dart';

/// Who made JMdict, and turned it into the JSON read here.
const jmdictCredits = [
  Credit(
    name: 'JMdict',
    by: 'Electronic Dictionary Research and Development Group (EDRDG)',
    license: 'CC-BY-SA-4.0',
    url: 'https://www.edrdg.org/edrdg/licence.html',
  ),
  Credit(
    name: 'jmdict-simplified',
    by: 'scriptin',
    license: 'CC-BY-SA-4.0',
    url: 'https://github.com/scriptin/jmdict-simplified',
  ),
];

/// Who wrote the example sentences jmdict-simplified's examples edition
/// ties to JMdict's meanings.
const tatoebaCredit = Credit(
  name: 'Tatoeba',
  by: 'Tatoeba contributors',
  license: 'CC-BY-2.0-FR',
  url: 'https://tatoeba.org/en/terms_of_use',
);

/// JMdict's English edition, as jmdict-simplified writes it (`chunks` of
/// its JSON), as the lines of a dictionary file of Japanese words with
/// English meanings: [jlpt] adds each word's JLPT level, which also ranks
/// it (N5 first, then N4 and on, then the other common words, then the
/// rest). Its examples edition ([examples]) brings Tatoeba's sentences on
/// the meanings, credited; the edition doesn't say which it is, so the
/// caller does.
Stream<String> jmdictDictionary(
  Stream<String> chunks, {
  Map<String, JlptLevel> jlpt = const {},
  bool examples = false,
}) async* {
  final prefix = StringBuffer();
  var started = false;
  await for (final word in jsonArrayElements(
    chunks,
    key: 'words',
    prefix: prefix,
  )) {
    // The fields before the words say which edition it is.
    if (!started) {
      yield headerLine(_headerOf(prefix.toString(), jlpt, examples));
      started = true;
    }
    yield entryLine(jmdictEntry(word! as Map<String, Object?>, jlpt: jlpt));
  }
  if (!started) {
    yield headerLine(_headerOf(prefix.toString(), jlpt, examples));
  }
}

DictionaryHeader _headerOf(
  String prefix,
  Map<String, JlptLevel> jlpt,
  bool examples,
) {
  String? field(String name) =>
      RegExp('"$name"\\s*:\\s*"([^"]*)"').firstMatch(prefix)?[1];
  final languages = RegExp(r'"languages"\s*:\s*\[([^\]]*)\]')
      .firstMatch(prefix);
  if (languages == null || !languages[1]!.contains('"eng"')) {
    throw const FormatException('Not JMdict in English (jmdict-eng).');
  }
  return DictionaryHeader(
    source: 'jmdict',
    sourceVersion: '${field('version')} (${field('dictDate')})',
    language: 'ja',
    glossLanguage: 'en',
    license: 'CC-BY-SA-4.0',
    credits: [
      ...jmdictCredits,
      if (jlpt.isNotEmpty) jlptCredit,
      if (examples) tatoebaCredit,
    ],
  );
}

/// Forms JMdict lists for searching only, not to show.
const _searchOnly = {'sK', 'sk'};

/// Forms a headword avoids: rare, outdated or irregular ones.
const _unusual = {'sK', 'sk', 'rK', 'rk', 'oK', 'ok', 'iK', 'ik', 'io'};

/// The JMdict word [word] (jmdict-simplified's JSON of one entry) as a
/// dictionary entry, its JLPT level from [jlpt].
DictionaryEntry jmdictEntry(
  Map<String, Object?> word, {
  Map<String, JlptLevel> jlpt = const {},
}) {
  final id = word['id']! as String;
  final kanji = _forms(word['kanji']);
  final kana = _forms(word['kana']);
  final level = jlpt[id];

  final senses = [
    for (final sense in (word['sense']! as List).cast<Map<String, Object?>>())
      sense,
  ];

  // The headword: a word JMdict says is usually written in kana (`uk` on
  // its first sense: その, やる, ください) is written in kana, even where
  // the JLPT lists give kanji (其の, 遣る, which JMdict calls rare), and so
  // is one the lists give without kanji. Else the lists' spelling if it is
  // a usual one, or the first usual written form. Without one, the first
  // usual reading, then any written form not kept for searching only: a
  // rare kanji spelling (而して for そして) is never the headword while a
  // usual reading exists.
  bool usual(_Form form) => form.tags.every((tag) => !_unusual.contains(tag));
  final inKana =
      _strings(senses.firstOrNull?['misc']).contains('uk') ||
      (level != null && level.spelling == null);
  final headword =
      (inKana
          ? null
          : kanji
                    .where(
                      (form) => form.text == level?.spelling && usual(form),
                    )
                    .firstOrNull ??
                kanji.where(usual).firstOrNull) ??
      kana.where(usual).firstOrNull ??
      kanji.where((form) => !form.tags.any(_searchOnly.contains)).firstOrNull ??
      kana.first;
  final isKanji = kanji.contains(headword);
  final reading = isKanji
      ? (kana
                    .where(
                      (form) =>
                          usual(form) &&
                          (form.appliesTo.isEmpty ||
                              form.appliesTo.contains(headword.text)),
                    )
                    .firstOrNull ??
                kana.first)
            .text
      : null;

  final glosses = [
    for (final sense in senses)
      for (final gloss
          in (sense['gloss']! as List).cast<Map<String, Object?>>())
        gloss['text']! as String,
  ];

  final common = [...kanji, ...kana].any((form) => form.common);
  // Full-width letters (`Ｔシャツ`) as typed: the server folds queries
  // the same way.
  final keys = <String>{
    for (final form in kanji) halfWidth(form.text).toLowerCase(),
    for (final form in kana) ...[
      halfWidth(form.text),
      toHiragana(halfWidth(form.text)),
      toRomaji(halfWidth(form.text)),
    ],
    for (final gloss in glosses) ...glossKeys(gloss),
  };
  // Long vowels typed once (`tokyo`), after the right spellings: `sushi`
  // finds 寿司 (すし) before 数詞 (すうし).
  final looseKeys = {
    for (final form in kana) ?withShortVowels(toRomaji(form.text)),
  }.difference(keys);

  return DictionaryEntry(
    id: id,
    headword: headword.text,
    reading: reading,
    labels: [if (common) 'common', if (level != null) 'jlpt:n${level.level}'],
    rank: switch (level) {
      // N5 first, each list in its own order; N1 last of them.
      (:final level, :final place, spelling: _) => (6 - level) * 100000 + place,
      null => common ? 600000 : 900000,
    },
    keys: keys.toList(),
    looseKeys: looseKeys.toList(),
    entry: {
      'forms': [
        for (final form in kanji)
          if (!form.tags.any(_searchOnly.contains)) form.toJson(),
      ],
      'readings': [
        for (final form in kana)
          if (!form.tags.any(_searchOnly.contains)) form.toJson(),
      ],
      'senses': [for (final sense in senses) _sense(sense)],
    },
  );
}

/// A written form or reading: its text, whether it is common, JMdict's
/// tags on it, and for a reading the written forms it belongs to (none
/// listed: all).
final class const _Form({
  required final String text,
  required final bool common,
  required final List<String> tags,
  required final List<String> appliesTo,
}) {
  Map<String, Object?> toJson() => {
    'text': text,
    if (common) 'common': true,
    if (tags.isNotEmpty) 'tags': tags,
    if (appliesTo.isNotEmpty) 'forms': appliesTo,
  };
}

List<_Form> _forms(Object? json) => [
  for (final form in (json! as List).cast<Map<String, Object?>>())
    _Form(
      text: form['text']! as String,
      common: form['common'] == true,
      tags: _strings(form['tags']),
      appliesTo: [
        for (final applies in _strings(form['appliesToKanji']))
          if (applies != '*') applies,
      ],
    ),
];

/// A sense as an entry keeps it: its glosses and JMdict's codes, each list
/// only when it holds something; the forms and readings it is limited to.
Map<String, Object?> _sense(Map<String, Object?> sense) {
  final parts = {
    'glosses': [
      for (final gloss
          in (sense['gloss']! as List).cast<Map<String, Object?>>())
        gloss['text']! as String,
    ],
    'pos': _strings(sense['partOfSpeech']),
    'misc': _strings(sense['misc']),
    'field': _strings(sense['field']),
    'dialect': _strings(sense['dialect']),
    'info': _strings(sense['info']),
    // Sentences using the word in this sense (the examples edition): the
    // form it takes there, the sentence, its English, and its Tatoeba id.
    'examples': [
      for (final example
          in (sense['examples'] as List? ?? const [])
              .cast<Map<String, Object?>>())
        if (_sentence(example, 'jpn') case final japanese?)
          {
            'text': example['text'] ?? '',
            'ja': japanese,
            'en': ?_sentence(example, 'eng'),
            if (example['source'] case {'type': 'tatoeba', 'value': final id})
              'tatoeba': id,
          },
    ],
    'forms': [
      for (final form in _strings(sense['appliesToKanji']))
        if (form != '*') form,
    ],
    'readings': [
      for (final form in _strings(sense['appliesToKana']))
        if (form != '*') form,
    ],
  };
  return {
    for (final MapEntry(:key, :value) in parts.entries)
      if (value.isNotEmpty) key: value,
  };
}

List<String> _strings(Object? json) => switch (json) {
  final List<Object?> list => [for (final item in list) item.toString()],
  _ => const [],
};

/// The sentence of [example] in [language] (`jpn`, `eng`), or null.
String? _sentence(Map<String, Object?> example, String language) => [
  for (final sentence
      in (example['sentences'] as List? ?? const [])
          .cast<Map<String, Object?>>())
    if (sentence['lang'] == language) ?sentence['text'] as String?,
].firstOrNull;
