import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';

void main() {
  late StreamController<void> changes;

  setUp(() => changes = StreamController<void>.broadcast());
  tearDown(() => changes.close());

  test('reads now and after changes; a burst during a read makes one more '
      'read, not one each', () async {
    var reads = 0;
    var gate = Completer<void>();
    final seen = <int>[];
    final subscription = watchReads(
      changes.stream,
      () async {
        final read = ++reads;
        await gate.future;
        return read;
      },
      what: 'numbers',
      logName: 'Test',
    ).listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    changes
      ..add(null)
      ..add(null)
      ..add(null);
    await pumpEventQueue();
    final first = gate;
    gate = Completer<void>()..complete();
    first.complete();
    await pumpEventQueue();

    expect(seen, [1, 2]);
    expect(reads, 2);
  });

  test('a failed read arrives as an error; the next change reads '
      'again', () async {
    var fail = true;
    final seen = <Object>[];
    final subscription = watchReads(
      changes.stream,
      () async {
        if (fail) {
          throw StateError('disk unavailable');
        }
        return 'read';
      },
      what: 'words',
      logName: 'Test',
    ).listen(seen.add, onError: seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    fail = false;
    changes.add(null);
    await pumpEventQueue();

    expect(seen, [isA<StateError>(), 'read']);
  });

  test('nothing more arrives once cancelled, though a read was under '
      'way', () async {
    final gate = Completer<void>();
    final seen = <String>[];
    final subscription = watchReads(
      changes.stream,
      () async {
        await gate.future;
        return 'late';
      },
      what: 'words',
      logName: 'Test',
    ).listen(seen.add);
    await pumpEventQueue();

    await subscription.cancel();
    gate.complete();
    await pumpEventQueue();

    expect(seen, isEmpty);
  });
}
