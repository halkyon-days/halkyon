import 'package:equatable/equatable.dart';

/// Whether a session over a studyset brings the cards due for review or the
/// new ones first.
enum NewCardOrder() {
  /// The cards due first, then the new ones.
  reviewsFirst,

  /// The new cards spread evenly among the cards due.
  mixed,

  /// The new cards first, then the cards due.
  newFirst,
}

/// How a studyset is studied, the same on every device (in the studyset's
/// synced content; decided 2026-10-07): how many new cards it starts and how
/// many it reviews a local day, and which come first. A studyset without
/// options of its own starts as many new cards as the person's study
/// settings say, reviews all that is due, and brings the reviews first.
final class const StudysetStudyOptions({
  /// How many never-studied cards the studyset starts a day; [unlimited]
  /// for no limit.
  final int newPerDay = 20,

  /// How many cards due for review it brings a day; [unlimited] for no
  /// limit. Cards in their learning steps come anyway.
  final int reviewsPerDay = unlimited,

  /// Whether the reviews or the new cards come first.
  final NewCardOrder order = NewCardOrder.reviewsFirst,

  /// How many never-practised scenarios its practice starts a day
  /// ([unlimited] for no limit), its due ones coming whatever their number
  /// (ADR 0082, D6: the developer's, 19 Dec 2026, as a scenario takes
  /// minutes where a card takes seconds).
  final int newScenariosPerDay = defaultNewScenariosPerDay,
}) with Equatable {
  /// A limit for no limit.
  static const unlimited = 0;

  /// The highest daily limit of new cards.
  static const maxNewPerDay = 100;

  /// The highest daily limit of reviews.
  static const maxReviewsPerDay = 1000;

  /// How many new scenarios every studyset starts a day until it is told
  /// otherwise.
  static const defaultNewScenariosPerDay = 2;

  /// The highest daily limit of new scenarios.
  static const maxNewScenariosPerDay = 20;

  /// These options with some replaced, the limits kept in their ranges.
  StudysetStudyOptions copyWith({
    int? newPerDay,
    int? reviewsPerDay,
    NewCardOrder? order,
    int? newScenariosPerDay,
  }) => StudysetStudyOptions(
    newPerDay: (newPerDay ?? this.newPerDay).clamp(unlimited, maxNewPerDay),
    reviewsPerDay: (reviewsPerDay ?? this.reviewsPerDay).clamp(
      unlimited,
      maxReviewsPerDay,
    ),
    order: order ?? this.order,
    newScenariosPerDay: (newScenariosPerDay ?? this.newScenariosPerDay).clamp(
      unlimited,
      maxNewScenariosPerDay,
    ),
  );

  @override
  List<Object?> get props => [
    newPerDay,
    reviewsPerDay,
    order,
    newScenariosPerDay,
  ];
}
