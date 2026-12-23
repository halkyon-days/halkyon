import 'package:equatable/equatable.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';

/// The parts of a step that merge separately when devices edited it while
/// offline (ADR 0003).
enum StepField() {
  /// The title.
  title,

  /// The text, read before the exercise or on its own.
  body,

  /// The exercise; none for an info step.
  exercise,

  /// Shown after a right answer.
  rightFeedback,

  /// Shown after a wrong answer.
  wrongFeedback,

  /// The works the step draws on.
  sources,

  /// Where a copy's step came from.
  published,
}

/// What a step of a learning path holds.
final class const StepContent({
  /// The title; empty for an untitled step.
  final String title = '',

  /// The text.
  required final RichContent body,

  /// The exercise, of the step's kind; null for an info step.
  final Exercise? exercise,

  /// Shown after a right answer; empty for none.
  required final RichContent rightFeedback,

  /// Shown after a wrong answer; empty for none.
  required final RichContent wrongFeedback,

  /// The works the step draws on.
  final List<Source> sources = const [],

  /// Where it came from, in a copy of a published studyset; null for a step
  /// of the person's own.
  final PublishedRef? published,
}) with Equatable implements MergeableContent<StepField, StepContent> {
  /// A new step of [kind], with nothing written yet.
  factory empty(StepKind kind) => StepContent(
    body: RichContent.empty(),
    exercise: kind.empty,
    rightFeedback: RichContent.empty(),
    wrongFeedback: RichContent.empty(),
  );

  @override
  Object? operator [](StepField field) => switch (field) {
    StepField.title => title,
    StepField.body => body,
    StepField.exercise => exercise,
    StepField.rightFeedback => rightFeedback,
    StepField.wrongFeedback => wrongFeedback,
    StepField.sources => sources,
    StepField.published => published,
  };

  @override
  StepContent withField(StepField field, Object? value) => StepContent(
    title: field == StepField.title ? value! as String : title,
    body: field == StepField.body ? value! as RichContent : body,
    exercise: field == StepField.exercise ? value as Exercise? : exercise,
    rightFeedback: field == StepField.rightFeedback
        ? value! as RichContent
        : rightFeedback,
    wrongFeedback: field == StepField.wrongFeedback
        ? value! as RichContent
        : wrongFeedback,
    sources: field == StepField.sources ? value! as List<Source> : sources,
    published: field == StepField.published
        ? value as PublishedRef?
        : published,
  );

  /// This content as it is stored: the title without surrounding spaces.
  StepContent get normalized => withField(StepField.title, title.trim());

  @override
  List<Object?> get props => [
    title,
    body,
    exercise,
    rightFeedback,
    wrongFeedback,
    sources,
    published,
  ];
}
