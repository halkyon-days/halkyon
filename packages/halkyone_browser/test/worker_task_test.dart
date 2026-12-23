import 'dart:typed_data';

import 'package:halkyone_browser/worker_task.dart';
import 'package:test/test.dart';

import 'support/test_tasks.dart';

/// What may cross to and from a worker (ADR 0046, D17): plain values alone.
void main() {
  test('takes plain values, nested', () {
    final value = {
      'none': null,
      'flag': true,
      'count': 3,
      'share': 0.5,
      'name': 'Tokyo',
      'bytes': Uint8List.fromList([1, 2, 3]),
      'list': [
        1,
        'two',
        {'three': 3},
      ],
    };
    expect(checkPlain(value), same(value));
  });

  test('refuses anything else, however deep', () {
    expect(() => checkPlain(DateTime(2026)), throwsArgumentError);
    expect(() => checkPlain({1: 'one'}), throwsArgumentError);
    expect(
      () => checkPlain([
        {'deep': Uri()},
      ]),
      throwsArgumentError,
    );
    expect(() => checkPlain(ByteData(4)), throwsArgumentError);
  });

  test('a code no task names is a plain failure', () {
    expect(unknownErrorCode('x'), isA<WorkerFailed>());
    expect(noErrorCode(StateError('x')), isNull);
  });

  group('tasks run here, as in a worker', () {
    final here = TasksHere(testHandlers);

    test('answer through their codecs, each value a copy', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      final answer = await here.run(echo, {'bytes': bytes});
      expect(answer, {'bytes': bytes});
      expect((answer! as Map)['bytes'], isNot(same(bytes)));
    });

    test('send back a view as its bytes', () async {
      expect(await here.run(viewOfBytes, 3), [0, 1, 2]);
    });

    test("throw their task's error by its code", () async {
      await expectLater(
        here.run(refuses, 'tooShort'),
        throwsA(isA<Refused>().having((r) => r.reason, 'reason', 'tooShort')),
      );
    });

    test('fail plainly where no code is named', () async {
      await expectLater(
        here.run(crashes, 'the secret'),
        throwsA(
          isA<WorkerFailed>().having(
            (failed) => failed.reason,
            'reason',
            isNot(contains('secret')),
          ),
        ),
      );
    });

    test('fail plainly for a task no handler takes', () async {
      await expectLater(
        TasksHere(const []).run(echo, 1),
        throwsA(
          isA<WorkerFailed>().having(
            (failed) => failed.reason,
            'reason',
            'unknown task',
          ),
        ),
      );
    });

    test('refuse an argument that is no plain value', () async {
      await expectLater(here.run(echo, DateTime(2026)), throwsArgumentError);
    });
  });
}
