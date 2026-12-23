import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

/// How many accounts wait, for the badge on an operator's Settings and its
/// "This instance" card (Halkyon's ADR 0021, D34).
void main() {
  late FakeInstanceOperatorGateway gateway;
  late InstanceOperatorRepository operators;

  OperatedAccount waiting(String id) => OperatedAccount(
    id: id,
    handle: id,
    since: DateTime.utc(2026, 10, 24),
    waitingSince: DateTime.utc(2026, 10, 24, 9),
    words: const ['abandon', 'ability', 'able', 'about'],
  );

  setUp(() {
    gateway = FakeInstanceOperatorGateway()
      ..operates = true
      ..add(waiting('ben'));
    operators = InstanceOperatorRepository(gateway);
  });

  int operatingCalls() =>
      gateway.calls.where((call) => call == 'operating').length;

  test('asks as it opens, every 5 minutes, and after every change made '
      'here', () {
    fakeAsync((async) {
      final cubit = OperatingCubit(operators);
      async.flushMicrotasks();
      expect(cubit.state, 1);

      gateway.add(waiting('cleo'));
      async.elapse(const Duration(minutes: 5));
      expect(cubit.state, 2);

      unawaited(operators.approve('ben'));
      async.flushMicrotasks();
      expect(cubit.state, 1);
      expect(operatingCalls(), 3);

      unawaited(cubit.close());
      async.elapse(const Duration(minutes: 10));
      expect(operatingCalls(), 3);
    });
  });

  test("is null for someone who doesn't operate the instance, whose app "
      'asks once and no more', () {
    fakeAsync((async) {
      gateway.operates = false;
      final cubit = OperatingCubit(operators);
      async.elapse(const Duration(minutes: 30));

      expect(cubit.state, isNull);
      expect(operatingCalls(), 1);
      unawaited(cubit.close());
    });
  });

  test('an operator whose role was taken back meanwhile sees the card '
      'go', () {
    fakeAsync((async) {
      final cubit = OperatingCubit(operators);
      async.flushMicrotasks();
      expect(cubit.state, 1);

      gateway.failing = const OperatorFailed(OperatorProblem.notAllowed);
      async.elapse(const Duration(minutes: 5));
      expect(cubit.state, isNull);
      unawaited(cubit.close());
    });
  });

  test('out of reach, what was known stays', () {
    fakeAsync((async) {
      final cubit = OperatingCubit(operators);
      async.flushMicrotasks();

      gateway.failing = const OperatorFailed(OperatorProblem.failed);
      async.elapse(const Duration(minutes: 5));
      expect(cubit.state, 1);
      unawaited(cubit.close());
    });
  });
}
