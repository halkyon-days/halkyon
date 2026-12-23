import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';

/// One version of a step's content, never changed once written (ADR 0001,
/// rule 2).
final class const StepRevision({
  @override required final String id,
  @override required final Set<String> parents,
  @override required final StepContent content,
}) with Equatable implements Revision<StepContent> {
  @override
  List<Object?> get props => [id, parents, content];
}

/// A step's content, merged from its revisions by [mergeStepRevisions].
typedef MergedStep = Merged<StepField, StepContent>;

/// Merges a step's [revisions] field by field, or null without any: see
/// [mergeRevisionsOf].
MergedStep? mergeStepRevisions(Iterable<StepRevision> revisions) =>
    mergeRevisionsOf(revisions, fields: StepField.values);

/// A step of a learning path as the app shows it: its revisions merged.
final class const LearningPathStep({
  /// A UUID v7, made on the device that created it.
  required final String id,

  /// Where it stands in its path: a fractional index.
  required final String position,

  /// What kind of step it is; fixed.
  required final StepKind kind,

  /// The current content. For a field in [conflicts], the newest version
  /// shows until the person chooses.
  required final StepContent content,

  /// The revisions its content is merged from: all current heads.
  required final Set<String> heads,

  /// The fields changed differently on different devices, with every
  /// version, oldest first.
  final Map<StepField, List<Object?>> conflicts = const {},
}) with Equatable {
  /// Whether devices changed a field differently and the person has to
  /// choose.
  bool get hasConflict => conflicts.isNotEmpty;

  @override
  List<Object?> get props => [id, position, kind, content, heads, conflicts];
}
