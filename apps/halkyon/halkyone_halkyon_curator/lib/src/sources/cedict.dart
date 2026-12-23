import 'dart:io';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/gloss_keys.dart';
import 'package:halkyone_halkyon_curator/src/wordfreq.dart';

/// Who makes CC-CEDICT.
const cedictCredit = Credit(
  name: 'CC-CEDICT',
  by: 'MDBG and the CC-CEDICT contributors',
  license: 'CC-BY-SA-4.0',
  url: 'https://www.mdbg.net/chinese/dictionary?page=cc-cedict',
);

/// Who set the HSK levels, and who made them readable.
const hskCredit = Credit(
  name: 'HSK 3.0 vocabulary (examination syllabus, 2025)',
  by:
      'Center for Language Education and Cooperation; extracted by '
      'Alvaro Serrano (hsk30)',
  license: 'MIT',
  url: 'https://github.com/harukicoder/hsk30',
);

/// The name of CC-CEDICT's dictionary file in simplified or [traditional]
/// characters.
String cedictFileName({required bool traditional}) =>
    'cc-cedict-${traditional ? 'hant' : 'hans'}-en.jsonl.gz';

/// HSK levels by word (simplified) and its pinyin, with its tones (`toned`,
/// marks, no spaces: `xuéxí`) and without (`toneless`: `xuexi`): 1 to 6,
/// and 7 for the advanced levels 7 to 9, which the syllabus doesn't tell
/// apart.
typedef HskLevels = ({
  Map<(String, String), int> toned,
  Map<(String, String), int> toneless,
});

/// No HSK levels.
const noHskLevels = (
  toned: <(String, String), int>{},
  toneless: <(String, String), int>{},
);

/// [pinyin] with tone marks, as a key: lower case, letters and marks
/// alone (`xué xí`, `xuéxí` → `xuéxí`).
String _tonedKey(String pinyin) =>
    pinyin.toLowerCase().replaceAll(RegExp(r"[\s\-'’·]"), '');

/// The HSK levels of the 2025 examination syllabus, as `hsk30` extracted
/// them ([file]: word, level, another level of a homograph, pinyin, part of
/// speech). A word graded twice keeps its lower level.
Future<HskLevels> readHskLevels(File file) async {
  final toned = <(String, String), int>{};
  final toneless = <(String, String), int>{};
  for (final line in await file.readAsLines()) {
    final [word, level, ..., pinyin, _] = switch (line.split('\t')) {
      final fields when fields.length >= 5 => fields,
      _ => const ['', '', '', '', ''],
    };
    final number = int.tryParse(level);
    if (number == null || word.isEmpty) {
      continue;
    }
    for (final (levels, key) in [
      (toned, (word, _tonedKey(pinyin))),
      (toneless, (word, tonelessPinyin(pinyin))),
    ]) {
      final known = levels[key];
      levels[key] = known == null || number < known ? number : known;
    }
  }
  return (toned: toned, toneless: toneless);
}

/// CC-CEDICT ([text], its file as MDBG publishes it) as the lines of a
/// dictionary file of Chinese words with English meanings: in simplified
/// characters (`zh-Hans`, the headword simplified, the traditional among
/// its forms) or [traditional] ones (`zh-Hant`), each a dictionary of its
/// own so a studyset in either finds its words as it writes them. Readings
/// are pinyin with tone marks, a syllable to a character. [hsk] gives the
/// words' HSK levels (`hsk:1` … `hsk:7`, the last for 7 to 9), which also
/// rank them (HSK 1 first), then [frequencies] the rest.
Iterable<String> cedictDictionary(
  String text, {
  required bool traditional,
  HskLevels hsk = noHskLevels,
  WordFrequencies? frequencies,
}) sync* {
  final version = RegExp(r'^#! date=(\S+)', multiLine: true).firstMatch(text);
  yield headerLine(
    DictionaryHeader(
      source: 'cc-cedict-${traditional ? 'hant' : 'hans'}',
      sourceVersion: version?[1]?.substring(0, 10) ?? '',
      language: traditional ? 'zh-Hant' : 'zh-Hans',
      glossLanguage: 'en',
      license: 'CC-BY-SA-4.0',
      credits: [
        cedictCredit,
        if (hsk.toned.isNotEmpty) hskCredit,
        if (frequencies != null && frequencies.length > 0) ...wordfreqCredits,
      ],
    ),
  );
  final line = RegExp(r'^(\S+) (\S+) \[([^\]]*)\] /(.*)/\s*$');
  final matches = [
    for (final row in text.split('\n'))
      if (!row.startsWith('#')) ?line.firstMatch(row),
  ];
  // Words with an entry in lower-case pinyin: their level is that one's,
  // not a name's written alike (书 shū, a book, not 書 Shū, the Book of
  // Documents).
  final common = {
    for (final match in matches)
      if (match[3]!.toLowerCase() == match[3])
        (match[2]!, tonelessPinyin(match[3]!)),
  };
  // Words of the syllabus some entry reads with its tones: only those
  // entries get the level (和 hé, not 和 hè); the others' by their letters,
  // as the syllabus marks tone changes (一下 yíxià) CC-CEDICT doesn't.
  final readWithTones = {
    for (final match in matches)
      if (hsk.toned.containsKey((
        match[2]!,
        _tonedKey(pinyinWithToneMarks(match[3]!)),
      )))
        match[2]!,
  };
  // Entries that are only variants of another (咊, an old variant of 和
  // hé): no entries of their own, but written forms finding that one.
  final variantsOf = <(String, String), Set<String>>{};
  final variantsOnly = <RegExpMatch>{};
  for (final match in matches) {
    final definitions = [
      for (final definition in match[4]!.split('/'))
        if (definition.trim().isNotEmpty) definition.trim(),
    ];
    final targets = [
      for (final definition in definitions)
        ?_variantTarget.firstMatch(definition),
    ];
    if (definitions.isEmpty || targets.length != definitions.length) {
      continue;
    }
    variantsOnly.add(match);
    for (final target in targets) {
      final written = target[1]!.split('|');
      variantsOf
          .putIfAbsent((written.last, target[2]!.toLowerCase()), () => {})
          .addAll({match[1]!, match[2]!});
    }
  }
  for (final match in matches) {
    if (variantsOnly.contains(match)) {
      continue;
    }
    final named = match[3]!.toLowerCase() != match[3];
    final key = (match[2]!, tonelessPinyin(match[3]!));
    yield entryLine(
      cedictEntry(
        traditionalForm: match[1]!,
        simplifiedForm: match[2]!,
        pinyin: match[3]!,
        definitions: match[4]!.split('/'),
        traditional: traditional,
        hsk: named && common.contains(key) ? noHskLevels : hsk,
        byTones: readWithTones.contains(match[2]),
        frequencies: frequencies,
        variants: variantsOf[(match[2]!, match[3]!.toLowerCase())] ?? const {},
      ),
    );
  }
}

/// A meaning that only says a word is a variant of another, as
/// `variant of 和[he2]` and `old variant of 個|个[ge4]` (the target in
/// traditional|simplified characters).
final _variantTarget = RegExp(
  r'^(?:old |archaic |Japanese )?variant of (\S+?)\[([^\]]+)\]$',
);

/// One line of CC-CEDICT as a dictionary entry; [variants], written forms
/// of entries that are only its variants, find it in text and searches.
DictionaryEntry cedictEntry({
  required String traditionalForm,
  required String simplifiedForm,
  required String pinyin,
  required List<String> definitions,
  required bool traditional,
  HskLevels hsk = noHskLevels,
  WordFrequencies? frequencies,

  /// Whether the syllabus's reading of the word is matched with its tones.
  bool byTones = false,
  Set<String> variants = const {},
}) {
  final headword = traditional ? traditionalForm : simplifiedForm;
  final other = traditional ? simplifiedForm : traditionalForm;
  final marked = pinyinWithToneMarks(pinyin);
  final toneless = tonelessPinyin(pinyin);
  final level = byTones
      ? hsk.toned[(simplifiedForm, _tonedKey(marked))]
      : hsk.toneless[(simplifiedForm, toneless)];
  final place = frequencies?.placeOf(simplifiedForm);
  // Measure words are a remark on the word, not a meaning.
  final classifiers = [
    for (final definition in definitions)
      if (definition.startsWith('CL:'))
        for (final classifier in definition.substring(3).split(','))
          _readableCrossReference(classifier.trim()),
  ];
  final senses = [
    for (final definition in definitions)
      if (definition.trim().isNotEmpty && !definition.startsWith('CL:'))
        _readableCrossReference(definition.trim()),
  ];
  return DictionaryEntry(
    // Its line's own key, as CC-CEDICT's editor names an entry.
    id: '$traditionalForm $simplifiedForm [$pinyin]',
    headword: headword,
    reading: marked,
    labels: [
      if (place != null && place < 15000) 'common',
      if (level != null) 'hsk:$level',
    ],
    rank: switch (level) {
      final level? => level * 100000 + (place ?? 99999).clamp(0, 99999),
      null => 1000000 + (place ?? 900000),
    },
    keys: {
      headword,
      other,
      ...variants,
      marked.replaceAll(' ', '').toLowerCase(),
      toneless,
      pinyin.replaceAll(' ', '').toLowerCase(),
      for (final sense in senses)
        for (final gloss in sense.split(';')) ...glossKeys(gloss),
    }.toList(),
    looseKeys: [marked.toLowerCase(), pinyin.toLowerCase()],
    textKeys: {headword, other, ...variants}.toList(),
    entry: {
      if (other != headword)
        'forms': [
          {'text': other},
        ],
      'readings': [
        {'text': marked},
      ],
      'senses': [
        for (final sense in senses)
          {
            'glosses': [
              for (final gloss in sense.split(';'))
                if (gloss.trim().isNotEmpty) gloss.trim(),
            ],
          },
      ],
      if (classifiers.isNotEmpty) 'classifiers': classifiers,
    },
  );
}

/// CC-CEDICT's cross-references (`個|个[ge4]`) as people read them: the
/// characters once where both scripts write them alike, the pinyin with
/// tone marks (`個|个 gè`).
String _readableCrossReference(String text) => text.replaceAllMapped(
  RegExp(r'\[([^\]]+)\]'),
  (match) => ' ${pinyinWithToneMarks(match[1]!)}',
);

/// CC-CEDICT's numbered pinyin ([numbered]: `xue2 xi2`, `nu:3 er2`) with
/// tone marks (`xué xí`, `nǚ ér`): the mark on a or e, on the o of ou,
/// else on the last vowel; the fifth (neutral) tone unmarked. What is no
/// syllable (letters, digits, `·`) stays as it is.
String pinyinWithToneMarks(String numbered) =>
    [for (final syllable in numbered.split(' ')) _marked(syllable)].join(' ');

String _marked(String syllable) {
  final match = RegExp(r'^([A-Za-z:]+)([1-5])$').firstMatch(syllable);
  if (match == null) {
    return syllable.replaceAll('u:', 'ü').replaceAll('U:', 'Ü');
  }
  final letters = match[1]!
      .replaceAll('u:', 'ü')
      .replaceAll('U:', 'Ü')
      .replaceAll('v', 'ü')
      .replaceAll('V', 'Ü');
  final tone = int.parse(match[2]!);
  if (tone == 5) {
    return letters;
  }
  final lower = letters.toLowerCase();
  final at = switch (lower) {
    _ when lower.contains('a') => lower.indexOf('a'),
    _ when lower.contains('e') => lower.indexOf('e'),
    _ when lower.contains('ou') => lower.indexOf('o'),
    _ => lower.lastIndexOf(RegExp('[iouü]')),
  };
  if (at < 0) {
    return letters;
  }
  final vowel = letters[at];
  final marks = _toneMarks[vowel.toLowerCase()]!;
  final markedVowel = marks[tone - 1];
  return letters.replaceRange(
    at,
    at + 1,
    vowel == vowel.toUpperCase() ? markedVowel.toUpperCase() : markedVowel,
  );
}

const _toneMarks = {
  'a': ['ā', 'á', 'ǎ', 'à'],
  'e': ['ē', 'é', 'ě', 'è'],
  'i': ['ī', 'í', 'ǐ', 'ì'],
  'o': ['ō', 'ó', 'ǒ', 'ò'],
  'u': ['ū', 'ú', 'ǔ', 'ù'],
  'ü': ['ǖ', 'ǘ', 'ǚ', 'ǜ'],
};

/// [pinyin], numbered or with tone marks, as it is typed without tones:
/// letters alone, lower case, ü as u (`xué xí`, `xue2 xi2` → `xuexi`).
String tonelessPinyin(String pinyin) {
  final out = StringBuffer();
  for (final char in pinyin.toLowerCase().split('')) {
    final bare = _toneless[char] ?? char;
    if (RegExp('[a-z]').hasMatch(bare)) {
      out.write(bare);
    }
  }
  return out.toString();
}

/// Every vowel with a tone mark (and ü) by the letter it is typed as.
final _toneless = {
  for (final MapEntry(key: vowel, value: marks) in _toneMarks.entries)
    for (final marked in [...marks, vowel]) marked: vowel == 'ü' ? 'u' : vowel,
};

/// Each character's place among those the words of CC-CEDICT ([text]) are
/// written with, as each script writes them: the place of the most used
/// word with it ([frequencies], by the simplified word), 的 first. A
/// character only in words the frequencies lack, or only in entries that
/// are variants of others, has none; traditional characters are so told
/// from simplified ones written alike in Unihan (这 is its own variant
/// there, but no word in traditional characters is written with it). A
/// simplified character standing alone for several traditional ones (后
/// for 後 and 后) gives its own place to the one the longer words use most
/// (後, of 以後 and 最後), as the frequencies can't tell them apart.
({Map<String, int> simplified, Map<String, int> traditional})
cedictCharacterPlaces(String text, WordFrequencies frequencies) {
  final simplified = <String, int>{};
  final traditional = <String, int>{};
  void keep(Map<String, int> places, String character, int place) {
    final known = places[character];
    if (known == null || place < known) {
      places[character] = place;
    }
  }

  // Single characters' places by their traditional forms, until the
  // longer words have shown which of them is used.
  final alone = <String, Map<String, int>>{};
  final line = RegExp(r'^(\S+) (\S+) \[[^\]]*\] /(.*)/\s*$');
  for (final row in text.split('\n')) {
    if (row.startsWith('#')) {
      continue;
    }
    final match = line.firstMatch(row);
    if (match == null ||
        match[3]!
            .split('/')
            .map((definition) => definition.trim())
            .where((definition) => definition.isNotEmpty)
            .every(_variantTarget.hasMatch)) {
      continue;
    }
    final place = frequencies.placeOf(match[2]!);
    if (place == null) {
      continue;
    }
    for (final character in match[2]!.split('')) {
      keep(simplified, character, place);
    }
    if (match[2]!.length == 1) {
      (alone[match[2]!] ??= {})[match[1]!] = place;
      continue;
    }
    for (final character in match[1]!.split('')) {
      keep(traditional, character, place);
    }
  }
  for (final forms in alone.values) {
    final used = forms.keys.toList()
      ..sort(
        (a, b) =>
            (traditional[a] ?? 1 << 30).compareTo(traditional[b] ?? 1 << 30),
      );
    keep(traditional, used.first, forms[used.first]!);
  }
  return (simplified: simplified, traditional: traditional);
}

/// The HSK levels of characters to recognise in the 2025 examination
/// syllabus, as `hsk30` extracted them ([file]: character, level; 7 for
/// 7 to 9).
Future<Map<String, int>> readHskCharacters(File file) async => {
  for (final line in await file.readAsLines())
    if (line.split('\t') case [final character, final level]
        when character.runes.length == 1)
      character: ?int.tryParse(level),
};

/// The HSK character levels file in the curator's [data] folder.
File hskCharactersFile(Directory data) =>
    File('${data.path}/hsk/syllabus2025_chars.tsv');

/// The HSK levels file in the curator's [data] folder.
File hskFile(Directory data) => File('${data.path}/hsk/syllabus2025_words.tsv');
