import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';

/// What a person answered to an exercise.
sealed class const ExerciseAnswer() with Equatable;

/// The option chosen of a [SingleChoice].
final class const SingleChoiceAnswer(
  /// Its index.
  final int selected,
) extends ExerciseAnswer {
  @override
  List<Object?> get props => [selected];
}

/// The options chosen of a [MultipleChoice].
final class const MultipleChoiceAnswer(
  /// Their indexes.
  final Set<int> selected,
) extends ExerciseAnswer {
  @override
  List<Object?> get props => [selected];
}

/// Where the items of a [DragAndDrop] were dropped.
final class const DragAndDropAnswer(
  /// The category each placed item went to, by the item's index.
  final Map<int, int> placements,
) extends ExerciseAnswer {
  @override
  List<Object?> get props => [placements];
}

/// The words dropped into the gaps of a [FillInTheBlank].
final class const FillInTheBlankAnswer(
  /// The word in each gap, in order; null for a gap left empty.
  final List<String?> words,
) extends ExerciseAnswer {
  @override
  List<Object?> get props => [words];
}

/// How an answer fared: whether it is right, and which of the person's own
/// picks were wrong, so only those show as wrong; what they didn't pick is
/// never revealed (decided 2026-10-02).
final class const Grade({
  /// Whether the answer is right, as a whole.
  required final bool right,

  /// The picks that were wrong: option indexes for choices, item indexes for
  /// dragging, gap indexes for blanks.
  final Set<int> wrongPicks = const {},
}) with Equatable {
  @override
  List<Object?> get props => [right, wrongPicks];
}

/// How [answer] fares against [exercise]; an answer of another kind is
/// wrong.
Grade grade(Exercise exercise, ExerciseAnswer answer) => switch ((
  exercise,
  answer,
)) {
  (SingleChoice(:final correct), SingleChoiceAnswer(:final selected)) =>
    selected == correct
        ? const Grade(right: true)
        : Grade(right: false, wrongPicks: {selected}),
  (
    MultipleChoice(:final correct),
    MultipleChoiceAnswer(:final selected),
  ) =>
    Grade(
      right: selected.length == correct.length && selected.containsAll(correct),
      wrongPicks: selected.difference(correct),
    ),
  (DragAndDrop(:final items), DragAndDropAnswer(:final placements)) => () {
    final wrong = {
      for (final MapEntry(key: item, value: target) in placements.entries)
        if (item >= items.length || items[item].target != target) item,
    };
    return Grade(
      right: wrong.isEmpty && placements.length == items.length,
      wrongPicks: wrong,
    );
  }(),
  (FillInTheBlank(:final blanks), FillInTheBlankAnswer(:final words)) => () {
    final wrong = {
      for (final (gap, word) in words.indexed)
        if (word != null && (gap >= blanks.length || blanks[gap] != word)) gap,
    };
    return Grade(
      right:
          wrong.isEmpty &&
          words.length == blanks.length &&
          words.every((word) => word != null),
      wrongPicks: wrong,
    );
  }(),
  _ => const Grade(right: false),
};
