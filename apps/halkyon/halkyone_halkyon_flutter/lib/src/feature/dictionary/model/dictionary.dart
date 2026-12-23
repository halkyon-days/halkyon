import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby_marks.dart';

/// Who made what a dictionary is drawn from, under which licence.
typedef DictionaryCredit = ({
  String name,
  String by,
  String license,
  String url,
});

/// What a dictionary holds.
enum DictionaryKind() {
  /// Words (JMdict).
  words,

  /// The characters words are written in (KANJIDIC2, with the kana).
  characters,
}

/// A dictionary the instance holds: words or characters ([kind]) of
/// [language] with meanings in [glossLanguage] (BCP 47 tags), from [source]
/// at [sourceVersion].
final class const Dictionary({
  required final String source,
  required final String sourceVersion,
  required final DictionaryKind kind,
  required final String language,
  required final String glossLanguage,
  required final String license,
  required final List<DictionaryCredit> credits,
  required final int entryCount,
}) with Equatable {
  @override
  List<Object?> get props => [
    source,
    sourceVersion,
    kind,
    language,
    glossLanguage,
    license,
    credits,
    entryCount,
  ];
}

/// A sentence using a word, in the word's language, with the word in the
/// form it takes there (`食べて`, `isst`), its translation into the
/// dictionary's meaning language, and the readings over it Tatoeba
/// transcribed (furigana, pinyin; decided 9 Nov 2026), from where to where
/// each goes, which no one reviewed where `rubyUnreviewed` says so.
typedef WordExample = ({
  String form,
  String sentence,
  String? translation,
  List<ExampleRuby> ruby,
  bool rubyUnreviewed,
});

/// A reading over a sentence: from its start to its end (UTF-16 code units),
/// and what it reads.
typedef ExampleRuby = ({int start, int end, String reading});

/// A form of a word shown beside it: its [text], and what it is
/// (Wiktionary's [tags]: `genitive`, `plural`, `past`).
final class const WordInflection(final String text, final List<String> tags)
    with Equatable {
  @override
  List<Object?> get props => [text, tags];
}

/// An entry of a dictionary as the app shows it and turns it into a card:
/// a word, or a character.
sealed class const DictionaryItem() with Equatable {
  /// The dictionary entry it is, for good: a card keeps it.
  DictionaryRef get ref;

  /// The word, or the character.
  String get headword;

  /// What it can be picked by: `common`, `jlpt:n5`, `grade:1`, …
  List<String> get labels;

  /// The version of the entry, as the instance gives it: a card keeps it,
  /// and another one later means the source corrected the entry. Null from
  /// an instance older than versions.
  String? get version;

  /// It as a card of its kind.
  CardContent get card;

  /// [base], a card as it took this entry before, with what the entry says
  /// now in place of what it said then; the rest of the card as it was.
  CardContent updated(CardContent base);

  /// The tags a card made from it gets, wherever it is made.
  List<String> get tagNames;

  /// Its HSK level, 1 to 6, and 7 for 7 to 9; null when it has none.
  int? get hsk => [
    for (final label in labels)
      if (RegExp(r'^hsk:([1-7])$').firstMatch(label) case final match?)
        int.parse(match[1]!),
  ].firstOrNull;

  /// Its level in KRDict, Korean's learners' dictionary: 1 for beginners
  /// (초급), 2 intermediate (중급), 3 advanced (고급); null when it has none.
  int? get koreanLevel => [
    for (final label in labels)
      if (koreanLevelLabels.indexOf(label) case final index when index >= 0)
        index + 1,
  ].firstOrNull;

  /// Its JLPT level, 5 for N5 to 1 for N1; null when it has none.
  int? get jlpt => [
    for (final label in labels)
      if (RegExp(r'^jlpt:n([1-5])$').firstMatch(label) case final match?)
        int.parse(match[1]!),
  ].firstOrNull;
}

/// A word of a dictionary: what it shows and turns into a card.
final class const DictionaryWord({
  @override required final DictionaryRef ref,
  @override required final String headword,

  /// How it is read; null when the headword is its own reading.
  required final String? reading,

  /// `common`, `jlpt:n5`, …
  @override required final List<String> labels,
  required final List<VocabularySense> senses,

  /// Sentences using it, its first meaning's first.
  final List<WordExample> examples = const [],
  @override final String? version,

  /// Its part of speech as Wiktionary names it for the whole entry, in
  /// full (`noun`, `adverb`); null for JMdict's, whose senses have theirs.
  final String? partOfSpeech,

  /// A noun's genders (`m`, `f`, `n`), German's and Greek's.
  final List<String> genders = const [],

  /// The forms shown beside it: a noun's genitive and plural, a verb's
  /// principal parts.
  final List<WordInflection> inflections = const [],

  /// How it sounds, in IPA.
  final String? ipa,

  /// It in Latin letters, for a language written otherwise (Greek).
  final String? romanization,

  /// A Korean word's Hanja, the characters it is written in from Chinese.
  final List<String> hanja = const [],

  /// Its language, as its dictionary's (`ja`, `de`).
  final String language = 'ja',
}) extends DictionaryItem {
  /// The word from its [entry] as the dictionary file holds it (JSON), of
  /// [language] with meanings in [glossLanguage]: JMdict's, or
  /// Wiktionary's (an entry naming its part of speech for the whole of it,
  /// with genders, inflections and IPA beside its senses).
  factory fromEntry({
    required DictionaryRef ref,
    required String headword,
    required String? reading,
    required List<String> labels,
    required String entry,
    String? version,
    String language = 'ja',
    String glossLanguage = 'en',
  }) {
    final json = jsonDecode(entry);
    final fields = json is Map<String, Object?>
        ? json
        : const <String, Object?>{};
    final senses = fields['senses'];
    List<String> strings(Object? value) => [
      if (value is List)
        for (final item in value) item.toString(),
    ];
    final partOfSpeech = switch (fields['pos']) {
      final String pos => _partsOfSpeech[pos] ?? pos,
      _ => null,
    };
    return DictionaryWord(
      ref: ref,
      headword: headword,
      reading: reading,
      labels: labels,
      version: version,
      language: language,
      partOfSpeech: partOfSpeech,
      genders: strings(fields['genders']),
      inflections: [
        if (fields['inflections'] case final List<Object?> forms)
          for (final form in forms.whereType<Map<String, Object?>>())
            if (form['text'] case final String text)
              WordInflection(text, strings(form['tags'])),
      ],
      ipa: fields['ipa'] as String?,
      romanization: fields['romanization'] as String?,
      hanja: strings(fields['hanja']),
      senses: [
        if (senses is List)
          for (final (index, sense)
              in senses.whereType<Map<String, Object?>>().indexed)
            VocabularySense(
              glosses: strings(sense['glosses']),
              label: switch (strings(sense['info'])) {
                // Wiktionary's English meaning a translation is of.
                final info when partOfSpeech != null && info.isNotEmpty =>
                  info.join('; '),
                _ => null,
              },
              // Wiktionary names the part of speech once, for every sense;
              // the first carries it, as JMdict's senses carry theirs.
              pos: partOfSpeech == null
                  ? strings(sense['pos'])
                  : [if (index == 0) partOfSpeech],
              misc: partOfSpeech == null
                  ? strings(sense['misc'])
                  : strings(sense['tags']),
              field: strings(sense['field']),
              dialect: strings(sense['dialect']),
            ),
      ],
      examples: [
        if (senses is List)
          for (final sense in senses.whereType<Map<String, Object?>>())
            if (sense['examples'] case final List<Object?> examples)
              for (final example in examples.whereType<Map<String, Object?>>())
                if (example case {'text': final String form}
                    when example[language] is String)
                  (
                    form: form,
                    sentence: example[language]! as String,
                    translation:
                        (example[glossLanguage] ?? example['en']) as String?,
                    ruby: _rubyOf(
                      example['ruby'],
                      (example[language]! as String).length,
                    ),
                    rubyUnreviewed: example['rubyUnreviewed'] == true,
                  ),
      ],
    );
  }

  /// The article a card puts before a noun of one gender, in German and
  /// Greek (`das Haus`, `το σπίτι`); null otherwise.
  String? get article => switch ((language.split('-').first, genders)) {
    ('de', ['m']) => 'der',
    ('de', ['f']) => 'die',
    ('de', ['n']) => 'das',
    ('el', ['m']) => 'ο',
    ('el', ['f']) => 'η',
    ('el', ['n']) => 'το',
    _ => null,
  };

  /// What a card studies: the headword, a noun with its article.
  String get front => switch (article) {
    final article? when partOfSpeech == 'noun' => '$article $headword',
    _ => headword,
  };

  /// How many of its [examples] a card made from it takes as hints.
  static const examplesOnCard = 3;

  /// The tags a card made from it gets, wherever it is made: its JLPT level
  /// (`JLPT-N5`) and its word class by its first sense (JMdict's codes,
  /// grouped: `Verb`, `Noun`, …; Wiktionary's part of speech), in English as
  /// the dictionary's codes are, so a level or a class can be studied alone.
  @override
  List<String> get tagNames => [
    if (jlpt case final level?) 'JLPT-N$level',
    if (hsk case final level?) hskTagName(level),
    if (koreanLevel case final level?) koreanLevelTagName(level),
    if (partOfSpeech case final pos?)
      ?_wiktionaryClasses[pos]
    else ...{
      for (final code in senses.firstOrNull?.pos ?? const <String>[])
        ?_wordClass(code),
    },
  ];

  /// The word as a vocabulary card: its headword on the front, its reading
  /// (none for a word written in kana) and senses, its first [examplesOnCard]
  /// sentences as hints ([exampleHints]), and where it came from.
  @override
  CardContent get card => CardContent(
    type: CardType.vocabulary,
    front: RichContent.plain(front),
    back: RichContent.empty(),
    reading: reading ?? '',
    senses: senses,
    hints: exampleHints,
    entry: ref,
    entryVersion: version,
  ).normalized;

  /// [base] with this word's headword, reading and senses; its hints, even
  /// those its sentences gave, stay as they are.
  @override
  CardContent updated(CardContent base) => base
      .copyWith(
        front: RichContent.plain(front),
        reading: reading ?? '',
        senses: senses,
        entry: ref,
        entryVersion: version,
      )
      .normalized;

  /// Its first [examplesOnCard] sentences as a card's hints: each the
  /// Japanese, the word in it in bold, and below it the English.
  List<RichContent> get exampleHints => [
    for (final example in examples.take(examplesOnCard)) _hint(example),
  ];

  @override
  List<Object?> get props => [
    ref,
    headword,
    reading,
    labels,
    senses,
    examples,
    version,
    partOfSpeech,
    genders,
    inflections,
    ipa,
    romanization,
    hanja,
    language,
  ];
}

/// Wiktionary's parts of speech, in full as a word's grammar shows them:
/// its own short names (`adj`, `adv`) would read as JMdict's codes.
const _partsOfSpeech = {
  'adj': 'adjective',
  'adv': 'adverb',
  'pron': 'pronoun',
  'prep': 'preposition',
  'postp': 'postposition',
  'conj': 'conjunction',
  'det': 'determiner',
  'num': 'numeral',
  'intj': 'interjection',
  'prep_phrase': 'phrase',
  'abbrev': 'abbreviation',
  'contraction': 'contraction',
};

/// The word class a card gets as its tag, by Wiktionary's part of speech
/// in full.
const _wiktionaryClasses = {
  'noun': 'Noun',
  'verb': 'Verb',
  'adjective': 'Adjective',
  'adverb': 'Adverb',
  'pronoun': 'Pronoun',
  'preposition': 'Preposition',
  'postposition': 'Preposition',
  'conjunction': 'Conjunction',
  'determiner': 'Determiner',
  'article': 'Article',
  'numeral': 'Numeral',
  'interjection': 'Interjection',
  'particle': 'Particle',
  'phrase': 'Expression',
};

/// A character of a dictionary of characters: a kanji with its meanings,
/// readings, school grade, stroke count and frequency, or a kana with its
/// romaji; a Chinese character with its pinyin and HSK level; a Hanja with
/// its Korean sounds and native readings; a letter of Hangul or of the
/// Greek alphabet with its sound and name.
final class const DictionaryCharacter({
  @override required final DictionaryRef ref,

  /// The character (a Greek letter with its capital, `Α α`).
  @override required final String headword,

  /// `jlpt:n5`, `hsk:1`, `grade:1`, `grade:secondary`, `education`,
  /// `hiragana`, `katakana`, `hangul`, `greek`, `radical:85`.
  @override required final List<String> labels,
  final List<String> meanings = const [],

  /// Its readings borrowed from Chinese, as its language writes them: a
  /// kanji's on readings (katakana), a Hanja's sounds (음, Hangul), a Chinese
  /// character's pinyin.
  final List<String> onReadings = const [],

  /// Its native readings: a kanji's kun readings (hiragana, the okurigana
  /// after a dot), a Hanja's native meanings (훈, `물` for 水).
  final List<String> kunReadings = const [],

  /// A letter's sound (a kana's romaji, `g, k` for ㄱ, `v` for β); null for
  /// a character of meaning.
  final String? romaji,

  /// A letter's name (`기역`, `βήτα (beta)`).
  final String? name,

  /// The school grade it is taught in: 1 to 6, 8 for secondary school
  /// (Japan's; for traditional Chinese, Hong Kong's primary schools').
  final int? grade,
  final int? strokes,

  /// Its place among the 2,500 most used in newspapers.
  final int? frequency,
  @override final String? version,

  /// Its language, as its dictionary's (`ja`, `zh-Hans`, `ko`, `el`).
  final String language = 'ja',
}) extends DictionaryItem {
  /// The character from its [entry] as the dictionary file holds it (JSON):
  /// KANJIDIC2's kanji and kana, or Unihan's Chinese characters (`pinyin`)
  /// and Hanja (`eum`, `hun`), or a letter of Hangul or Greek.
  factory fromEntry({
    required DictionaryRef ref,
    required String headword,
    required List<String> labels,
    required String entry,
    String? version,
    String language = 'ja',
  }) {
    final json = jsonDecode(entry);
    final fields = json is Map<String, Object?>
        ? json
        : const <String, Object?>{};
    List<String> strings(Object? value) => [
      if (value is List)
        for (final item in value) item.toString(),
    ];
    int? number(Object? value) => value is int ? value : null;
    final name = fields['name'] as String?;
    final englishName = fields['englishName'] as String?;
    return DictionaryCharacter(
      ref: ref,
      headword: headword,
      labels: labels,
      meanings: strings(fields['meanings']),
      onReadings: [
        ...strings(fields['on']),
        ...strings(fields['pinyin']),
        ...strings(fields['eum']),
      ],
      kunReadings: [...strings(fields['kun']), ...strings(fields['hun'])],
      romaji: fields['romaji'] as String?,
      name: switch ((name, englishName)) {
        (final name?, final english?) => '$name ($english)',
        (final name, _) => name,
      },
      // Hong Kong's grades come as labels alone.
      grade:
          number(fields['grade']) ??
          [
            for (final label in labels)
              if (RegExp(r'^grade:([1-6])$').firstMatch(label)
                  case final match?)
                int.parse(match[1]!),
          ].firstOrNull,
      strokes: number(fields['strokes']),
      frequency: number(fields['frequency']),
      version: version,
      language: language,
    );
  }

  /// Whether it is a letter (a kana, a jamo, a Greek letter), read as its
  /// [romaji].
  bool get isKana => romaji != null;

  /// Whether it is one of the 1,800 Hanja Korea's schools teach.
  bool get isEducationHanja => labels.contains('education');

  /// What it means: a letter its sound and name.
  List<String> get meaningsShown => [?romaji, ?name, ...meanings];

  /// The tags a card made from it gets: its level (`JLPT-N5`, `HSK-1`), its
  /// school grade (`Grade 1`, `Secondary school`), Korea's Hanja of
  /// education, or its script (`Hiragana`, `Katakana`, `Hangul`, `Greek`),
  /// in English as a word's are.
  @override
  List<String> get tagNames => [
    if (jlpt case final level?) 'JLPT-N$level',
    if (hsk case final level?) hskTagName(level),
    if (grade case final grade? when grade >= 1 && grade <= 6) 'Grade $grade',
    if (grade == 8) _secondarySchool,
    if (isEducationHanja) _educationHanja,
    for (final (label, tag) in _scriptTags)
      if (labels.contains(label)) tag,
  ];

  /// The character as a character card: its meanings (a letter's sound and
  /// name) and readings, and where it came from.
  @override
  CardContent get card => CardContent(
    type: CardType.character,
    front: RichContent.plain(headword),
    back: RichContent.empty(),
    meanings: meaningsShown,
    onReadings: onReadings,
    kunReadings: kunReadings,
    entry: ref,
    entryVersion: version,
  ).normalized;

  /// [base] with this character's meanings and readings.
  @override
  CardContent updated(CardContent base) => base
      .copyWith(
        front: RichContent.plain(headword),
        meanings: meaningsShown,
        onReadings: onReadings,
        kunReadings: kunReadings,
        entry: ref,
        entryVersion: version,
      )
      .normalized;

  @override
  List<Object?> get props => [
    ref,
    headword,
    labels,
    meanings,
    onReadings,
    kunReadings,
    romaji,
    name,
    grade,
    strokes,
    frequency,
    version,
    language,
  ];
}

/// The scripts a letter's label names, with the tag a card of it gets.
const _scriptTags = [
  ('hiragana', 'Hiragana'),
  ('katakana', 'Katakana'),
  ('hangul', 'Hangul'),
  ('greek', 'Greek alphabet'),
];

const _educationHanja = 'Education Hanja';

const _secondarySchool = 'Secondary school';

/// The readings of an example as a dictionary file gives them
/// (`[start, end, reading]` each), those that fit a sentence [length] long
/// and come one after another without overlapping.
List<ExampleRuby> _rubyOf(Object? ruby, int length) {
  final read = <ExampleRuby>[];
  for (final item in ruby is List ? ruby : const []) {
    if (item case [final int start, final int end, final String reading]
        when start >= (read.lastOrNull?.end ?? 0) &&
            end > start &&
            end <= length &&
            reading.isNotEmpty) {
      read.add((start: start, end: end, reading: reading));
    }
  }
  return read;
}

/// [example] as a hint: the sentence, the word in it in bold and the
/// readings over it, and its English on a line below; a sentence whose
/// readings no one reviewed says so in its data ([rubyUnreviewedKey]).
RichContent _hint(WordExample example) {
  final (
    :form,
    sentence: japanese,
    translation: english,
    :ruby,
    :rubyUnreviewed,
  ) = example;
  final at = form.isEmpty ? -1 : japanese.indexOf(form);
  // Cut where the word or a reading starts or ends; each piece bold within
  // the word, with the reading it lies under.
  final cuts = {
    0,
    japanese.length,
    if (at >= 0) ...[at, at + form.length],
    for (final (:start, :end, reading: _) in ruby) ...[start, end],
  }.toList()..sort();
  final delta = <Map<String, Object?>>[];
  for (var i = 0; i + 1 < cuts.length; i++) {
    final (from, to) = (cuts[i], cuts[i + 1]);
    final reading = ruby
        .where((each) => each.start <= from && to <= each.end)
        .firstOrNull
        ?.reading;
    final attributes = {
      if (at >= 0 && at <= from && to <= at + form.length) 'bold': true,
      rubyKey: ?reading,
    };
    final text = japanese.substring(from, to);
    if (delta.lastOrNull case final last?
        when attributes.isEmpty && last['attributes'] == null) {
      delta.last = {'insert': '${last['insert']}$text'};
    } else {
      delta.add({
        'insert': text,
        if (attributes.isNotEmpty) 'attributes': attributes,
      });
    }
  }
  return RichContent({
    'document': {
      'type': 'page',
      'children': [
        {
          'type': 'paragraph',
          'data': {
            'delta': delta,
            if (rubyUnreviewed && ruby.isNotEmpty) rubyUnreviewedKey: true,
          },
        },
        if (english != null && english.isNotEmpty)
          {
            'type': 'paragraph',
            'data': {
              'delta': [
                {'insert': english},
              ],
            },
          },
      ],
    },
  });
}

/// Whether [name] is a tag a dictionary entry brings, whatever its case: a
/// JLPT level, a word class, a school grade or a script. Looking another
/// entry up for a card replaces these, as they belong to the entry.
bool isDictionaryTagName(String name) =>
    _dictionaryTagNames.contains(canonicalTagName(name));

/// The tag of HSK level [level] (`HSK-1`, `HSK-7-9`).
String hskTagName(int level) => level == 7 ? 'HSK-7-9' : 'HSK-$level';

/// The labels of KRDict's learners' levels, beginners' first.
const koreanLevelLabels = [
  'level:beginner',
  'level:intermediate',
  'level:advanced',
];

/// The tag of KRDict's level [level], 1 to 3, as KRDict names it (`초급`).
String koreanLevelTagName(int level) => const ['초급', '중급', '고급'][level - 1];

final _dictionaryTagNames = {
  for (final name in [
    for (var level = 1; level <= 5; level++) 'JLPT-N$level',
    for (var level = 1; level <= 7; level++) hskTagName(level),
    for (var level = 1; level <= 3; level++) koreanLevelTagName(level),
    for (var grade = 1; grade <= 6; grade++) 'Grade $grade',
    _secondarySchool,
    _educationHanja,
    for (final (_, tag) in _scriptTags) tag,
    'Noun',
    'Pronoun',
    'i-Adjective',
    'na-Adjective',
    'Adverb',
    'Particle',
    'Conjunction',
    'Interjection',
    'Counter',
    'Expression',
    'Verb',
    'Adjective',
    'Preposition',
    'Determiner',
    'Article',
    'Numeral',
  ])
    canonicalTagName(name),
};

/// The word class JMdict's part-of-speech [code] belongs to, as a tag
/// names it; null for codes no class is tagged for.
String? _wordClass(String code) => switch (code) {
  'n' || 'n-adv' || 'n-t' || 'n-pr' => 'Noun',
  'pn' => 'Pronoun',
  'adj-i' || 'adj-ix' => 'i-Adjective',
  'adj-na' => 'na-Adjective',
  'adv' || 'adv-to' => 'Adverb',
  'prt' => 'Particle',
  'conj' => 'Conjunction',
  'int' => 'Interjection',
  'ctr' => 'Counter',
  'exp' => 'Expression',
  _ when code.startsWith('v') && code != 'vi' && code != 'vt' => 'Verb',
  _ => null,
};
