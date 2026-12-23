import 'package:equatable/equatable.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';

/// The parts of a scenario that merge separately when devices edited it
/// while offline (ADR 0003).
enum ScenarioField() {
  /// Its name.
  title,

  /// What the learner is asked to do.
  task,

  /// The script that makes the situation.
  setup,

  /// The script that decides whether it is solved.
  check,

  /// Hints, one after the other.
  hints,

  /// The way to solve it.
  solution,
}

/// What a scenario holds (ADR 0082, D4): one challenge in an environment, its
/// task, the setup that makes the situation (given a seed, `HALKYON_SEED`, to
/// vary it) and the check, passing on exit code 0.
final class const ScenarioContent({
  /// Its name, such as "A botched merge".
  required final String title,

  /// What the learner is asked to do.
  required final RichContent task,

  /// The script that makes the situation in the VM's work folder.
  final String setup = '',

  /// The script that decides whether it is solved: exit code 0 passes.
  final String check = '',

  /// Hints, one after the other.
  final List<RichContent> hints = const [],

  /// The way to solve it, which *Show me the way* reveals; null for none.
  final RichContent? solution,
}) with Equatable implements MergeableContent<ScenarioField, ScenarioContent> {
  @override
  Object? operator [](ScenarioField field) => switch (field) {
    ScenarioField.title => title,
    ScenarioField.task => task,
    ScenarioField.setup => setup,
    ScenarioField.check => check,
    ScenarioField.hints => hints,
    ScenarioField.solution => solution,
  };

  @override
  ScenarioContent withField(ScenarioField field, Object? value) =>
      ScenarioContent(
        title: field == ScenarioField.title ? value! as String : title,
        task: field == ScenarioField.task ? value! as RichContent : task,
        setup: field == ScenarioField.setup ? value! as String : setup,
        check: field == ScenarioField.check ? value! as String : check,
        hints: field == ScenarioField.hints
            ? value! as List<RichContent>
            : hints,
        solution: field == ScenarioField.solution
            ? value as RichContent?
            : solution,
      );

  /// This content as it is stored: the name trimmed, blank hints left out.
  ScenarioContent get normalized => ScenarioContent(
    title: title.trim(),
    task: task,
    setup: setup,
    check: check,
    hints: [
      for (final hint in hints)
        if (!hint.isBlank) hint,
    ],
    solution: solution,
  );

  @override
  List<Object?> get props => [title, task, setup, check, hints, solution];
}
