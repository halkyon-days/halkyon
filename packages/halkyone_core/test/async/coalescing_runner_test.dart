import 'dart:async';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

void main() {
  test('asked again while it runs, it runs once more after, however often '
      'asked; every caller waits for that too', () async {
    final log = <String>[];
    var gate = Completer<void>();
    var runs = 0;
    final runner = CoalescingRunner(() async {
      final run = ++runs;
      log.add('run $run starts');
      await gate.future;
      log.add('run $run ends');
    }, onError: (_, _) {});

    final first = runner.run();
    final second = runner.run();
    final third = runner.run();
    await pumpEventQueue();
    expect(log, ['run 1 starts']);

    final firstGate = gate;
    gate = Completer<void>()..complete();
    firstGate.complete();
    await Future.wait([first, second, third]);

    expect(log, ['run 1 starts', 'run 1 ends', 'run 2 starts', 'run 2 ends']);
    expect(runs, 2);
  });

  test('a run that fails is reported, and one asked for meanwhile still '
      'follows', () async {
    final errors = <Object>[];
    final gate = Completer<void>();
    var runs = 0;
    final runner = CoalescingRunner(() async {
      runs++;
      if (runs == 1) {
        await gate.future;
        throw StateError('disk unavailable');
      }
    }, onError: (error, _) => errors.add(error));

    final first = runner.run();
    final again = runner.run();
    gate.complete();
    await Future.wait([first, again]);

    expect(errors, [isA<StateError>()]);
    expect(runs, 2);
  });

  test('idle completes once nothing runs; afterwards a run starts '
      'afresh', () async {
    var runs = 0;
    final runner = CoalescingRunner(() async => runs++, onError: (_, _) {});
    await runner.idle;

    unawaited(runner.run());
    await runner.idle;
    await runner.run();

    expect(runs, 2);
  });
}
