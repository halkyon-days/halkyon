import 'package:equatable/equatable.dart';

/// Abort was asked for: the work stops at its next [AbortSignal.check].
final class const WorkAborted() implements Exception {
  @override
  String toString() => 'WorkAborted';
}

/// How a long piece of work (an import, an export) learns that the person
/// asked to abort it (decided 9 Nov 2026): it checks between its items, so
/// what it is writing is never left half written.
class AbortSignal() {
  var _aborted = false;

  /// Whether abort was asked for.
  bool get aborted => _aborted;

  /// Asks the work to stop.
  void abort() => _aborted = true;

  /// Throws [WorkAborted] once abort was asked for.
  void check() {
    if (_aborted) {
      throw const WorkAborted();
    }
  }
}

/// What a step's count counts, named with it ("16 of 8,804 flashcards").
enum WorkUnit() {
  studysets,
  flashcards,
  notes,
  paths,
  steps,
  pdfs,
  files,
  reviews,
  answers,
  readings,
}

/// How far a long piece of work has come (decided 9 Nov 2026: steps,
/// counts, percent): in [stage], the [step]th of [steps] (from 1), [done]
/// of its [total] items (none counted where [total] is 0), each a [unit]
/// where it names one, the stage's own share done, [within], and the whole
/// work's [fraction], each from 0 to 1; [item] names what it is working on
/// where it says (a library's export, the studyset it writes).
final class const WorkProgress<S extends Enum>({
  required final S stage,
  required final int step,
  required final int steps,
  final int done = 0,
  final int total = 0,
  final WorkUnit? unit,
  final double within = 0,
  required final double fraction,
  final String? item,
}) with Equatable {
  /// The whole work's share done, in whole percent, 0 to 100.
  int get percent => (fraction.clamp(0, 1) * 100).floor();

  @override
  List<Object?> get props => [
    stage,
    step,
    steps,
    done,
    total,
    unit,
    within,
    fraction,
    item,
  ];
}

/// Works out [WorkProgress] for work going through [stages] in order, each
/// weighing on the whole as [weights] says (by default each the same).
class WorkStages<S extends Enum>(
  final List<S> stages, {
  final Map<S, double> weights = const {},
}) {
  double _weight(S stage) => weights[stage] ?? 1;

  late final double _all = stages.fold(0, (sum, s) => sum + _weight(s));

  /// Where the work stands in [stage], [done] of [total] of it, each a
  /// [unit] where given. Its share done is [within] where given, for a
  /// stage counting one kind of item of several, else [done] of [total].
  /// [item] names what it is working on, where given.
  WorkProgress<S> at(
    S stage, {
    int done = 0,
    int total = 0,
    WorkUnit? unit,
    double? within,
    String? item,
  }) {
    final index = stages.indexOf(stage);
    final before = stages
        .take(index)
        .fold<double>(0, (sum, s) => sum + _weight(s));
    final share = (within ?? (total == 0 ? 0.0 : done / total)).clamp(
      0.0,
      1.0,
    );
    return WorkProgress(
      stage: stage,
      step: index + 1,
      steps: stages.length,
      done: done,
      total: total,
      unit: unit,
      within: share,
      fraction: _all == 0 ? 0 : (before + share * _weight(stage)) / _all,
      item: item,
    );
  }
}
