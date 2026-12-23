import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/fold.dart';
import 'package:halkyone_halkyon_curator/src/gloss_keys.dart';
import 'package:halkyone_halkyon_curator/src/sources/unihan.dart';
import 'package:halkyone_halkyon_curator/src/wordfreq.dart';

/// Who wrote Wiktionary, and who made it readable here.
const wiktionaryCredits = [
  Credit(
    name: 'Wiktionary',
    by: 'Wiktionary contributors',
    license: 'CC-BY-SA-4.0',
    url: 'https://en.wiktionary.org/wiki/Wiktionary:Copyrights',
  ),
  Credit(
    name: 'Wiktextract (kaikki.org)',
    by: 'Tatu Ylonen',
    license: 'CC-BY-SA-4.0',
    url: 'https://kaikki.org/dictionary/rawdata.html',
  ),
];

/// The name of the dictionary file of [language]'s words with meanings in
/// [glossLanguage] (`wiktionary-de-en.jsonl.gz`).
String wiktionaryFileName(String language, String glossLanguage) =>
    'wiktionary-$language-$glossLanguage.jsonl.gz';

/// Parts of speech Wiktionary has entries for that are no words of running
/// text, or names: left out.
const _notWords = {
  'name',
  'character',
  'symbol',
  'punct',
  'romanization',
  'prefix',
  'suffix',
  'infix',
  'interfix',
  'circumfix',
  'affix',
  'combining_form',
};

/// Tags of a form that make it no inflection worth showing beside the
/// headword (it may still find the word).
const _notShown = {
  'romanization',
  'auxiliary',
  'counter',
  'hanja',
  'canonical',
  'table-tags',
  'inflection-template',
  'class',
  'diminutive',
  'augmentative',
  'alternative',
  'obsolete',
  'archaic',
  'rare',
  'dialectal',
  'nonstandard',
  'misspelling',
  'error-unrecognized-form',
};

/// Tags of a form that make it no form of the word as written: a
/// romanisation, a note about the inflection table, or the auxiliary verb
/// a verb forms its perfect with (`haben` beside `essen`).
const _notForms = {
  'auxiliary',
  'counter',
  'hanja',
  'romanization',
  'table-tags',
  'inflection-template',
  'class',
};

/// Tags of a sense worth keeping beside its meaning: how and where it is
/// used.
const _senseTags = {
  'colloquial',
  'informal',
  'formal',
  'slang',
  'vulgar',
  'derogatory',
  'offensive',
  'humorous',
  'figuratively',
  'literally',
  'archaic',
  'obsolete',
  'dated',
  'rare',
  'poetic',
  'literary',
  'transitive',
  'intransitive',
  'reflexive',
  'impersonal',
  'countable',
  'uncountable',
  'plural',
  'Austria',
  'Switzerland',
  'Germany',
  'US',
  'UK',
  'Cyprus',
};

/// The gender tags of German and Greek nouns, as an entry keeps them.
const _genders = {'masculine': 'm', 'feminine': 'f', 'neuter': 'n'};

/// How many senses, examples a sense, and inflections an entry keeps.
const _maxSenses = 16;
const _maxExamples = 3;
const _maxInflections = 6;

/// Words with a place in the frequency list below this are `common`.
const commonPlaces = 15000;

/// How many entries of one word take its frequency; later ones rank after
/// the common words.
const commonHomographs = 3;

/// Converts the English Wiktionary as Wiktextract reads it (kaikki.org's
/// raw dump, a JSON object per line) into dictionary files in [into]: for
/// each of [languages] (`de`, `el`), that language's words with
/// Wiktionary's English meanings ([wiktionaryFileName] `wiktionary-de-en`);
/// for each of [translatedInto] (`de`), English words with what the
/// translation tables of their entries give in that language
/// (`wiktionary-en-de`). An entry's inflected forms, and the entries
/// Wiktionary has for them alone ("Häusern: dative plural of Haus"), find
/// it, in a search and in running text, without being entries of their
/// own; names and affixes are left out. [frequencies] by language rank the
/// words, the most used first, and say which are `common`.
///
/// With [korean], it also gathers there what Korean's dictionaries take
/// from Wiktionary beside KRDict's words: each Hanja's readings and each
/// Korean word's forms ([WiktionaryKorean]).
///
/// Reads the dump once, keeping in memory only which forms belong to which
/// word; the entries wait in temporary files until it is read. Returns
/// the files written.
Future<List<File>> wiktionaryDictionaries(
  Stream<String> lines, {
  required Directory into,
  required String sourceVersion,
  Set<String> languages = const {},
  Set<String> translatedInto = const {},
  Map<String, WordFrequencies> frequencies = const {},
  WiktionaryKorean? korean,
}) async {
  final work = await Directory.systemTemp.createTemp('wiktionary');
  try {
    final outputs = {
      for (final language in languages)
        (language, 'en'): _Output(work, language, 'en'),
      for (final gloss in translatedInto)
        ('en', gloss): _Output(work, 'en', gloss),
    };
    // Each language's forms, by the word they are forms of.
    final formsOf = <String, Map<String, Set<String>>>{};
    final wanted = {
      ...languages,
      if (translatedInto.isNotEmpty) 'en',
      if (korean != null) 'ko',
    };
    // A quick look before reading a line as JSON: written with a space
    // after the colon, as kaikki.org writes it, or without.
    final marks = [
      for (final code in wanted) ...[
        '"lang_code": "$code"',
        '"lang_code":"$code"',
      ],
    ];
    await for (final line in lines) {
      if (!marks.any(line.contains)) {
        continue;
      }
      final json = jsonDecode(line);
      if (json is! Map<String, Object?>) {
        continue;
      }
      final language = json['lang_code'];
      if (language is! String || !wanted.contains(language)) {
        continue;
      }
      final word = json['word'];
      final pos = json['pos'];
      if (korean != null &&
          language == 'ko' &&
          word is String &&
          pos is String) {
        korean.add(json, word, pos);
      }
      if (language == 'ko' && pos == 'character') {
        continue;
      }
      if (word is! String || pos is! String || _notWords.contains(pos)) {
        continue;
      }
      final senses = _maps(json['senses']);
      // A contraction (im, of in and dem; don't) is a word of its own,
      // which text writes as it is.
      bool contraction(Map<String, Object?> sense) =>
          _strings(sense['tags']).contains('contraction');
      // Senses saying the word is a form of another ("dative plural of
      // Haus") make it a key of that one.
      for (final sense in senses) {
        if (_strings(sense['tags']).any(_shortForms.contains) ||
            contraction(sense)) {
          continue;
        }
        for (final target in [
          ..._maps(sense['form_of']),
          ..._maps(sense['alt_of']),
        ]) {
          if (target['word'] case final String lemma) {
            (formsOf[language] ??= {}).putIfAbsent(lemma, () => {}).add(word);
          }
        }
      }
      final own = [
        for (final sense in senses)
          if ((contraction(sense) ||
                  _maps(sense['form_of']).isEmpty &&
                      _maps(sense['alt_of']).isEmpty) &&
              _strings(sense['glosses']).isNotEmpty)
            sense,
      ];
      if (outputs[(language, 'en')] case final output? when own.isNotEmpty) {
        output.add(_glossedEntry(json, word, pos, own, language));
      }
      if (language == 'en') {
        for (final gloss in translatedInto) {
          if (_translatedEntry(json, word, pos, gloss) case final entry?) {
            outputs[('en', gloss)]!.add(entry);
          }
        }
      }
    }
    await into.create(recursive: true);
    return [
      for (final output in outputs.values)
        await output.finish(
          into,
          sourceVersion: sourceVersion,
          formsOf: formsOf[output.language] ?? const {},
          frequencies: frequencies[output.language] ?? WordFrequencies.none,
        ),
    ];
  } finally {
    await work.delete(recursive: true);
  }
}

/// What Korean's dictionaries take from Wiktionary beside KRDict's words,
/// which lists only a few of a word's forms and no native readings of
/// Hanja: each Hanja's readings as Korean dictionaries give them, its
/// native meaning and its sound ([hanja]: `물 수` for 水, from Wiktionary's
/// Korean entries of Han characters), and each word's forms ([forms]: the
/// 99 of 가다 its conjugation table gives, to find it in running text).
final class WiktionaryKorean() {
  /// What [json] ([toJson]) keeps.
  factory fromJson(String json) {
    final korean = WiktionaryKorean();
    final map = jsonDecode(json) as Map<String, Object?>;
    for (final MapEntry(key: character, value: readings)
        in (map['hanja']! as Map<String, Object?>).entries) {
      korean.hanja[character] = [
        for (final reading in (readings! as List).cast<String>())
          if (reading.lastIndexOf(' ') case final at when at > 0)
            (hun: reading.substring(0, at), eum: reading.substring(at + 1)),
      ];
    }
    for (final MapEntry(key: word, value: forms)
        in (map['forms']! as Map<String, Object?>).entries) {
      korean.forms[word] = {...(forms! as List).cast<String>()};
    }
    return korean;
  }

  final hanja = <String, List<Eumhun>>{};
  final forms = <String, Set<String>>{};

  /// Takes what [json], a Korean entry of the dump for [word] as [pos],
  /// gives.
  void add(Map<String, Object?> json, String word, String pos) {
    if (pos == 'character') {
      if (_eumhun(json) case final readings when readings.isNotEmpty) {
        (hanja[word] ??= []).addAll(readings);
      }
      return;
    }
    if (_notWords.contains(pos)) {
      return;
    }
    final own = _textKeys(word, pos, 'ko', _maps(json['forms']))
      ..remove(word.toLowerCase());
    if (own.isNotEmpty) {
      (forms[word] ??= {}).addAll(own);
    }
  }

  /// What it holds, as a JSON file keeps it between updates.
  String toJson() => jsonEncode({
    'hanja': {
      for (final MapEntry(key: character, value: readings) in hanja.entries)
        character: [for (final (:hun, :eum) in readings) '$hun $eum'],
    },
    'forms': {
      for (final MapEntry(key: word, value: forms) in forms.entries)
        word: forms.toList(),
    },
  });
}

/// A Korean entry of a Han character's readings, each its native meaning
/// and its sound (`{"form": "물 수", "tags": ["eumhun"]}`).
List<Eumhun> _eumhun(Map<String, Object?> json) => [
  for (final form in _maps(json['forms']))
    if (_strings(form['tags']).contains('eumhun'))
      if (form['form'] case final String reading)
        if (reading.trim().lastIndexOf(' ') case final at when at > 0)
          (
            hun: reading.trim().substring(0, at).trim(),
            eum: reading.trim().substring(at + 1),
          ),
];

/// The entries of one dictionary file, waiting in a temporary file until
/// the dump is read.
final class _Output(
  final Directory _work,
  final String language,
  final String glossLanguage,
) {
  late final _pending = File('${_work.path}/$language-$glossLanguage.jsonl');
  late final _sink = _pending.openWrite();

  void add(Map<String, Object?> entry) => _sink.writeln(jsonEncode(entry));

  /// The dictionary file in [into], each entry with the forms [formsOf]
  /// gives its word among the keys, ranked by [frequencies].
  Future<File> finish(
    Directory into, {
    required String sourceVersion,
    required Map<String, Set<String>> formsOf,
    required WordFrequencies frequencies,
  }) async {
    await _sink.close();
    final file = File(
      '${into.path}/.${wiktionaryFileName(language, glossLanguage)}.part',
    );
    final ids = <String>{};
    // How many entries each word has had so far, in Wiktionary's order.
    final seen = <String, int>{};
    final header = DictionaryHeader(
      source: 'wiktionary-$language',
      sourceVersion: sourceVersion,
      language: language,
      glossLanguage: glossLanguage,
      license: 'CC-BY-SA-4.0',
      credits: [
        ...wiktionaryCredits,
        if (frequencies.length > 0) ...wordfreqCredits,
      ],
    );
    Stream<String> lines() async* {
      yield headerLine(header);
      await for (final line
          in _pending
              .openRead()
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        final pending = jsonDecode(line) as Map<String, Object?>;
        final word = pending['headword']! as String;
        // One id for each entry, even should Wiktionary give two the same.
        var id = pending['id']! as String;
        for (var n = 2; !ids.add(id); n++) {
          id = '${pending['id']}~$n';
        }
        final forms = {
          ...(pending['textKeys']! as List).cast<String>(),
          for (final form in formsOf[word] ?? const <String>{})
            if (!form.contains(' ')) form.toLowerCase(),
        };
        final keys = {...(pending['keys']! as List).cast<String>(), ...forms};
        final loose = {
          for (final key in forms) ...[
            withoutAccents(key),
            ?umlautsWrittenOut(key),
          ],
        }.difference(keys);
        // The word's own frequency; else, half as high, its most used
        // form's. Words in capitals (`ΝΑ`, an acronym; `Η`, a letter) are
        // others than the lower-case words the lists count.
        final capitals =
            word == word.toUpperCase() && word != word.toLowerCase();
        final formPlaces = [
          for (final form in forms) ?frequencies.placeOf(form),
        ];
        final found = capitals
            ? null
            : frequencies.placeOf(word) ??
                  (formPlaces.isEmpty
                      ? null
                      : formPlaces.reduce((a, b) => a < b ? a : b) * 2);
        // A word's frequency is its first entries' (Wiktionary lists the
        // usual meanings first): a syllable of many homographs, as Korean's
        // 이 (tooth, this, two, a name and nine more), would otherwise make
        // every one of them common.
        final occurrence = seen[word] = (seen[word] ?? 0) + 1;
        final place = found == null || occurrence <= commonHomographs
            ? found
            : found + commonPlaces;
        yield entryLine(
          DictionaryEntry(
            id: id,
            headword: word,
            reading: null,
            labels: [if (place != null && place < commonPlaces) 'common'],
            rank: (place ?? 900000) * 16 + _posOrder(pending['pos']),
            keys: keys.toList(),
            looseKeys: loose.toList(),
            textKeys: forms.toList(),
            entry: pending['entry']! as Map<String, Object?>,
          ),
        );
      }
    }

    await lines()
        .transform(utf8.encoder)
        .transform(gzip.encoder)
        .pipe(file.openWrite());
    return await file.rename(
      '${into.path}/${wiktionaryFileName(language, glossLanguage)}',
    );
  }
}

/// Parts of speech in the order an entry of each comes among entries of
/// one word.
int _posOrder(Object? pos) => switch (pos) {
  'noun' => 0,
  'verb' => 1,
  'adj' => 2,
  'adv' => 3,
  'pron' => 4,
  'det' || 'article' => 5,
  'prep' || 'postp' => 6,
  'conj' => 7,
  'num' => 8,
  'particle' => 9,
  'intj' => 10,
  _ => 15,
};

/// A word of [language] with its English meanings ([senses], those that
/// are no form of another word), as the entry waits for its keys.
Map<String, Object?> _glossedEntry(
  Map<String, Object?> json,
  String word,
  String pos,
  List<Map<String, Object?>> senses,
  String language,
) {
  final forms = _maps(json['forms']);
  final genders = {
    for (final sense in senses)
      for (final tag in _strings(sense['tags'])) ?_genders[tag],
  };
  final romanization = [
    for (final form in forms)
      if (_strings(form['tags']).contains('romanization'))
        ?form['form'] as String?,
  ].firstOrNull;
  // A Korean word's Hanja, the characters it is written in from Chinese.
  final hanja = [
    for (final form in forms)
      if (_strings(form['tags']).contains('hanja')) ?form['form'] as String?,
  ];
  final glosses = [for (final sense in senses) _strings(sense['glosses']).last];
  final textKeys = _textKeys(word, pos, language, forms);
  return {
    'id': _idOf(json, word, pos),
    'headword': word,
    'pos': pos,
    'textKeys': textKeys,
    'keys': [
      ...textKeys,
      ?romanization?.toLowerCase(),
      ...hanja,
      for (final gloss in glosses) ..._meaningKeys(gloss),
    ],
    'entry': _withoutEmpty({
      'pos': pos,
      'genders': [
        for (final gender in const ['m', 'f', 'n'])
          if (genders.contains(gender)) gender,
      ],
      'romanization': romanization,
      'hanja': hanja,
      'ipa': _ipaOf(json),
      'inflections': _inflections(word, forms),
      'senses': [
        for (final sense in senses.take(_maxSenses))
          _withoutEmpty({
            'glosses': [_strings(sense['glosses']).last],
            'tags': [
              for (final tag in _strings(sense['tags']))
                if (_senseTags.contains(tag)) tag,
            ],
            'examples': [
              for (final example in _maps(sense['examples']))
                ?_exampleOf(example, language),
            ].take(_maxExamples).toList(),
          }),
      ],
    }),
  };
}

/// An English word with what the translation tables of its entry give in
/// [gloss] (`de`), a sense for each meaning the table names; null without
/// any.
Map<String, Object?>? _translatedEntry(
  Map<String, Object?> json,
  String word,
  String pos,
  String gloss,
) {
  // The meanings in the order the table lists them, each with its words.
  final senses = <String, List<String>>{};
  for (final translation in _maps(json['translations'])) {
    final text = translation['word'];
    if (translation['lang_code'] != gloss ||
        text is! String ||
        text.trim().isEmpty ||
        // Regional varieties (`Alemannic-German`, `Austria`) are tagged
        // with capitals, grammar in lower case.
        _strings(translation['tags'])
            .any((tag) => tag.startsWith(RegExp('[A-Z]')))) {
      continue;
    }
    final words = senses.putIfAbsent(
      translation['sense'] as String? ?? '',
      () => [],
    );
    if (!words.contains(text)) {
      words.add(text);
    }
  }
  if (senses.isEmpty) {
    return null;
  }
  final forms = _maps(json['forms']);
  final textKeys = _textKeys(word, pos, 'en', forms);
  return {
    'id': _idOf(json, word, pos),
    'headword': word,
    'pos': pos,
    'textKeys': textKeys,
    'keys': [
      ...textKeys,
      for (final words in senses.values)
        for (final text in words) ...glossKeys(text, language: gloss),
    ],
    'entry': _withoutEmpty({
      'pos': pos,
      'ipa': _ipaOf(json),
      'inflections': _inflections(word, forms),
      'senses': [
        for (final MapEntry(key: meaning, value: words) in senses.entries.take(
          _maxSenses,
        ))
          _withoutEmpty({
            'glosses': words,
            'info': [if (meaning.isNotEmpty) meaning],
          }),
      ],
    }),
  };
}

/// What a search for a meaning matches in [gloss]: the whole, and each of
/// the meanings it lists (`house, building` gives `house` and `building`
/// too).
Set<String> _meaningKeys(String gloss) => {
  ...glossKeys(gloss),
  for (final part
      in gloss.replaceAll(RegExp(r'\([^)]*\)'), ' ').split(RegExp('[,;]')))
    ...glossKeys(part),
};

/// The id an entry keeps for good: its word and part of speech, and which
/// of the word's etymologies it is where Wiktionary has several.
String _idOf(Map<String, Object?> json, String word, String pos) => [
  word,
  pos,
  // A number, though the dump writes it as text.
  if (json['etymology_number'] case final Object number
      when '$number'.isNotEmpty)
    '$number',
].join('/');

/// What finds the word in running text: itself and every form it takes
/// as one word, lower case.
List<String> _textKeys(
  String word,
  String pos,
  String language,
  List<Map<String, Object?>> forms,
) => {
  word.toLowerCase(),
  for (final form in forms)
    if (form['form'] case final String text
        when !text.contains(' ') &&
            text.isNotEmpty &&
            !_strings(form['tags']).any(_notForms.contains) &&
            // Wiktextract's notes on what it couldn't read.
            !_strings(form['tags']).any((tag) => tag.startsWith('error')) &&
            !_strings(form['tags']).any(_unusual.contains) &&
            // Greek's tables give the article a cell of its own (`ο`,
            // `του` beside `βάτος`): no form of the noun.
            (_articleWords.contains(pos) ||
                !(_articles[language] ?? const {}).contains(
                  text.toLowerCase(),
                )))
      text.toLowerCase(),
}.toList();

/// Tags of a form too rare to find the word by in running text, where it
/// may be another, common word (`the`, an obsolete spelling of `thee`).
const _unusual = {
  'obsolete',
  'archaic',
  'rare',
  'dialectal',
  'nonstandard',
  'misspelling',
  'abbreviation',
};

/// Parts of speech whose forms may be articles.
const _articleWords = {'article', 'det', 'pron'};

/// The articles of each language, which inflection tables may list as
/// cells of their own.
const _articles = {
  'de': {
    'der',
    'die',
    'das',
    'des',
    'dem',
    'den',
    'ein',
    'eine',
    'einer',
    'eines',
    'einem',
    'einen',
  },
  'el': {
    'ο',
    'η',
    'το',
    'του',
    'της',
    'τον',
    'την',
    'τη',
    'οι',
    'τα',
    'των',
    'τους',
    'τις',
    'ένας',
    'μια',
    'μία',
    'ένα',
    'ενός',
    'μιας',
    'έναν',
  },
  'en': {'the', 'a', 'an'},
};

/// Tags of a sense making its word a short form of another, which finds
/// that word in no text (`TO`, turnover; `h.`, Haus).
const _shortForms = {'abbreviation', 'initialism', 'acronym', 'clipping'};

/// The forms shown beside the headword: those Wiktionary gives on the
/// word's own line (genitive and plural, a verb's principal parts), not
/// the whole table, nor rare or regional ones.
List<Map<String, Object?>> _inflections(
  String word,
  List<Map<String, Object?>> forms,
) => [
  for (final form in forms)
    if (form['source'] == null &&
        form['form'] is String &&
        form['form'] != word &&
        !_strings(form['tags']).any(_notShown.contains))
      {'text': form['form'], 'tags': _strings(form['tags'])},
].take(_maxInflections).toList();

/// The word's pronunciation in IPA, its first.
String? _ipaOf(Map<String, Object?> json) =>
    [for (final sound in _maps(json['sounds'])) ?sound['ipa'] as String?]
        .firstOrNull;

/// A sentence using the word, in [language], with its English, as an
/// entry keeps it: the form the word takes there (`text`, Wiktionary's
/// bold), the sentence under the language's tag, its English under `en`.
/// Null without a translation.
Map<String, Object?>? _exampleOf(
  Map<String, Object?> example,
  String language,
) {
  final text = example['text'];
  final english = example['translation'] ?? example['english'];
  if (text is! String || english is! String || text.isEmpty) {
    return null;
  }
  final bold = switch (example['bold_text_offsets']) {
    [[final int start, final int end], ...]
        when start >= 0 && end <= text.length && start < end =>
      text.substring(start, end),
    _ => '',
  };
  return {'text': bold, language: text, 'en': english};
}

/// [map] without the keys whose value is null or an empty list.
Map<String, Object?> _withoutEmpty(Map<String, Object?> map) => {
  for (final MapEntry(:key, :value) in map.entries)
    if (value != null && !(value is List && value.isEmpty)) key: value,
};

List<Map<String, Object?>> _maps(Object? json) => switch (json) {
  final List<Object?> list => [
    for (final item in list)
      if (item is Map<String, Object?>) item,
  ],
  _ => const [],
};

List<String> _strings(Object? json) => switch (json) {
  final List<Object?> list => [
    for (final item in list)
      if (item is String) item,
  ],
  _ => const [],
};
