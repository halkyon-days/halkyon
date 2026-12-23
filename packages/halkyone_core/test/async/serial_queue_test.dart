import 'dart:async';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

void main() {
  late SerialQueue queue;

  setUp(() => queue = SerialQueue());

  test('runs one action after another, in the order queued', () async {
    final log = <String>[];
    final first = Completer<void>();

    final a = queue.run(() async {
      log.add('a starts');
      await first.future;
      log.add('a ends');
    });
    final b = queue.run(() async => log.add('b'));
    await Future<void>.delayed(Duration.zero);
    expect(log, ['a starts']);

    first.complete();
    await Future.wait([a, b]);
    expect(log, ['a starts', 'a ends', 'b']);
  });

  test('completes with what the action returns, or its error, and goes on '
      'after an error', () async {
    final failing = queue.run<int>(() async => throw StateError('broken'));
    final next = queue.run(() async => 42);

    await expectLater(failing, throwsStateError);
    expect(await next, 42);
  });
}
