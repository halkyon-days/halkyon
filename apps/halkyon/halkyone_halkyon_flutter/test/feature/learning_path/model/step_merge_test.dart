import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';

void main() {
  StepContent step(String title, Exercise exercise) =>
      StepContent.empty(StepKind.singleChoice)
          .withField(StepField.title, title)
          .withField(StepField.exercise, exercise);

  StepRevision revision(
    String id,
    StepContent content, {
    Set<String> parents = const {},
  }) => StepRevision(id: id, parents: parents, content: content);

  const before = SingleChoice(options: ['は', 'が'], correct: 0);
  const fixed = SingleChoice(options: ['は', 'が'], correct: 1);
  const longer = SingleChoice(options: ['は', 'が', 'を'], correct: 0);

  test('a title changed on one device and the exercise on another both '
      'survive', () {
    final merged = mergeStepRevisions([
      revision('r1', step('Particles', before)),
      revision('r2', step('は or が?', before), parents: {'r1'}),
      revision('r3', step('Particles', fixed), parents: {'r1'}),
    ])!;

    expect(merged.content, step('は or が?', fixed));
    expect(merged.conflicts, isEmpty);
  });

  test('an exercise changed differently on two devices is a conflict, '
      'whole', () {
    final merged = mergeStepRevisions([
      revision('r1', step('Particles', before)),
      revision('r2', step('Particles', fixed), parents: {'r1'}),
      revision('r3', step('Particles', longer), parents: {'r1'}),
    ])!;

    expect(merged.conflicts, {
      StepField.exercise: [fixed, longer],
    });
  });

  test('a new step of a kind starts with that kind of exercise', () {
    expect(StepContent.empty(StepKind.info).exercise, isNull);
    expect(
      StepContent.empty(StepKind.dragAndDrop).exercise,
      isA<DragAndDrop>(),
    );
    expect(
      StepContent.empty(StepKind.fillInTheBlank).body,
      RichContent.empty(),
    );
  });
}
