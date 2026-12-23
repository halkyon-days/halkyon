import 'dart:io';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';

/// A word's JLPT level from Jonathan Waller's lists, 5 for N5 to 1 for N1,
/// its place on that list, and the spelling the list gives it.
typedef JlptLevel = ({int level, int place, String? spelling});

/// Who made the JLPT lists, as yomitan-jlpt-vocab gives them: Waller's
/// lists with each word's JMdict entry and its most common spelling.
const jlptCredit = Credit(
  name: 'JLPT vocabulary lists',
  by:
      "Jonathan Waller (tanos.co.uk); JMdict entries by stephenmk's "
      'yomitan-jlpt-vocab',
  license: 'CC-BY-SA-4.0',
  url: 'https://github.com/stephenmk/yomitan-jlpt-vocab',
);

/// The JLPT levels of the words on the lists `n1.csv` to `n5.csv` in
/// [directory] (yomitan-jlpt-vocab's `original_data`: `jmdict_seq`, `kana`,
/// `kanji`, Waller's meaning), by JMdict entry id. A word on several lists
/// counts at its easiest level; a row without an id is left out.
Future<Map<String, JlptLevel>> readJlptLevels(Directory directory) async {
  final levels = <String, JlptLevel>{};
  // The hardest first, so each easier list overwrites it.
  for (final level in [1, 2, 3, 4, 5]) {
    final file = File('${directory.path}/n$level.csv');
    final rows = (await file.readAsLines()).skip(1);
    for (final (place, row) in rows.indexed) {
      // A blank or short line is left out like a row without an id.
      if (row.split(',') case [final id, _, final kanji, ...]
          when id.trim().isNotEmpty) {
        levels[id.trim()] = (
          level: level,
          place: place,
          spelling: kanji.trim().isEmpty ? null : kanji.trim(),
        );
      }
    }
  }
  return levels;
}
