import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';

/// A practice item as the app shows it, an environment or a scenario: its
/// revisions merged (ADR 0003).
final class const PracticeItem<F, C>({
  /// A UUID v7, made on the device that created it.
  required final String id,

  /// Its studyset.
  required final String studysetId,

  /// Where it stands among its kind in its studyset: a fractional index.
  required final String position,

  /// A scenario's environment; null for an environment.
  final String? environmentId,

  /// The current content. For a field in [conflicts], the newest version
  /// shows until the person chooses.
  required final C content,

  /// The revisions its content is merged from: all current heads.
  required final Set<String> heads,

  /// The fields changed differently on different devices, with every
  /// version, oldest first.
  final Map<F, List<Object?>> conflicts = const {},

  /// When it was last edited: its newest revision; null when that doesn't
  /// say.
  final DateTime? editedAt,
}) with Equatable {
  /// Whether devices changed a field differently and the person has to
  /// choose.
  bool get hasConflict => conflicts.isNotEmpty;

  @override
  List<Object?> get props => [
    id,
    studysetId,
    position,
    environmentId,
    content,
    heads,
    conflicts,
    editedAt,
  ];
}

/// A practice environment: a VM for a subject (ADR 0082, D4).
typedef PracticeEnvironment =
    PracticeItem<EnvironmentField, EnvironmentContent>;

/// A scenario: a challenge in an environment (ADR 0082, D4).
typedef PracticeScenario = PracticeItem<ScenarioField, ScenarioContent>;

/// One version of a practice item's content, never changed once written
/// (ADR 0001, rule 2).
final class const PracticeRevision<C>({
  @override required final String id,
  @override required final Set<String> parents,
  @override required final C content,

  /// When it was written; null for an id that doesn't say.
  final DateTime? writtenAt,
}) with Equatable implements Revision<C> {
  @override
  List<Object?> get props => [id, parents, content, writtenAt];
}
