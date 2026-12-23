import 'package:equatable/equatable.dart';

/// What kind of step a path's step is (decided 2026-10-02); fixed once the
/// step is created.
enum StepKind(
  /// The value the step's row stores.
  final String value,
) {
  /// Something to read; passed by going on.
  info('info'),

  /// One right option among several.
  singleChoice('singleChoice'),

  /// Every right option among several.
  multipleChoice('multipleChoice'),

  /// Items to drag into the categories they belong to.
  dragAndDrop('dragAndDrop'),

  /// Words to drag into the gaps of a passage.
  fillInTheBlank('fillInTheBlank');

  /// The kind stored as [value], or null for one this app doesn't know.
  static StepKind? of(String value) =>
      values.where((kind) => kind.value == value).firstOrNull;

  /// Whether it is answered rather than read.
  bool get isExercise => this != info;

  /// A new exercise of this kind, with nothing in it yet; none for [info].
  Exercise? get empty => switch (this) {
    info => null,
    singleChoice => const SingleChoice(options: ['', '']),
    multipleChoice => const MultipleChoice(options: ['', '']),
    dragAndDrop => const DragAndDrop(targets: ['', '']),
    fillInTheBlank => const FillInTheBlank(),
  };
}

/// The marker of a gap in a fill-in-the-blank passage: three underscores.
const gapMarker = '___';

/// What an exercise step asks.
sealed class const Exercise() with Equatable {
  /// Whether it can be answered: everything it needs is there.
  bool get isComplete;
}

/// One right option among several.
final class const SingleChoice({
  /// The options, as shown.
  final List<String> options = const [],

  /// The index of the right one; null until chosen.
  final int? correct,
}) extends Exercise {
  @override
  bool get isComplete =>
      options.length >= 2 &&
      options.every((option) => option.trim().isNotEmpty) &&
      correct != null &&
      correct! < options.length;

  @override
  List<Object?> get props => [options, correct];
}

/// Every right option among several; at least one is right.
final class const MultipleChoice({
  /// The options, as shown.
  final List<String> options = const [],

  /// The indexes of the right ones.
  final Set<int> correct = const {},
}) extends Exercise {
  @override
  bool get isComplete =>
      options.length >= 2 &&
      options.every((option) => option.trim().isNotEmpty) &&
      correct.isNotEmpty &&
      correct.every((index) => index < options.length);

  @override
  List<Object?> get props => [options, correct];
}

/// An item to drag and the category it belongs to.
final class const DragItem({
  /// The item, as shown.
  required final String text,

  /// The index of its category.
  required final int target,
}) with Equatable {
  @override
  List<Object?> get props => [text, target];
}

/// Items to drag into the categories they belong to; several may share one.
final class const DragAndDrop({
  /// The categories, as shown.
  final List<String> targets = const [],

  /// The items, each belonging to one category.
  final List<DragItem> items = const [],
}) extends Exercise {
  @override
  bool get isComplete =>
      targets.length >= 2 &&
      targets.every((target) => target.trim().isNotEmpty) &&
      items.isNotEmpty &&
      items.every(
        (item) => item.text.trim().isNotEmpty && item.target < targets.length,
      );

  @override
  List<Object?> get props => [targets, items];
}

/// A passage with gaps ([gapMarker]) and the word belonging in each, in
/// order; the words are the pool to drag from.
final class const FillInTheBlank({
  /// The passage, a [gapMarker] for each gap.
  final String passage = '',

  /// The word for each gap, in the order of the gaps.
  final List<String> blanks = const [],
}) extends Exercise {
  /// How many gaps the passage has.
  int get gaps => gapMarker.allMatches(passage).length;

  /// The passage's text around the gaps: one more part than [gaps].
  List<String> get parts => passage.split(gapMarker);

  @override
  bool get isComplete =>
      gaps > 0 &&
      blanks.length == gaps &&
      blanks.every((blank) => blank.trim().isNotEmpty);

  @override
  List<Object?> get props => [passage, blanks];
}
