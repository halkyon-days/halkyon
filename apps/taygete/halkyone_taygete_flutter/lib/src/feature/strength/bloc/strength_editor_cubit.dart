import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';

/// A strength plan being made or changed (ADR 0035, D2): exercises added
/// as blocks of their own or to a block, to be done in turn; their sets
/// added, changed and removed; the rests set; saved once.
class StrengthEditorCubit(
  final StrengthPlanRepository _plans, {
  required StrengthPlanContent plan,
  final String? id,
}) extends Cubit<StrengthEditorState> {
  this : super(StrengthEditorState(plan: plan, id: id));

  /// A new exercise's sets: three of ten, or held for 30 s.
  static List<StrengthSet> setsFor(Exercise exercise) => List.filled(
    3,
    exercise.timed
        ? const StrengthSet(seconds: 30)
        : const StrengthSet(reps: 10),
  );

  void rename(String name) => _change(state.plan.copyWith(name: name));

  /// [exercise] as a block of its own, at the end.
  void addExercise(Exercise exercise) => _blocks([
    ...state.plan.blocks,
    StrengthBlock(
      exercises: [
        PlannedExercise(exercise: exercise, sets: setsFor(exercise)),
      ],
    ),
  ]);

  /// [exercise] added to the block [block], to be done in turn with what
  /// it holds, with as many sets as its first.
  void addToBlock(int block, Exercise exercise) => _block(block, (current) {
    final like = current.exercises.first.sets.length;
    final sets = setsFor(exercise);
    return current.copyWith(
      exercises: [
        ...current.exercises,
        PlannedExercise(
          exercise: exercise,
          sets: List.filled(like, sets.first),
        ),
      ],
    );
  });

  /// The exercise [exercise] of [block] taken out, the block with it where
  /// it held no other.
  void removeExercise(int block, int exercise) {
    final current = state.plan.blocks[block];
    if (current.exercises.length == 1) {
      _blocks([...state.plan.blocks]..removeAt(block));
    } else {
      _block(
        block,
        (current) => current.copyWith(
          exercises: [...current.exercises]..removeAt(exercise),
        ),
      );
    }
  }

  void moveBlock(int block, {required bool up}) {
    final to = up ? block - 1 : block + 1;
    if (to < 0 || to >= state.plan.blocks.length) {
      return;
    }
    final blocks = [...state.plan.blocks];
    final moved = blocks.removeAt(block);
    _blocks(blocks..insert(to, moved));
  }

  void setSet(int block, int exercise, int set, StrengthSet value) => _exercise(
    block,
    exercise,
    (current) => current.copyWith(
      sets: [...current.sets]..[set] = value,
    ),
  );

  /// A set added like the last.
  void addSet(int block, int exercise) => _exercise(
    block,
    exercise,
    (current) => current.copyWith(
      sets: [
        ...current.sets,
        current.sets.lastOrNull ?? setsFor(current.exercise).first,
      ],
    ),
  );

  void removeSet(int block, int exercise, int set) => _exercise(
    block,
    exercise,
    (current) => current.copyWith(sets: [...current.sets]..removeAt(set)),
  );

  void setRest(int block, Duration rest) =>
      _block(block, (current) => current.copyWith(rest: rest));

  void setRestBetween(int block, Duration rest) =>
      _block(block, (current) => current.copyWith(restBetween: rest));

  /// Keeps the plan: a new one made, a kept one changed.
  Future<void> save() async {
    final id = state.id;
    if (!state.savable) {
      return;
    }
    emit(state._with(saving: true));
    final plan = state.plan.copyWith(name: state.plan.name.trim());
    try {
      if (id == null) {
        final made = await _plans.save(plan);
        emit(state._with(id: made, saved: true));
      } else {
        await _plans.update(id, plan);
        emit(state._with(saved: true));
      }
    } on Object {
      // Not kept (this device can't seal, say): as before, for the screen
      // to say so.
      emit(state._with(saving: false));
      rethrow;
    }
  }

  void _exercise(
    int block,
    int exercise,
    PlannedExercise Function(PlannedExercise current) change,
  ) => _block(
    block,
    (current) => current.copyWith(
      exercises: [...current.exercises]
        ..[exercise] = change(current.exercises[exercise]),
    ),
  );

  void _block(
    int block,
    StrengthBlock Function(StrengthBlock current) change,
  ) => _blocks(
    [...state.plan.blocks]..[block] = change(state.plan.blocks[block]),
  );

  void _blocks(List<StrengthBlock> blocks) =>
      _change(state.plan.copyWith(blocks: blocks));

  void _change(StrengthPlanContent plan) =>
      emit(state._with(plan: plan, changed: true));
}

final class const StrengthEditorState({
  required final StrengthPlanContent plan,
  final String? id,
  final bool changed = false,
  final bool saving = false,
  final bool saved = false,
}) with Equatable {
  /// Whether it can be kept: named, with an exercise of a set.
  bool get savable =>
      !saving &&
      plan.name.trim().isNotEmpty &&
      plan.blocks.any(
        (block) => block.exercises.any((exercise) => exercise.sets.isNotEmpty),
      );

  StrengthEditorState _with({
    StrengthPlanContent? plan,
    String? id,
    bool? changed,
    bool? saving,
    bool? saved,
  }) => StrengthEditorState(
    plan: plan ?? this.plan,
    id: id ?? this.id,
    changed: changed ?? this.changed,
    saving: saving ?? (saved != true && this.saving),
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [plan, id, changed, saving, saved];
}
