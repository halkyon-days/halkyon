import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/gloss_keys.dart';
import 'package:halkyone_halkyon_curator/src/sources/alphabets.dart';
import 'package:halkyone_halkyon_curator/src/sources/cedict.dart';
import 'package:halkyone_halkyon_curator/src/sources/wiktionary.dart';
import 'package:halkyone_halkyon_curator/src/wordfreq.dart';

/// Who makes the Unihan database.
const unihanCredit = Credit(
  name: 'Unihan Database',
  by: 'Unicode, Inc.',
  license: 'Unicode-3.0',
  url: 'https://www.unicode.org/reports/tr38/',
);

/// The name of the dictionary file of Chinese characters, simplified or
/// [traditional], or of Korean Hanja ([korean]).
String unihanFileName({bool traditional = false, bool korean = false}) =>
    'unihan-${korean
        ? 'ko'
        : traditional
        ? 'hant'
        : 'hans'}-en.jsonl.gz';

/// The fields of Unihan's files the dictionaries are made of.
const _wanted = {
  'kDefinition',
  'kMandarin',
  'kTGHZ2013',
  'kXHC1983',
  'kHanyuPinyin',
  'kHangul',
  'kTotalStrokes',
  'kRSUnicode',
  'kSimplifiedVariant',
  'kTraditionalVariant',
  'kTGH',
  'kGradeLevel',
  'kKoreanEducationHanja',
};

/// Unihan's fields of each character ([_wanted] of them), as its files
/// (`Unihan_*.txt`) give them: a code point, a field and its value to a
/// line, tab-separated.
final class Unihan(final Map<String, Map<String, String>> _fields) {
  /// The fields in [lines], all of Unihan's files' lines.
  factory parse(Iterable<String> lines) {
    final fields = <String, Map<String, String>>{};
    for (final line in lines) {
      if (line.startsWith('#') || !line.startsWith('U+')) {
        continue;
      }
      final [code, field, value] = switch (line.split('\t')) {
        final parts when parts.length == 3 => parts,
        _ => const ['', '', ''],
      };
      if (!_wanted.contains(field)) {
        continue;
      }
      final character = _character(code);
      if (character != null) {
        (fields[character] ??= {})[field] = value;
      }
    }
    return Unihan(fields);
  }

  /// The version of Unicode a file of Unihan's ([lines]) is of
  /// (`# Unicode Version 18.0.0` → `18.0.0`), or ''.
  static String versionOf(Iterable<String> lines) {
    for (final line in lines.take(20)) {
      if (RegExp(r'^# Unicode Version (\S+)').firstMatch(line)
          case final match?) {
        return match[1]!;
      }
    }
    return '';
  }

  /// Unihan's files in [zip] (`Unihan.zip`, as unicode.org publishes it),
  /// and the version of Unicode they are of.
  static ({Unihan unihan, String version}) ofZip(List<int> zip) {
    final files = [
      for (final file in ZipDecoder().decodeBytes(zip).files)
        if (file.isFile &&
            file.name.startsWith('Unihan_') &&
            file.name.endsWith('.txt'))
          file,
    ];
    Iterable<String> linesOf(ArchiveFile file) =>
        const LineSplitter().convert(utf8.decode(file.content));
    Iterable<String> lines() sync* {
      for (final file in files) {
        yield* linesOf(file);
      }
    }

    return (
      unihan: Unihan.parse(lines()),
      version: files.isEmpty ? '' : versionOf(linesOf(files.first)),
    );
  }

  /// Every character Unihan says something of here.
  Iterable<String> get characters => _fields.keys;

  /// Whether [character] has a value of [field].
  bool has(String character, String field) =>
      _fields[character]?.containsKey(field) ?? false;

  String? _of(String character, String field) => _fields[character]?[field];
}

/// `U+6C34` as the character 水; null for no code point.
String? _character(String code) {
  final value = int.tryParse(code.substring(2), radix: 16);
  return value == null ? null : String.fromCharCode(value);
}

/// The characters a variant field names (`U+8AAA U+8AAC`, in
/// `kTraditionalVariant`), each as written.
List<String> _variants(String? value) => [
  if (value != null)
    for (final code in value.split(' '))
      if (code.startsWith('U+')) ?_character(code.split('<').first),
];

/// Unihan's English definition ([definition]) as meanings: one for each
/// part between semicolons and commas outside brackets (`water, liquid`;
/// `(same as 丘) hillock or mound` stays one).
List<String> _meanings(String? definition) {
  if (definition == null) {
    return const [];
  }
  final meanings = <String>[];
  final current = StringBuffer();
  var depth = 0;
  for (final char in definition.split('')) {
    if (char == '(' || char == '[') {
      depth++;
    } else if ((char == ')' || char == ']') && depth > 0) {
      depth--;
    }
    if (depth == 0 && (char == ',' || char == ';')) {
      meanings.add(current.toString().trim());
      current.clear();
    } else {
      current.write(char);
    }
  }
  meanings.add(current.toString().trim());
  return [
    for (final meaning in meanings)
      if (meaning.isNotEmpty) meaning,
  ];
}

/// The readings a reading field's value gives (`131.140:háng 408.120:xíng`,
/// `20811.060:háng,xìng`, `1424.050*:háng`): every reading after a colon.
Iterable<String> _readingsOf(String? value) sync* {
  if (value == null) {
    return;
  }
  for (final part in value.split(' ')) {
    final readings = part.contains(':') ? part.split(':').last : part;
    yield* readings.split(',').where((reading) => reading.isNotEmpty);
  }
}

/// [character]'s readings in Mandarin, the usual one first: in simplified
/// characters the mainland's (`kMandarin`'s first), in [traditional] ones
/// Taiwan's (its last), then those the dictionaries of the standard
/// characters (2013), of modern Chinese (1983) and the Hanyu Da Zidian
/// give.
List<String> _pinyin(
  Unihan unihan,
  String character, {
  required bool traditional,
}) {
  final usual = unihan._of(character, 'kMandarin')?.split(' ') ?? const [];
  return {
    ...traditional ? usual.reversed : usual,
    ..._readingsOf(unihan._of(character, 'kTGHZ2013')),
    ..._readingsOf(unihan._of(character, 'kXHC1983')),
    ..._readingsOf(unihan._of(character, 'kHanyuPinyin')),
  }.toList();
}

/// [character]'s stroke count in its simplified or [traditional] form,
/// which `kTotalStrokes` gives first and last where they differ.
int? _strokes(Unihan unihan, String character, {bool traditional = false}) {
  final counts = unihan._of(character, 'kTotalStrokes')?.split(' ') ?? const [];
  return counts.isEmpty
      ? null
      : int.tryParse(traditional ? counts.last : counts.first);
}

/// The Kangxi radical (1 to 214) [character] is filed under:
/// `kRSUnicode`'s first, `149'.7` (the simplified form of radical 149) as
/// 149.
int? _radical(Unihan unihan, String character) {
  final value = unihan._of(character, 'kRSUnicode')?.split(' ').first;
  final radical = int.tryParse(
    value?.split('.').first.replaceAll("'", '') ?? '',
  );
  return radical != null && radical >= 1 && radical <= 214 ? radical : null;
}

/// A syllable of pinyin with tone marks (`shuǐ`) numbered as typed
/// without them (`shui3`; the neutral tone `5`).
String _numbered(String syllable) {
  for (final (tone, marks) in const [
    (1, 'āēīōūǖ'),
    (2, 'áéíóúǘ'),
    (3, 'ǎěǐǒǔǚ'),
    (4, 'àèìòùǜ'),
  ]) {
    if (syllable.split('').any(marks.contains)) {
      return '${tonelessPinyin(syllable)}$tone';
    }
  }
  return '${tonelessPinyin(syllable)}5';
}

/// The tier of the General Standard Chinese Characters (2013) [character]
/// is in, by its number in the table (`kTGH`, `2013:483`): 1 for the 3,500
/// in common use, 2 for the next 3,000, 3 for the rest.
int? _standardTier(Unihan unihan, String character) {
  final number = int.tryParse(
    unihan._of(character, 'kTGH')?.split(':').last ?? '',
  );
  return switch (number) {
    null => null,
    <= 3500 => 1,
    <= 6500 => 2,
    _ => 3,
  };
}

/// Each Chinese character's place among those the words in use are
/// written with in each script, 的 first (`cedictCharacterPlaces`).
typedef CharacterPlaces = ({
  Map<String, int> simplified,
  Map<String, int> traditional,
});

/// No places known.
const noCharacterPlaces = (
  simplified: <String, int>{},
  traditional: <String, int>{},
);

/// The Chinese characters of simplified writing: the General Standard
/// Chinese Characters (2013, `kTGH`); or those of [traditional] writing:
/// each of them as Taiwan and Hong Kong write it (`kTraditionalVariant`,
/// where it is a form of its own or a word in use writes it so: [places]),
/// the characters of the words in use, and those taught in Hong Kong's
/// primary schools (`kGradeLevel`).
Set<String> chineseCharactersOf(
  Unihan unihan, {
  required bool traditional,
  CharacterPlaces places = noCharacterPlaces,
}) {
  final standard = {
    for (final character in unihan.characters)
      if (unihan.has(character, 'kTGH')) character,
  };
  if (!traditional) {
    return standard;
  }
  return {
    for (final character in standard)
      ...switch (_variants(unihan._of(character, 'kTraditionalVariant'))) {
        final forms when forms.isEmpty => [character],
        final forms => [
          for (final form in forms)
            if (form != character || places.traditional.containsKey(character))
              form,
        ],
      },
    ...places.traditional.keys,
    for (final character in unihan.characters)
      if (unihan.has(character, 'kGradeLevel')) character,
  }..removeWhere(
    (character) =>
        !unihan.has(character, 'kMandarin') &&
        !unihan.has(character, 'kDefinition'),
  );
}

/// Each character's place among those [frequencies] (Chinese words, the
/// most used first) are written with: the place of the most used word
/// with it, 的 first. Simplified characters alone, as wordfreq writes
/// Chinese.
Map<String, int> characterPlaces(WordFrequencies frequencies) {
  final places = <String, int>{};
  for (final (place, word) in frequencies.words.indexed) {
    for (final character in word.split('')) {
      places.putIfAbsent(character, () => place);
    }
  }
  return places;
}

/// Unihan as the lines of a dictionary file of Chinese characters with
/// English meanings, in simplified characters (`zh-Hans`) or [traditional]
/// ones (`zh-Hant`), each a dictionary of its own, as CC-CEDICT's words
/// are: every character's readings in pinyin (the usual first), meanings,
/// stroke count and its other script's forms. Labels pick its HSK level
/// ([hsk], by the simplified character: `hsk:1` … `hsk:7`), the 3,500
/// standard characters in common use (`common`), a grade of Hong Kong's
/// primary schools (`grade:1` … `grade:6`) and its Kangxi radical
/// (`radical:1` … `radical:214`); a traditional character takes the level
/// and `common` of its simplified one only as its usual form (後, not 后,
/// for 后; 了, not 瞭, for 了). Characters rank by HSK level, then by how
/// often the words written with them are used ([places]).
Iterable<String> chineseCharacters(
  Unihan unihan, {
  required bool traditional,
  String sourceVersion = '',
  Map<String, int> hsk = const {},
  CharacterPlaces places = noCharacterPlaces,
  List<Credit> placesCredits = const [],
}) sync* {
  yield headerLine(
    DictionaryHeader(
      source: 'unihan-${traditional ? 'hant' : 'hans'}',
      kind: DictionaryKind.characters,
      sourceVersion: sourceVersion,
      language: traditional ? 'zh-Hant' : 'zh-Hans',
      glossLanguage: 'en',
      license: placesCredits.isEmpty ? 'Unicode-3.0' : 'CC-BY-SA-4.0',
      credits: [unihanCredit, if (hsk.isNotEmpty) hskCredit, ...placesCredits],
    ),
  );
  final scriptPlaces = traditional ? places.traditional : places.simplified;
  // A simplified character's usual traditional form: the one the most used
  // word writes, else one of its own, else itself.
  String usualForm(String simplified) {
    final forms = _variants(unihan._of(simplified, 'kTraditionalVariant'));
    if (forms.isEmpty) {
      return simplified;
    }
    final used = [
      for (final form in forms)
        if (places.traditional[form] case final place?) (form, place),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return used.firstOrNull?.$1 ??
        forms.firstWhere(
          (form) => form != simplified,
          orElse: () => forms.first,
        );
  }

  for (final character in chineseCharactersOf(
    unihan,
    traditional: traditional,
    places: places,
  )) {
    // A traditional character's level and tier are its simplified form's,
    // which the syllabus and the standard write, when it is that one's
    // usual form.
    final simplified = traditional
        ? _variants(unihan._of(character, 'kSimplifiedVariant')).firstOrNull ??
              character
        : character;
    final usual = !traditional || usualForm(simplified) == character;
    final otherScript = _variants(
      unihan._of(
        character,
        traditional ? 'kSimplifiedVariant' : 'kTraditionalVariant',
      ),
    ).where((form) => form != character).toList();
    final pinyin = _pinyin(unihan, character, traditional: traditional);
    final meanings = _meanings(unihan._of(character, 'kDefinition'));
    if (pinyin.isEmpty && meanings.isEmpty) {
      continue;
    }
    final level = usual ? hsk[simplified] : null;
    final place = scriptPlaces[character];
    final tier = usual ? _standardTier(unihan, simplified) : null;
    final grade = traditional
        ? int.tryParse(unihan._of(character, 'kGradeLevel') ?? '')
        : null;
    final radical = _radical(unihan, character);
    final strokes = _strokes(unihan, character, traditional: traditional);
    yield entryLine(
      DictionaryEntry(
        id: character,
        headword: character,
        reading: null,
        labels: [
          if (level != null) 'hsk:$level',
          if (tier == 1) 'common',
          if (grade != null && grade >= 1 && grade <= 6) 'grade:$grade',
          if (radical != null) 'radical:$radical',
        ],
        rank: switch (level) {
          final level? => level * 10000 + (place ?? 9999).clamp(0, 9999),
          null =>
            100000 + (tier ?? 4) * 100000 + (place ?? 99999).clamp(0, 99999),
        },
        keys: {
          character,
          for (final reading in pinyin) ...[
            reading.toLowerCase(),
            tonelessPinyin(reading),
            _numbered(reading.toLowerCase()),
          ],
          for (final meaning in meanings) ...glossKeys(meaning),
        }.toList(),
        // Written in the other script, it is still this character.
        looseKeys: otherScript,
        entry: {
          'meanings': meanings,
          'pinyin': pinyin,
          'strokes': ?strokes,
          if (otherScript.isNotEmpty)
            traditional ? 'simplified' : 'traditional': otherScript,
          'hsk': ?level,
          'frequency': ?place,
        },
      ),
    );
  }
}

/// A Hanja's readings as Korean dictionaries give them, its meaning in
/// native Korean (훈, hun) and its sound (음, eum): `물 수` for 水.
typedef Eumhun = ({String hun, String eum});

/// The Hanja Korean writes ([unihan]'s characters with a Korean reading,
/// `kHangul`) as the lines of a dictionary file with English meanings:
/// each with its sounds (음, the reading taught in schools first), its
/// native meanings and sounds together as [eumhun] gives them (Wiktionary,
/// `물 수`), meanings and stroke count. Labels pick the 1,800 Hanja taught
/// in schools (`education`) and a character's Kangxi radical; those rank
/// first, then the rest by stroke count.
Iterable<String> koreanHanja(
  Unihan unihan, {
  String sourceVersion = '',
  Map<String, List<Eumhun>> eumhun = const {},
}) sync* {
  yield headerLine(
    DictionaryHeader(
      source: 'unihan-ko',
      kind: DictionaryKind.characters,
      sourceVersion: sourceVersion,
      language: 'ko',
      glossLanguage: 'en',
      license: eumhun.isEmpty ? 'Unicode-3.0' : 'CC-BY-SA-4.0',
      credits: [
        unihanCredit,
        // The Hanja's native readings are Wiktionary's.
        if (eumhun.isNotEmpty) ...wiktionaryCredits,
        alphabetCredit,
      ],
    ),
  );
  for (final character in unihan.characters) {
    final value = unihan._of(character, 'kHangul');
    if (value == null) {
      continue;
    }
    // `항:0N 행:0E`: the reading, then where it comes from; `E` marks the
    // reading taught with the 1,800 Hanja of education, first.
    final readings = [
      for (final reading in value.split(' '))
        (reading.split(':').first, reading.contains('E')),
    ];
    final eum = {
      for (final (reading, taught) in readings)
        if (taught) reading,
      for (final (reading, _) in readings) reading,
    }.toList();
    final native = eumhun[character] ?? const [];
    final meanings = _meanings(unihan._of(character, 'kDefinition'));
    if (meanings.isEmpty && native.isEmpty) {
      continue;
    }
    final taught = unihan.has(character, 'kKoreanEducationHanja');
    final radical = _radical(unihan, character);
    final strokes = _strokes(unihan, character, traditional: true);
    yield entryLine(
      DictionaryEntry(
        id: character,
        headword: character,
        reading: null,
        labels: [
          if (taught) 'education',
          if (radical != null) 'radical:$radical',
        ],
        rank: (taught ? 0 : 100000) + (strokes ?? 99) * 1000,
        keys: {
          character,
          ...eum,
          for (final (:hun, :eum) in native) ...[hun, '$hun $eum'],
          for (final meaning in meanings) ...glossKeys(meaning),
        }.toList(),
        entry: {
          'meanings': meanings,
          'eum': eum,
          if (native.isNotEmpty)
            'hun': [for (final (:hun, eum: _) in native) hun],
          if (native.isNotEmpty)
            'eumhun': [for (final (:hun, :eum) in native) '$hun $eum'],
          'strokes': ?strokes,
        },
      ),
    );
  }
  for (final letter in hangulEntries()) {
    yield entryLine(letter);
  }
}

/// Unihan's files in [zip] (`Unihan.zip`) as gzipped dictionary files in
/// [into], for those of [languages] it serves: Chinese characters in both
/// scripts for Chinese (`zh`, `zh-Hans`, …), with the HSK levels of
/// characters in the curator's [data] folder and their places in the
/// words of CC-CEDICT ([cedict], its text) as the word frequencies there
/// rank them; Korean Hanja for `ko`, with [eumhun]. Returns the files
/// written.
Future<List<File>> unihanDictionaries(
  List<int> zip, {
  required Directory into,
  required Set<String> languages,
  required Directory data,
  String? cedict,
  Map<String, List<Eumhun>> eumhun = const {},
}) async {
  bool primary(String language) =>
      languages.any((tag) => tag.split('-').first.toLowerCase() == language);
  if (!primary('zh') && !primary('ko')) {
    return const [];
  }
  final (:unihan, :version) = Unihan.ofZip(zip);
  final hsk = primary('zh') && hskCharactersFile(data).existsSync()
      ? await readHskCharacters(hskCharactersFile(data))
      : const <String, int>{};
  final frequencies = File('${data.path}/wordfreq/small_zh.msgpack.gz');
  final words = primary('zh') && frequencies.existsSync()
      ? await WordFrequencies.read(frequencies)
      : null;
  // Without CC-CEDICT, the simplified characters' places alone.
  final CharacterPlaces places = switch ((words, cedict)) {
    (final words?, final cedict?) => cedictCharacterPlaces(cedict, words),
    (final words?, null) => (
      simplified: characterPlaces(words),
      traditional: const {},
    ),
    _ => noCharacterPlaces,
  };
  final placesCredits = [
    if (cedict != null && words != null) cedictCredit,
    if (words != null) ...wordfreqCredits,
  ];
  Future<File> write(String name, Iterable<String> lines) async {
    final file = File('${into.path}/$name');
    await Stream.fromIterable(lines)
        .transform(utf8.encoder)
        .transform(gzip.encoder)
        .pipe(file.openWrite());
    return file;
  }

  return [
    if (primary('zh'))
      for (final traditional in [false, true])
        await write(
          unihanFileName(traditional: traditional),
          chineseCharacters(
            unihan,
            traditional: traditional,
            sourceVersion: version,
            hsk: hsk,
            places: places,
            placesCredits: placesCredits,
          ),
        ),
    if (primary('ko'))
      await write(
        unihanFileName(korean: true),
        koreanHanja(unihan, sourceVersion: version, eumhun: eumhun),
      ),
  ];
}
