import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';

import '../../../support/fake_path_answer_gateway.dart';

void main() {
  late FakePathAnswerGateway gateway;
  late PathProgressRepository progress;

  setUp(() {
    gateway = FakePathAnswerGateway();
    progress = PathProgressRepository(gateway);
  });
  tearDown(() => progress.dispose());

  const kinds = {
    's1': StepKind.singleChoice,
    's2': StepKind.info,
    's3': StepKind.fillInTheBlank,
  };

  test('records answers, and a step is done once answered right', () async {
    await progress.record(
      's1',
      AnswerOutcome.wrong,
      const SingleChoiceAnswer(1),
    );
    expect((await progress.of(kinds))['s1']?.done ?? false, isFalse);

    await progress.record(
      's1',
      AnswerOutcome.right,
      const SingleChoiceAnswer(0),
    );
    await progress.record('s2', AnswerOutcome.continued);

    final now = await progress.of(kinds);
    expect(now['s1']?.answer, const SingleChoiceAnswer(0));
    expect(now['s2']?.done, isTrue);
    expect(now['s3']?.done ?? false, isFalse);
  });

  test('a reset starts the steps afresh, and undoing it brings their '
      'progress back', () async {
    await progress.record(
      's1',
      AnswerOutcome.right,
      const SingleChoiceAnswer(0),
    );
    await progress.record('s2', AnswerOutcome.continued);

    final at = await withClock(
      Clock.fixed(DateTime.utc(2030)),
      () => progress.reset({'s1', 's2'}),
    );
    expect((await progress.of(kinds)).values.any((p) => p.done), isFalse);

    await progress.undoReset({'s1', 's2'}, at);
    expect((await progress.of(kinds))['s1']?.done, isTrue);
  });

  test('an answer this app cannot read still counts, without being '
      'shown', () async {
    gateway.receiveRemote((
      id: 'answer-9000',
      stepId: 's1',
      answeredAt: DateTime.utc(2026, 10, 3),
      outcome: 'right',
      answer: '{"hologram": true}',
    ));

    final now = await progress.of(kinds);
    expect(now['s1']?.done, isTrue);
    expect(now['s1']?.answer, isNull);
  });

  test('says on which local days steps were done', () async {
    await withClock(
      Clock.fixed(DateTime(2026, 10, 3, 9)),
      () => progress.record('s2', AnswerOutcome.continued),
    );
    await withClock(
      Clock.fixed(DateTime(2026, 10, 3, 20)),
      () => progress.record(
        's1',
        AnswerOutcome.right,
        const SingleChoiceAnswer(0),
      ),
    );
    await withClock(
      Clock.fixed(DateTime(2026, 10, 4, 9)),
      () => progress.record(
        's1',
        AnswerOutcome.wrong,
        const SingleChoiceAnswer(1),
      ),
    );

    expect(await progress.doneTimes(), [
      DateTime(2026, 10, 3, 9).toUtc(),
      DateTime(2026, 10, 3, 20).toUtc(),
    ]);
  });
}
