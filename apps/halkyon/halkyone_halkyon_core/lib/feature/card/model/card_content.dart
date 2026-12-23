import 'package:equatable/equatable.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';

/// What kind of card it is: how it is edited and studied. A closed set the
/// app knows; what a card is about goes into its tags.
enum CardType() {
  /// A prompt on the front and the answer to recall on the back.
  frontBack,

  /// A question and the answers to choose from, at least one of them
  /// correct; with a map, the region to point at on it.
  multipleChoice,

  /// A word: its expression on the front, its reading and its meanings.
  vocabulary,

  /// Items to sort into targets, each into exactly one.
  matching,

  /// A character: a kanji with its meanings and its on and kun readings,
  /// or a kana with its romaji as its meaning.
  character,
}

/// The parts of a card, which merge separately when devices changed a card
/// differently (ADR 0003, amended 2026-10-01): a part one device changed
/// takes that change, a part changed differently is a conflict.
enum CardField() {
  /// What kind of card it is.
  type,

  /// The prompt: the front, the question, the expression or what to sort.
  front,

  /// The answer of a front/back card.
  back,

  /// The answers of a multiple-choice card.
  answers,

  /// A word's reading.
  reading,

  /// A word's meanings.
  meanings,

  /// The targets and items of a matching card.
  matching,

  /// The map a multiple-choice card is drawn on.
  map,

  /// The page of a PDF the card was made from.
  source,

  /// The passage of a web source the card was made from.
  web,

  /// Hints, shown on asking while studying.
  hints,

  /// The explanation, shown with the answer.
  explanation,

  /// A report that something on the card is wrong.
  report,

  /// A word's senses.
  senses,

  /// The dictionary entry a word was made from.
  entry,

  /// A kanji's on readings, from Chinese.
  onReadings,

  /// A kanji's kun readings, Japanese.
  kunReadings,

  /// The version of the dictionary entry the card took last.
  entryVersion,

  /// Where a copy's card came from.
  published,
}

/// What a report says is wrong with a card.
enum ReportCategory() {
  typo,
  grammar,
  content,
  other,
}

/// A card marked to be fixed: what is wrong, a note on it, and when it was
/// marked. It is studied as before.
final class const CardReport({
  /// What is wrong.
  required final ReportCategory category,

  /// When it was marked, in UTC.
  required final DateTime at,

  /// What needs fixing, in the person's words; empty without.
  final String note = '',
}) with Equatable {
  @override
  List<Object?> get props => [category, at, note];
}

/// One sense of a word: its glosses, a label setting it apart, and its
/// grammar as dictionaries code it (JMdict's, e.g. `v5r` for a godan verb,
/// `uk` for a word usually written in kana).
final class const VocabularySense({
  /// What the word means in this sense, each gloss a translation.
  required final List<String> glosses,

  /// What sets the sense apart, e.g. "(meat)"; null without.
  final String? label,

  /// Its parts of speech.
  final List<String> pos = const [],

  /// Other remarks, e.g. `uk`.
  final List<String> misc = const [],

  /// The fields it belongs to, e.g. `med`.
  final List<String> field = const [],

  /// The dialects it is from, e.g. `ksb`.
  final List<String> dialect = const [],
}) with Equatable {
  /// This sense without blank glosses, its glosses trimmed.
  VocabularySense get trimmed => VocabularySense(
    glosses: [
      for (final gloss in glosses)
        if (gloss.trim().isNotEmpty) gloss.trim(),
    ],
    label: label,
    pos: pos,
    misc: misc,
    field: field,
    dialect: dialect,
  );

  /// Its grammar codes, in the order shown.
  List<String> get tags => [...pos, ...misc, ...field, ...dialect];

  @override
  List<Object?> get props => [glosses, label, pos, misc, field, dialect];
}

/// One answer of a multiple-choice card.
final class const CardAnswer({
  /// The answer.
  required final RichContent content,

  /// Whether it is right.
  final bool correct = false,

  /// On a map, the code of the region it names, e.g. `JP-13`.
  final String? region,
}) with Equatable {
  /// This answer with some fields replaced.
  CardAnswer copyWith({RichContent? content, bool? correct}) => CardAnswer(
    content: content ?? this.content,
    correct: correct ?? this.correct,
    region: region,
  );

  @override
  List<Object?> get props => [content, correct, region];
}

/// An item of a matching card and the target it belongs to.
final class const MatchingItem({
  /// The item.
  required final String text,

  /// The index of its target.
  required final int target,
}) with Equatable {
  @override
  List<Object?> get props => [text, target];
}

/// What a matching card sorts: [items] into [targets].
final class const Matching({
  /// The targets, e.g. categories.
  final List<String> targets = const [],

  /// The items, each belonging to one target.
  final List<MatchingItem> items = const [],
}) with Equatable {
  @override
  List<Object?> get props => [targets, items];
}

/// A dictionary entry for good: the dictionary's source (`jmdict`) and the
/// entry's id in it. A card made from one keeps it to be found again, and not
/// to be added twice; a soft reference, as the dictionary may change.
typedef DictionaryRef = ({String source, String id});

/// What a card holds: its [type] and the fields of that type. Fields of
/// other types stay empty.
final class const CardContent({
  /// The prompt: the front, the question, the expression or what to sort.
  required final RichContent front,

  /// The answer of a front/back card.
  required final RichContent back,

  /// What kind of card it is.
  final CardType type = CardType.frontBack,

  /// The answers of a multiple-choice card.
  final List<CardAnswer> answers = const [],

  /// A word's reading, e.g. たべる; empty for a word written in kana.
  final String reading = '',

  /// A word's meanings, the main one first.
  final List<String> meanings = const [],

  /// The targets and items of a matching card.
  final Matching matching = const Matching(),

  /// The id of the map a multiple-choice card is drawn on: the one its
  /// answer is a region of.
  final String? map,

  /// The page of a PDF the card was made from; kept whatever its type.
  final PdfPageRef? source,

  /// The passage of a web source the card was made from; kept whatever its
  /// type, as the page of a PDF is.
  final WebPassageRef? web,

  /// Hints toward the answer, at most [maxHints]; any type of card.
  final List<RichContent> hints = const [],

  /// What explains the answer, shown with it; null without.
  final RichContent? explanation,

  /// A report that something on the card is wrong; null without.
  final CardReport? report,

  /// A word's senses, from a dictionary; empty for a word of meanings
  /// alone. With senses, its [meanings] are their glosses.
  final List<VocabularySense> senses = const [],

  /// The dictionary entry it was made from; kept whatever its type, as the
  /// page of a PDF is.
  final DictionaryRef? entry,

  /// A kanji's on readings, in katakana as dictionaries write them
  /// (`ショク`).
  final List<String> onReadings = const [],

  /// A kanji's kun readings, in hiragana, the okurigana after a dot as
  /// dictionaries write them (`た.べる`).
  final List<String> kunReadings = const [],

  /// The version of the dictionary entry ([entry]) the card took last, as
  /// the instance gives it: another version there means the source
  /// corrected the entry since. Null for a card of its own, or made before
  /// versions.
  final String? entryVersion,

  /// Where it came from, in a copy of a published studyset; null for a card
  /// of the person's own.
  final PublishedRef? published,
}) with Equatable implements MergeableContent<CardField, CardContent> {
  /// A front/back card with nothing on either side.
  factory empty() =>
      CardContent(front: RichContent.empty(), back: RichContent.empty());

  /// The most hints a card has.
  static const maxHints = 6;

  @override
  Object? operator [](CardField field) => switch (field) {
    CardField.type => type,
    CardField.front => front,
    CardField.back => back,
    CardField.answers => answers,
    CardField.reading => reading,
    CardField.meanings => meanings,
    CardField.matching => matching,
    CardField.map => map,
    CardField.source => source,
    CardField.web => web,
    CardField.hints => hints,
    CardField.explanation => explanation,
    CardField.report => report,
    CardField.senses => senses,
    CardField.entry => entry,
    CardField.onReadings => onReadings,
    CardField.kunReadings => kunReadings,
    CardField.entryVersion => entryVersion,
    CardField.published => published,
  };

  @override
  CardContent withField(CardField field, Object? value) => CardContent(
    type: field == CardField.type ? value! as CardType : type,
    front: field == CardField.front ? value! as RichContent : front,
    back: field == CardField.back ? value! as RichContent : back,
    answers: field == CardField.answers ? value! as List<CardAnswer> : answers,
    reading: field == CardField.reading ? value! as String : reading,
    meanings: field == CardField.meanings ? value! as List<String> : meanings,
    matching: field == CardField.matching ? value! as Matching : matching,
    map: field == CardField.map ? value as String? : map,
    source: field == CardField.source ? value as PdfPageRef? : source,
    web: field == CardField.web ? value as WebPassageRef? : web,
    hints: field == CardField.hints ? value! as List<RichContent> : hints,
    explanation: field == CardField.explanation
        ? value as RichContent?
        : explanation,
    report: field == CardField.report ? value as CardReport? : report,
    senses: field == CardField.senses
        ? value! as List<VocabularySense>
        : senses,
    entry: field == CardField.entry ? value as DictionaryRef? : entry,
    onReadings: field == CardField.onReadings
        ? value! as List<String>
        : onReadings,
    kunReadings: field == CardField.kunReadings
        ? value! as List<String>
        : kunReadings,
    entryVersion: field == CardField.entryVersion
        ? value as String?
        : entryVersion,
    published: field == CardField.published
        ? value as PublishedRef?
        : published,
  );

  /// This content with some fields replaced; [withField] clears the map, the
  /// explanation and the report.
  CardContent copyWith({
    CardType? type,
    RichContent? front,
    RichContent? back,
    List<CardAnswer>? answers,
    String? reading,
    List<String>? meanings,
    Matching? matching,
    String? map,
    PdfPageRef? source,
    WebPassageRef? web,
    List<RichContent>? hints,
    List<VocabularySense>? senses,
    DictionaryRef? entry,
    List<String>? onReadings,
    List<String>? kunReadings,
    String? entryVersion,
    PublishedRef? published,
  }) => CardContent(
    type: type ?? this.type,
    front: front ?? this.front,
    back: back ?? this.back,
    answers: answers ?? this.answers,
    reading: reading ?? this.reading,
    meanings: meanings ?? this.meanings,
    matching: matching ?? this.matching,
    map: map ?? this.map,
    source: source ?? this.source,
    web: web ?? this.web,
    hints: hints ?? this.hints,
    explanation: explanation,
    report: report,
    senses: senses ?? this.senses,
    entry: entry ?? this.entry,
    onReadings: onReadings ?? this.onReadings,
    kunReadings: kunReadings ?? this.kunReadings,
    entryVersion: entryVersion ?? this.entryVersion,
    published: published ?? this.published,
  );

  /// The fields [type] uses; the others stay empty. The page it was made
  /// from, the hints, the explanation and a report aren't among them: every
  /// type keeps them.
  Set<CardField> get fields => switch (type) {
    CardType.frontBack => const {CardField.front, CardField.back},
    CardType.multipleChoice when map != null => const {
      CardField.front,
      CardField.answers,
      CardField.map,
    },
    CardType.multipleChoice => const {CardField.front, CardField.answers},
    CardType.vocabulary => const {
      CardField.front,
      CardField.reading,
      CardField.meanings,
      CardField.senses,
    },
    CardType.matching => const {CardField.front, CardField.matching},
    CardType.character => const {
      CardField.front,
      CardField.meanings,
      CardField.onReadings,
      CardField.kunReadings,
    },
  };

  /// This content with only the fields of its [type]; the others empty, as
  /// they are stored: a card switched to another type while being written
  /// keeps the other type's fields only until it is saved.
  ///
  /// Blank hints and a blank explanation go, and a word with senses takes
  /// its meanings from their glosses.
  CardContent get normalized {
    final kept = fields;
    var content = CardContent(
      type: type,
      front: RichContent.empty(),
      back: RichContent.empty(),
      source: source,
      web: web,
      hints: [
        for (final hint in hints)
          if (!hint.isBlank) hint,
      ],
      explanation: switch (explanation) {
        final explanation? when !explanation.isBlank => explanation,
        _ => null,
      },
      report: report,
      entry: entry,
      entryVersion: entryVersion,
      published: published,
    );
    for (final field in kept) {
      content = content.withField(field, this[field]);
    }
    if (content.type == CardType.vocabulary && content.senses.isNotEmpty) {
      final senses = [
        for (final sense in content.senses)
          if (sense.trimmed case final sense when sense.glosses.isNotEmpty)
            sense,
      ];
      content = content.withField(CardField.senses, senses).withField(
        CardField.meanings,
        [
          for (final sense in senses) ...sense.glosses,
        ],
      );
    }
    return content;
  }

  /// Whether a word is usually written in kana alone, as its first sense
  /// says: its reading then shows from the start while studying.
  bool get usuallyKana => senses.firstOrNull?.misc.contains('uk') ?? false;

  /// This content with [text] taken from elsewhere (a PDF's selection)
  /// after its front, or after its answer as its type has one: a
  /// front/back card's back, a multiple-choice card's first right answer, a
  /// word's or a character's meanings as one more (a word with senses
  /// takes its meanings from them). A map question's answer is a region,
  /// and matching has no one answer: they take none.
  CardContent withTextAdded(String text, {required bool toAnswer}) {
    if (!toAnswer) {
      return copyWith(front: front.withParagraphs(text));
    }
    final line = text.replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();
    return switch (type) {
      CardType.frontBack => copyWith(back: back.withParagraphs(text)),
      CardType.multipleChoice when map == null => switch (answers.indexWhere(
        (answer) => answer.correct,
      )) {
        -1 => this,
        final right => copyWith(
          answers: [...answers]
            ..[right] = answers[right].copyWith(
              content: answers[right].content.withParagraphs(text),
            ),
        ),
      },
      CardType.vocabulary || CardType.character when senses.isEmpty => copyWith(
        meanings: [
          for (final meaning in meanings)
            if (meaning.trim().isNotEmpty) meaning,
          line,
        ],
      ),
      _ => this,
    };
  }

  /// Whether none of its type's fields holds anything.
  bool get isBlank => switch (type) {
    CardType.frontBack => _blank(front) && _blank(back),
    CardType.multipleChoice =>
      _blank(front) &&
          answers.every(
            (answer) => _blank(answer.content) && answer.region == null,
          ),
    CardType.vocabulary =>
      _blank(front) &&
          reading.trim().isEmpty &&
          meanings.every((meaning) => meaning.trim().isEmpty),
    CardType.matching =>
      _blank(front) &&
          matching.targets.every((target) => target.trim().isEmpty) &&
          matching.items.every((item) => item.text.trim().isEmpty),
    CardType.character =>
      _blank(front) &&
          [
            ...meanings,
            ...onReadings,
            ...kunReadings,
          ].every((each) => each.trim().isEmpty),
  };

  /// The region a map question points at; null for any other card.
  String? get mapRegion => map == null
      ? null
      : answers
            .where((answer) => answer.correct && answer.region != null)
            .firstOrNull
            ?.region;

  /// Whether the card can be studied: everything its type asks for is there.
  bool get isComplete => gap == null;

  /// The first of what its type asks for that is missing; null for a card
  /// that can be studied.
  CardGap? get gap => switch (type) {
    // What can't be placed right is missing too: an item in none, an empty
    // target.
    CardType.matching =>
      matching.targets.length >= 2 &&
              matching.items.length >= 2 &&
              matching.targets.every((target) => target.trim().isNotEmpty) &&
              matching.items.every(
                (item) =>
                    item.text.trim().isNotEmpty &&
                    item.target >= 0 &&
                    item.target < matching.targets.length,
              ) &&
              [
                for (var t = 0; t < matching.targets.length; t++)
                  matching.items.any((item) => item.target == t),
              ].every((filled) => filled)
          ? null
          : CardGap.matching,
    _ when _blank(front) => CardGap.front,
    CardType.frontBack => _blank(back) ? CardGap.back : null,
    CardType.multipleChoice when map != null =>
      answers.any((answer) => answer.region != null) ? null : CardGap.region,
    CardType.multipleChoice when answers.length < 2 => CardGap.answers,
    CardType.multipleChoice
        when answers.any((answer) => _blank(answer.content)) =>
      CardGap.emptyAnswer,
    CardType.multipleChoice =>
      answers.any((answer) => answer.correct) ? null : CardGap.rightAnswer,
    CardType.vocabulary =>
      meanings.any((meaning) => meaning.trim().isNotEmpty) ||
              senses.any(
                (sense) =>
                    sense.glosses.any((gloss) => gloss.trim().isNotEmpty),
              )
          ? null
          : CardGap.meaning,
    // Something to recall of the character: a kana's romaji is its meaning,
    // a kanji may be known by its readings alone.
    CardType.character =>
      [
            ...meanings,
            ...onReadings,
            ...kunReadings,
          ].any((each) => each.trim().isNotEmpty)
          ? null
          : CardGap.recall,
  };

  /// What a list shows beside the front: the back, the right answers, the
  /// reading and meanings, the targets, or a character's meanings and
  /// readings; one line.
  String get answerPreview => switch (type) {
    CardType.frontBack => _firstLine(back.plainText),
    CardType.multipleChoice => [
      for (final answer in answers)
        if (answer.correct) _firstLine(answer.content.plainText),
    ].join(' · '),
    CardType.vocabulary => [
      if (reading.trim().isNotEmpty) reading.trim(),
      meanings.where((meaning) => meaning.trim().isNotEmpty).join('; '),
    ].where((part) => part.isNotEmpty).join(' · '),
    CardType.matching => matching.targets.join(' · '),
    CardType.character => [
      _joined(meanings, '; '),
      _joined(onReadings, '、'),
      _joined(kunReadings, '、'),
    ].where((part) => part.isNotEmpty).join(' · '),
  };

  @override
  List<Object?> get props => [
    type,
    front,
    back,
    answers,
    reading,
    meanings,
    matching,
    map,
    source,
    web,
    hints,
    explanation,
    report,
    senses,
    entry,
    onReadings,
    kunReadings,
    entryVersion,
    published,
  ];
}

bool _blank(RichContent content) => content.isBlank;

String _firstLine(String text) => text.split('\n').first;

/// The [values] that aren't blank, trimmed, joined by [separator].
String _joined(List<String> values, String separator) => [
  for (final value in values)
    if (value.trim().isNotEmpty) value.trim(),
].join(separator);

/// Readings as a person types them on one line: split at commas, Japanese
/// commas, semicolons or spaces, blank ones left out (`ショク、ジキ`).
List<String> splitReadings(String text) => [
  for (final reading in text.split(RegExp(r'[,、，;；\s]+')))
    if (reading.isNotEmpty) reading,
];

/// What keeps a card from being studied ([CardContent.gap]).
enum CardGap() {
  /// Nothing on the front.
  front,

  /// Nothing on the back.
  back,

  /// Fewer than two answers.
  answers,

  /// An answer without anything in it.
  emptyAnswer,

  /// No answer that is right.
  rightAnswer,

  /// No region to point at.
  region,

  /// No meaning of the word.
  meaning,

  /// Too few categories or items, or an item or a category on its own.
  matching,

  /// Neither a meaning nor a reading of the character.
  recall,
}
