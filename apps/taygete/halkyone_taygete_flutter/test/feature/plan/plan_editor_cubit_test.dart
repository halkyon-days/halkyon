import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/bloc/plan_editor_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/stored_plan.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_rows.dart';

/// A plan being made or changed (ADR 0030, D42).
void main() {
  late TaygeteKeys keys;
  late PlanRepository plans;

  PlanRepository repository(UnlockedAccountKeys? account) {
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => account,
    );
    return plans = PlanRepository.sealed(MemorySealedRows(), keys);
  }

  tearDown(() async {
    await plans.dispose();
    keys.dispose();
  });

  test('steps and repeats are added, changed, moved and removed', () {
    final cubit =
        PlanEditorCubit(
            repository(FakeAccountCrypto().keysNumbered(1)),
            plan: const PlanContent(name: 'x', blocks: []),
          )
          ..addStep()
          ..addRepeat()
          ..setRepeat(1, 6)
          ..addStep(block: 1)
          ..setStep(
            1,
            2,
            const PlanStep(kind: StepKind.recovery, end: EndWithLap()),
          )
          ..moveBlock(1, up: true)
          ..removeStep(0, 0);

    final plan = cubit.state.plan;
    expect([for (final block in plan.blocks) block.repeat], [6, 1]);
    expect(plan.blocks.first.steps.map((s) => s.end), [
      const EndAfterTime(Duration(minutes: 1)),
      const EndWithLap(),
    ]);
    expect(plan.run, hasLength(13));

    cubit
      ..setRepeat(0, 0)
      ..removeStep(1, 0);
    expect(cubit.state.plan.blocks.single.repeat, 1);
  });

  test('a plan saves with a name and a step, then edits itself', () async {
    final cubit = PlanEditorCubit(
      repository(FakeAccountCrypto().keysNumbered(1)),
      plan: const PlanContent(name: '  ', blocks: []),
    )..addStep();
    expect(cubit.state.canSave, isFalse);
    expect(await cubit.save(), isFalse);

    cubit.rename('  Fartlek ');
    expect(await cubit.save(), isTrue);
    final id = cubit.state.id!;
    cubit.rename('Fartlek, long');
    expect(await cubit.save(), isTrue);

    final [StoredPlan(id: kept, :content)] = await plans.all();
    expect(kept, id);
    expect(content?.name, 'Fartlek, long');
  });

  test('without the keys, nothing is saved', () async {
    final cubit = PlanEditorCubit(
      repository(null),
      plan: const PlanContent(name: 'x', blocks: []),
    )..addStep();

    expect(await cubit.save(), isFalse);
    expect(await plans.all(), isEmpty);
  });
}
