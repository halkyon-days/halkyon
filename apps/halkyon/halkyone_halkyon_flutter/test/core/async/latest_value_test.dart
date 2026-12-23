import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/async/latest_value.dart';

void main() {
  var reads = 0;
  late LatestValue<int> latest;

  setUp(() {
    reads = 0;
    latest = LatestValue(() => reads++);
  });
  tearDown(() => latest.close());

  /// Everything [latest] hands one following it, as it comes.
  List<int> follow() {
    final seen = <int>[];
    final subscription = latest.stream.listen(seen.add, onError: (_) {});
    addTearDown(subscription.cancel);
    return seen;
  }

  test('one starting to follow before anything was read has it read; those '
      'after get the value last read at once, read no more', () async {
    final first = follow();
    await pumpEventQueue();
    expect(reads, 1);

    latest.add(1);
    final second = follow();
    await pumpEventQueue();
    expect(first, [1]);
    expect(second, [1]);
    expect(reads, 1);

    latest.add(2);
    await pumpEventQueue();
    expect(first, [1, 2]);
    expect(second, [1, 2]);
  });

  test(
    'after a read failed, one starting to follow has it read again',
    () async {
      final errors = <Object>[];
      final subscription = latest.stream.listen(
        (_) {},
        onError: errors.add,
      );
      addTearDown(subscription.cancel);
      latest
        ..add(1)
        ..addError(Exception('Disk unavailable'), StackTrace.current);
      await pumpEventQueue();
      expect(errors, hasLength(1));
      expect(latest.value, isNull);

      final seen = follow();
      await pumpEventQueue();
      expect(reads, 2);
      expect(seen, isEmpty);

      latest.add(3);
      await pumpEventQueue();
      expect(seen, [3]);
    },
  );

  test('keeps nothing while nobody follows it, not even what a read brings '
      'after everyone left: one starting to follow has it read anew', () async {
    final first = latest.stream.listen((_) {});
    await pumpEventQueue();
    latest.add(1);
    await first.cancel();
    expect(latest.hasListener, isFalse);
    expect(latest.value, isNull);

    latest.add(2);
    expect(latest.value, isNull);

    final seen = follow();
    await pumpEventQueue();
    expect(reads, 2);
    expect(seen, isEmpty);
  });
}
