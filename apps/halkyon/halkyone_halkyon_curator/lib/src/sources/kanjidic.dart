import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/gloss_keys.dart';
import 'package:halkyone_halkyon_curator/src/japanese/kana.dart';
import 'package:xml/xml.dart';

/// Who made KANJIDIC2 and the JLPT kanji lists.
const kanjidicCredits = [
  Credit(
    name: 'KANJIDIC2',
    by: 'Electronic Dictionary Research and Development Group (EDRDG)',
    license: 'CC-BY-SA-4.0',
    url: 'https://www.edrdg.org/edrdg/licence.html',
  ),
  Credit(
    name: 'JLPT kanji lists',
    by:
        "Jonathan Waller (tanos.co.uk); by character in David Gouveia's "
        'kanji-data',
    license: 'CC-BY-4.0',
    url: 'https://www.tanos.co.uk/jlpt/',
  ),
];

/// The JLPT levels in [file], 5 for N5 to 1 for N1, by the character:
/// kanji-data's `kanji.json` (each kanji's `jlpt_new`, Waller's levels
/// since 2010), or the curator's `data/kanji-jlpt.json` made of it (each
/// kanji's level alone).
Future<Map<String, int>> readKanjiJlpt(File file) async {
  final kanji = jsonDecode(await file.readAsString()) as Map<String, Object?>;
  return {
    for (final MapEntry(:key, :value) in kanji.entries)
      if (value case final int level || {'jlpt_new': final int level})
        key: level,
  };
}

/// KANJIDIC2's XML ([text]) as the lines of a dictionary file of Japanese
/// characters with English meanings: every kanji with its on and kun
/// readings, meanings, school grade, stroke count and frequency, and its JLPT
/// level from [jlpt] (N5 to N1 as 5 to 1, by the character); then hiragana
/// and katakana with their romaji. Labels pick a level (`jlpt:n5`), a school
/// grade (`grade:1` … `grade:6`, `grade:secondary`), a kanji's classical
/// radical (`radical:1` … `radical:214`) or a script (`hiragana`,
/// `katakana`); kanji rank by JLPT level, then grade, then frequency.
Iterable<String> kanjidicDictionary(
  String text, {
  Map<String, int> jlpt = const {},
}) sync* {
  final root = XmlDocument.parse(text).rootElement;
  final version =
      root
          .getElement('header')
          ?.getElement('database_version')
          ?.innerText
          .trim() ??
      '';
  yield headerLine(
    DictionaryHeader(
      source: 'kanjidic',
      kind: DictionaryKind.characters,
      sourceVersion: version,
      language: 'ja',
      glossLanguage: 'en',
      license: 'CC-BY-SA-4.0',
      credits: kanjidicCredits,
    ),
  );
  for (final character in root.findElements('character')) {
    if (kanjiEntry(character, jlpt: jlpt) case final entry?) {
      yield entryLine(entry);
    }
  }
  for (final entry in kanaEntries()) {
    yield entryLine(entry);
  }
}

/// KANJIDIC2's `<character>` [character] as an entry; null for one with
/// neither a Japanese reading nor an English meaning.
DictionaryEntry? kanjiEntry(
  XmlElement character, {
  Map<String, int> jlpt = const {},
}) {
  final literal = character.getElement('literal')?.innerText.trim() ?? '';
  if (literal.isEmpty) {
    return null;
  }
  final misc = character.getElement('misc');
  int? number(String name) =>
      int.tryParse(misc?.getElement(name)?.innerText.trim() ?? '');
  final grade = number('grade');
  final strokes = number('stroke_count');
  final frequency = number('freq');
  final level = jlpt[literal];
  // The Kangxi radical it is filed under; KANJIDIC2 also gives Nelson's.
  final radical = int.tryParse(
    character
            .getElement('radical')
            ?.findElements('rad_value')
            .where((value) => value.getAttribute('rad_type') == 'classical')
            .firstOrNull
            ?.innerText
            .trim() ??
        '',
  );

  final groups =
      character
          .getElement('reading_meaning')
          ?.findElements('rmgroup')
          .toList() ??
      const <XmlElement>[];
  List<String> readings(String type) => [
    for (final group in groups)
      for (final reading in group.findElements('reading'))
        if (reading.getAttribute('r_type') == type) reading.innerText.trim(),
  ];
  final on = readings('ja_on');
  final kun = readings('ja_kun');
  final meanings = [
    for (final group in groups)
      for (final meaning in group.findElements('meaning'))
        if (meaning.getAttribute('m_lang') == null) meaning.innerText.trim(),
  ];
  if (on.isEmpty && kun.isEmpty && meanings.isEmpty) {
    return null;
  }

  // Kun readings mark where the okurigana start (`た.べる`) and where the
  // reading attaches to others (`-び`). The whole reading is a key; the
  // character's own part (`た`) only a loose one, or typing `ta` would
  // bring every kanji read た before the kana.
  String whole(String reading) => reading.replaceAll(RegExp('[.-]'), '');
  final kunWhole = {for (final reading in kun) whole(reading)};
  final kunStems = {
    for (final reading in kun) reading.split('.').first.replaceAll('-', ''),
  }.difference(kunWhole);
  final keys = <String>{
    literal,
    for (final reading in on.map(whole)) ...[
      reading,
      toHiragana(reading),
      toRomaji(reading),
    ],
    for (final reading in kunWhole) ...[reading, toRomaji(reading)],
    for (final meaning in meanings) ...glossKeys(meaning),
  }..remove('');
  final looseKeys = {
    for (final stem in kunStems) ...[stem, toRomaji(stem)],
  }.difference(keys)..remove('');
  return DictionaryEntry(
    id: literal,
    headword: literal,
    reading: null,
    labels: [
      if (level != null) 'jlpt:n$level',
      ?switch (grade) {
        final grade? when grade >= 1 && grade <= 6 => 'grade:$grade',
        8 => 'grade:secondary',
        _ => null,
      },
      if (radical != null && radical >= 1 && radical <= 214) 'radical:$radical',
    ],
    rank: switch ((level, grade)) {
      (final level?, _) => (6 - level) * 10000 + (frequency ?? 9999),
      (null, final grade?) when grade <= 8 =>
        100000 + grade * 10000 + (frequency ?? 9999),
      _ => 900000 + (frequency ?? 9999),
    },
    keys: keys.toList(),
    looseKeys: looseKeys.toList(),
    entry: {
      'meanings': meanings,
      'on': on,
      'kun': kun,
      'grade': ?grade,
      'strokes': ?strokes,
      'frequency': ?frequency,
      'jlpt': ?level,
    },
  );
}

/// Hiragana in the order of the kana table: the plain sounds, ん, then
/// those with dakuten and handakuten.
const _hiragana =
    'あいうえおかきくけこさしすせそたちつてとなにぬねのはひふへほまみむめも'
    'やゆよらりるれろわをんがぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽ';

/// The romaji kana tables give where they differ from how the word is
/// read: を as `wo`, telling it from お.
const _tableRomaji = {'を': 'wo'};

/// The hiragana and katakana, in the kana table's order, as entries: each
/// with its romaji, found by it and by how it's read, labelled by its
/// script, ranked before every kanji.
List<DictionaryEntry> kanaEntries() => [
  for (final (script, offset) in const [('hiragana', 0), ('katakana', 0x60)])
    for (final (place, code) in _hiragana.runes.indexed)
      _kana(
        String.fromCharCode(code + offset),
        romaji:
            _tableRomaji[String.fromCharCode(code)] ??
            toRomaji(String.fromCharCode(code)),
        script: script,
        rank: (offset == 0 ? 0 : 1000) + place,
      ),
];

DictionaryEntry _kana(
  String kana, {
  required String romaji,
  required String script,
  required int rank,
}) => DictionaryEntry(
  id: kana,
  headword: kana,
  reading: null,
  labels: [script],
  rank: rank,
  keys: {kana, toHiragana(kana), romaji, toRomaji(kana)}.toList(),
  entry: {'romaji': romaji, 'script': script},
);
