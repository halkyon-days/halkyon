import 'package:equatable/equatable.dart';

/// How a study session goes.
enum LearnMode() {
  /// Spaced repetition: due cards on their schedules, ratings move them.
  spaced,

  /// Every card once, outside the schedules: ratings move none.
  cram,
}

/// The order a session's cards come in.
enum StudyOrder() {
  /// Spaced repetition: the most overdue first; cramming: in the
  /// studyset's order.
  oldestFirst,

  /// Shuffled.
  random,

  /// Cramming only: the studyset's order backwards, the newest first.
  newestFirst,
}

/// What a vocabulary card quizzed as multiple choice asks.
enum VocabularyQuizAspect() {
  /// Its meaning, the expression shown.
  meaning,

  /// Its reading, the expression shown.
  reading,

  /// The expression itself, its meaning shown.
  expression,

  /// The reading or the meaning, varying from card to card.
  mixed,
}

/// How a learning path shows its steps (decided 10 Nov 2026).
enum PathView() {
  /// One step at a time, Continue going on to the next.
  steps,

  /// One page running on to the first question not answered right, as
  /// Tomorrow University's Scroll view, with the steps' outline beside.
  scroll,
}

/// How the person studies, the same on every device (in their settings).
final class const StudyOptions({
  /// Spaced repetition or cramming.
  final LearnMode mode = LearnMode.spaced,

  /// The order of the cards.
  final StudyOrder order = StudyOrder.oldestFirst,

  /// How many cards a round holds, from [minCardsPerRound] to
  /// [maxCardsPerRound].
  final int cardsPerRound = 20,

  /// How many new cards a studyset starts a day; [unlimitedNewPerDay] for
  /// no limit.
  final int newPerDay = 20,

  /// Whether front/back and vocabulary cards ask their back, on a schedule
  /// of their own (ADR 0004, rule 3).
  final bool backFirst = false,

  /// Whether vocabulary cards come as multiple choice, the wrong answers
  /// drawn from the other words studied.
  final bool quizVocabulary = false,

  /// What a vocabulary card quizzed so asks.
  final VocabularyQuizAspect quizAspect = VocabularyQuizAspect.meaning,

  /// Whether a word with a reading asks for it typed, in kana; words in
  /// kana alone, and those asked back first, flip as before. Not together
  /// with [quizVocabulary], which the settings turn off.
  final bool typeReadings = false,

  /// Whether character cards and words are written by hand, stroke by
  /// stroke, on a schedule of their own; words so written are neither
  /// quizzed nor typed.
  final bool writeByHand = false,

  /// How a learning path shows its steps.
  final PathView pathView = PathView.steps,
}) with Equatable {
  /// The fewest cards a round holds.
  static const minCardsPerRound = 5;

  /// The most cards a round holds.
  static const maxCardsPerRound = 20;

  /// [newPerDay] for no limit.
  static const unlimitedNewPerDay = 0;

  /// The highest daily limit of new cards.
  static const maxNewPerDay = 100;

  /// The order this session really uses: newest first is for cramming.
  StudyOrder get effectiveOrder =>
      mode == LearnMode.spaced && order == StudyOrder.newestFirst
      ? StudyOrder.oldestFirst
      : order;

  /// These options with some replaced, the numbers kept in their ranges.
  StudyOptions copyWith({
    LearnMode? mode,
    StudyOrder? order,
    int? cardsPerRound,
    int? newPerDay,
    bool? backFirst,
    bool? quizVocabulary,
    VocabularyQuizAspect? quizAspect,
    bool? typeReadings,
    bool? writeByHand,
    PathView? pathView,
  }) => StudyOptions(
    mode: mode ?? this.mode,
    order: order ?? this.order,
    cardsPerRound: (cardsPerRound ?? this.cardsPerRound).clamp(
      minCardsPerRound,
      maxCardsPerRound,
    ),
    newPerDay: (newPerDay ?? this.newPerDay).clamp(
      unlimitedNewPerDay,
      maxNewPerDay,
    ),
    backFirst: backFirst ?? this.backFirst,
    quizVocabulary: quizVocabulary ?? this.quizVocabulary,
    quizAspect: quizAspect ?? this.quizAspect,
    typeReadings: typeReadings ?? this.typeReadings,
    writeByHand: writeByHand ?? this.writeByHand,
    pathView: pathView ?? this.pathView,
  );

  @override
  List<Object?> get props => [
    mode,
    order,
    cardsPerRound,
    newPerDay,
    backFirst,
    quizVocabulary,
    quizAspect,
    typeReadings,
    writeByHand,
    pathView,
  ];
}
