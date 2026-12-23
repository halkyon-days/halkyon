import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// What a new step is, and a new repeat: a minute's work, and four rounds
/// of a minute's work and a minute's recovery.
const _newStep = PlanStep(
  kind: StepKind.work,
  end: EndAfterTime(Duration(minutes: 1)),
);
const _newRepeat = PlanBlock(
  repeat: 4,
  steps: [
    _newStep,
    PlanStep(kind: StepKind.recovery, end: EndAfterTime(Duration(minutes: 1))),
  ],
);

/// A plan being made or changed (ADR 0030, D42): its name, what it is for,
/// its blocks and steps, kept once saved; [id] null for a new one.
class PlanEditorCubit(
  final PlanRepository _plans, {
  required final PlanContent plan,
  final String? id,
}) extends Cubit<PlanEditorState> {
  this : super(PlanEditorState(plan: plan, id: id));

  void rename(String name) => _edit(
    (plan) => _plan(plan, name: name),
  );

  void setActivity(Activity? activity) => _edit(
    (plan) => PlanContent(
      name: plan.name,
      blocks: plan.blocks,
      activity: activity,
      offTargetCues: plan.offTargetCues,
    ),
  );

  void setOffTargetCues(bool on) =>
      _edit((plan) => _plan(plan, offTargetCues: on));

  /// Adds a step: at the end of block [block], or as a block of its own.
  void addStep({int? block}) => _blocks((blocks) {
    if (block == null) {
      blocks.add(const PlanBlock(steps: [_newStep]));
    } else {
      blocks[block] = PlanBlock(
        repeat: blocks[block].repeat,
        steps: [...blocks[block].steps, _newStep],
      );
    }
  });

  void addRepeat() => _blocks((blocks) => blocks.add(_newRepeat));

  void setStep(int block, int index, PlanStep step) => _blocks((blocks) {
    blocks[block] = PlanBlock(
      repeat: blocks[block].repeat,
      steps: [...blocks[block].steps]..[index] = step,
    );
  });

  /// Removes a step; its block goes with its last.
  void removeStep(int block, int index) => _blocks((blocks) {
    final steps = [...blocks[block].steps]..removeAt(index);
    if (steps.isEmpty) {
      blocks.removeAt(block);
    } else {
      blocks[block] = PlanBlock(repeat: blocks[block].repeat, steps: steps);
    }
  });

  /// Sets how often block [block] runs, once at least.
  void setRepeat(int block, int repeat) => _blocks((blocks) {
    blocks[block] = PlanBlock(
      repeat: repeat < 1 ? 1 : repeat,
      steps: blocks[block].steps,
    );
  });

  void removeBlock(int block) => _blocks((blocks) => blocks.removeAt(block));

  /// Moves block [block] up or down by one.
  void moveBlock(int block, {required bool up}) => _blocks((blocks) {
    final to = up ? block - 1 : block + 1;
    if (to >= 0 && to < blocks.length) {
      blocks.insert(to, blocks.removeAt(block));
    }
  });

  /// Keeps the plan; false where it can't be (no name, no step, or this
  /// device can't seal).
  Future<bool> save() async {
    final plan = state.plan;
    if (!state.canSave) {
      return false;
    }
    final named = _plan(plan, name: plan.name.trim());
    try {
      if (state.id case final id?) {
        await _plans.update(id, named);
      } else {
        emit(PlanEditorState(plan: named, id: await _plans.save(named)));
      }
    } on KeysMissing {
      return false;
    }
    return true;
  }

  void _blocks(void Function(List<PlanBlock> blocks) change) => _edit((plan) {
    final blocks = [...plan.blocks];
    change(blocks);
    return PlanContent(
      name: plan.name,
      blocks: blocks,
      activity: plan.activity,
      offTargetCues: plan.offTargetCues,
    );
  });

  void _edit(PlanContent Function(PlanContent plan) change) =>
      emit(PlanEditorState(plan: change(state.plan), id: state.id));

  static PlanContent _plan(
    PlanContent plan, {
    String? name,
    bool? offTargetCues,
  }) => PlanContent(
    name: name ?? plan.name,
    blocks: plan.blocks,
    activity: plan.activity,
    offTargetCues: offTargetCues ?? plan.offTargetCues,
  );
}

final class const PlanEditorState({
  required final PlanContent plan,
  final String? id,
}) with Equatable {
  /// Whether it has what a plan needs: a name and a step.
  bool get canSave => plan.name.trim().isNotEmpty && plan.blocks.isNotEmpty;

  @override
  List<Object?> get props => [plan, id];
}
