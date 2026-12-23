import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/gloss_keys.dart';
import 'package:halkyone_halkyon_curator/src/json_array_stream.dart';
import 'package:halkyone_halkyon_curator/src/sources/wiktionary.dart';
import 'package:halkyone_halkyon_curator/src/wordfreq.dart';

/// Who makes KRDict, the Basic Korean Dictionary for learners.
const krdictCredit = Credit(
  name: '한국어기초사전 (Basic Korean Dictionary)',
  by: 'National Institute of Korean Language (국립국어원)',
  license: 'CC-BY-SA-2.0-KR',
  url: 'https://krdict.korean.go.kr/kboardPolicy/copyRightTermsInfo',
);

/// The name of KRDict's dictionary file.
const krdictFileName = 'krdict-ko-en.jsonl.gz';

/// KRDict's parts of speech as Wiktionary names them, which the app spells
/// out; a bound noun (의존 명사) is a noun, an auxiliary verb a verb.
const _partsOfSpeech = {
  '명사': 'noun',
  '의존 명사': 'noun',
  '대명사': 'pron',
  '수사': 'num',
  '동사': 'verb',
  '보조 동사': 'verb',
  '형용사': 'adj',
  '보조 형용사': 'adj',
  '관형사': 'det',
  '부사': 'adv',
  '감탄사': 'intj',
  '조사': 'particle',
  '어미': 'ending',
  '접사': 'affix',
};

/// KRDict's learners' levels by their labels: beginner (초급),
/// intermediate (중급), advanced (고급).
const _levels = {'초급': 1, '중급': 2, '고급': 3};

/// The label of a learners' level, 1 to 3.
String koreanLevelLabel(int level) =>
    'level:${const ['beginner', 'intermediate', 'advanced'][level - 1]}';

/// How many senses an entry keeps, and how many forms it shows.
const _maxSenses = 16;
const _maxInflections = 6;

/// KRDict's entries ([entries], each a `LexicalEntry` of its JSON export as
/// decoded) as the lines of a dictionary file of Korean words with English
/// meanings: each with its part of speech, its pronunciation as its
/// reading where it differs from the spelling (같이 [가치]; length marks
/// left out), its Hanja, the forms KRDict gives beside it, and its senses,
/// each with KRDict's English words and definition. Its learners' level
/// labels it (`level:beginner`, `level:intermediate`, `level:advanced`)
/// and ranks it, then [frequencies]; [korean] adds the forms Wiktionary's
/// tables give (가다's 99), which find it in running text with KRDict's.
Stream<String> krdictDictionary(
  Stream<Object?> entries, {
  required String sourceVersion,
  WordFrequencies? frequencies,
  WiktionaryKorean? korean,
}) async* {
  yield headerLine(
    DictionaryHeader(
      source: 'krdict',
      sourceVersion: sourceVersion,
      language: 'ko',
      glossLanguage: 'en',
      license: 'CC-BY-SA-4.0',
      credits: [
        krdictCredit,
        if (korean != null) ...wiktionaryCredits,
        if (frequencies != null && frequencies.length > 0) ...wordfreqCredits,
      ],
    ),
  );
  // A word's frequency goes to its first homographs only, as for
  // Wiktionary's words, the most basic first.
  final seen = <String, int>{};
  await for (final json in entries) {
    if (json is! Map<String, Object?>) {
      continue;
    }
    final entry = krdictEntry(json, frequencies: frequencies, korean: korean);
    if (entry == null) {
      continue;
    }
    final homograph = seen[entry.headword] = (seen[entry.headword] ?? 0) + 1;
    yield entryLine(
      homograph <= commonHomographs
          ? entry
          : DictionaryEntry(
              id: entry.id,
              headword: entry.headword,
              reading: entry.reading,
              labels: [
                for (final label in entry.labels)
                  if (label != 'common') label,
              ],
              rank: entry.rank + 900000,
              keys: entry.keys,
              looseKeys: entry.looseKeys,
              textKeys: entry.textKeys,
              entry: entry.entry,
            ),
    );
  }
}

/// One of KRDict's entries ([json]) as an entry; null for one without an
/// English meaning.
DictionaryEntry? krdictEntry(
  Map<String, Object?> json, {
  WordFrequencies? frequencies,
  WiktionaryKorean? korean,
}) {
  final id = json['att'] == 'id' ? json['val']?.toString() : null;
  final features = _features(json);
  final written = [
    for (final lemma in _list(json['Lemma']))
      if (lemma is Map<String, Object?>) ?_features(lemma)['writtenForm'],
  ];
  if (id == null || written.isEmpty) {
    return null;
  }
  final headword = written.first;
  final senses = [
    for (final sense in _list(json['Sense']))
      if (sense is Map<String, Object?>) ?_sense(sense),
  ];
  if (senses.isEmpty) {
    return null;
  }
  final unit = features['lexicalUnit'];
  final pos = switch (unit) {
    '관용구' || '구' || '문법‧표현' => 'phrase',
    '속담' => 'proverb',
    _ => _partsOfSpeech[features['partOfSpeech']],
  };
  final wordForms = [
    for (final form in _list(json['WordForm']))
      if (form is Map<String, Object?>) form,
  ];
  // Its own pronunciation, then each form as written (가까워지니).
  final pronunciation = [
    for (final form in wordForms)
      if (_features(form)['type'] == '발음') ?_features(form)['pronunciation'],
  ].firstOrNull?.replaceAll('ː', '');
  final inflections = {
    for (final form in wordForms)
      if (_features(form) case {'type': '활용', 'writtenForm': final text}) text,
  }.toList();
  final level = _levels[features['vocabularyLevel']];
  final origin = features['origin'];
  final hanja =
      origin != null &&
          RegExp(r'\p{Script=Han}', unicode: true).hasMatch(origin)
      ? origin
      : null;
  final isWord = unit == null || unit == '단어';
  // An idiom or a proverb carries the id of the word it is filed under
  // (가는 날이 장날 that of 가다): itself as written tells them apart.
  final textKeys = isWord
      ? {
          for (final text in written) text,
          ...inflections,
          ...?korean?.forms[headword],
        }.where((text) => !text.contains(' ')).toList()
      : const <String>[];
  // A verb is used in its forms, rarely as the dictionary writes it
  // (먹어, 먹었다, not 먹다): its own place, else its best form's, behind
  // words used as they stand.
  final formPlaces = [
    for (final text in textKeys)
      if (text != headword) ?frequencies?.placeOf(text),
  ];
  final place =
      frequencies?.placeOf(headword) ??
      (formPlaces.isEmpty ? null : formPlaces.reduce(min) * 2);
  return DictionaryEntry(
    id: isWord ? id : '$id:$headword',
    headword: headword,
    reading:
        pronunciation != null &&
            pronunciation.isNotEmpty &&
            pronunciation.replaceAll(' ', '') != headword.replaceAll(' ', '')
        ? pronunciation
        : null,
    labels: [
      if (level != null) koreanLevelLabel(level),
      if (place != null && place < commonPlaces) 'common',
    ],
    rank: (level ?? 4) * 100000 + (place ?? 99999).clamp(0, 99999),
    keys: {
      ...written,
      ?hanja,
      for (final sense in senses)
        for (final gloss in sense.glosses) ...glossKeys(gloss),
    }.toList(),
    textKeys: textKeys,
    entry: {
      'pos': ?pos,
      if (hanja != null) 'hanja': [hanja],
      if (inflections.isNotEmpty)
        'inflections': [
          for (final text in inflections.take(_maxInflections)) {'text': text},
        ],
      'senses': [
        for (final sense in senses.take(_maxSenses))
          {
            'glosses': sense.glosses,
            if (sense.definition != null) 'info': [sense.definition],
          },
      ],
    },
  );
}

/// A sense with its English words and definition; null without them.
({List<String> glosses, String? definition})? _sense(
  Map<String, Object?> sense,
) {
  for (final equivalent in _list(sense['Equivalent'])) {
    if (equivalent is! Map<String, Object?>) {
      continue;
    }
    final features = _features(equivalent);
    if (features['language'] != '영어') {
      continue;
    }
    final glosses = [
      for (final gloss in (features['lemma'] ?? '').split(RegExp('[;,]')))
        if (gloss.trim().isNotEmpty) gloss.trim(),
    ];
    if (glosses.isEmpty) {
      return null;
    }
    final definition = features['definition']?.trim();
    return (
      glosses: glosses,
      definition: definition == null || definition.isEmpty ? null : definition,
    );
  }
  return null;
}

/// The features (`{"att": …, "val": …}`) of a part of an entry, by name;
/// the first of a name, and none without a value.
Map<String, String> _features(Map<String, Object?> part) => {
  for (final feature in _list(part['feat']).reversed)
    if (feature case {'att': final String name, 'val': final Object value})
      name: value.toString(),
};

/// A part that is one item or a list of them, as a list.
List<Object?> _list(Object? value) => switch (value) {
  null => const [],
  final List<Object?> list => list,
  final item => [item],
};

/// The version KRDict's export names ([fileName], `…_json_20260919.zip`, or
/// one of its files, `1_5000_20260919.json`): its date, `2026-09-19`.
String krdictVersionOf(String fileName) {
  final match = RegExp(r'(\d{4})(\d{2})(\d{2})').firstMatch(fileName);
  return match == null ? '' : '${match[1]}-${match[2]}-${match[3]}';
}

/// The download KRDict's page of exports offers as JSON ([page], its HTML):
/// the number of `batchDownload('217')`, the third of Excel, XML and JSON;
/// null when the page offers none.
String? krdictJsonDownloadOf(String page) {
  final numbers = [
    for (final match in RegExp(r"batchDownload\('(\d+)'\)").allMatches(page))
      match[1]!,
  ];
  return numbers.length >= 3 && numbers[2] != '0' ? numbers[2] : null;
}

/// KRDict's JSON export ([zip], as `dicBatchDownload` gives it: its files
/// `1_5000_….json` to `11_3671_….json`, each a `LexicalResource`): the
/// date it names as its version, and its entries in its files' order,
/// each decoded on its own (a file unpacks to some 95 MB, the export to a
/// gigabyte).
({String version, Stream<Object?> entries}) krdictExport(List<int> zip) {
  int numberOf(ArchiveFile file) =>
      int.tryParse(file.name.split('/').last.split('_').first) ?? 0;
  final files = [
    for (final file in ZipDecoder().decodeBytes(zip).files)
      if (file.isFile && file.name.endsWith('.json')) file,
  ]..sort((a, b) => numberOf(a).compareTo(numberOf(b)));
  Stream<Object?> entries() async* {
    // An export of another shape (the page's buttons reordered, say) would
    // otherwise be written as a dictionary of no words over Korean's.
    var count = 0;
    for (final file in files) {
      final bytes = file.content;
      Stream<List<int>> chunks() async* {
        for (var start = 0; start < bytes.length; start += 1 << 20) {
          yield Uint8List.sublistView(
            bytes,
            start,
            min(start + (1 << 20), bytes.length),
          );
        }
      }

      await for (final entry in jsonArrayElements(
        utf8.decoder.bind(chunks()),
        key: 'LexicalEntry',
      )) {
        count++;
        yield entry;
      }
      file.clear();
    }
    if (count == 0) {
      throw const FormatException("KRDict's export holds no entries.");
    }
  }

  return (
    version: files.isEmpty ? '' : krdictVersionOf(files.first.name),
    entries: entries(),
  );
}
