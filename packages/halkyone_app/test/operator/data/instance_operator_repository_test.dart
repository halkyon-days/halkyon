import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

/// What the app's screens ask of the instance's operators' calls (Halkyon
/// Halkyon's ADR 0021, D21 to D24, D61, D62), and the changes they say were
/// made.
void main() {
  late FakeInstanceOperatorGateway gateway;
  late InstanceOperatorRepository operators;

  setUp(() {
    gateway = FakeInstanceOperatorGateway()
      ..operates = true
      ..add(
        OperatedAccount(
          id: 'anna',
          handle: 'anna',
          since: DateTime.utc(2026, 10),
          isOperator: true,
        ),
      )
      ..add(
        OperatedAccount(
          id: 'ben',
          handle: 'ben',
          since: DateTime.utc(2026, 10, 24),
          waitingSince: DateTime.utc(2026, 10, 24, 9),
          words: const ['abandon', 'ability', 'able', 'about'],
        ),
      );
    operators = InstanceOperatorRepository(gateway);
    addTearDown(operators.dispose);
  });

  test('a handle is found and named with or without its @; nothing typed '
      'lists every account, a page from where the last ended', () async {
    expect(
      (await operators.accountsStartingWith(' @be ')).map((each) => each.id),
      ['ben'],
    );
    expect(
      (await operators.accountsStartingWith(' @ ')).map((each) => each.id),
      ['anna', 'ben'],
    );
    await operators.accountsStartingWith('', offset: 50);
    await operators.waiting(offset: 50);
    await operators.appoint('@ben');

    expect(gateway.calls, [
      'accounts be 0',
      'accounts  0',
      'accounts  50',
      'waiting 50',
      'appoint ben',
    ]);
  });

  test('counts who waits, operates and has an account', () async {
    expect(
      await operators.counts(),
      const OperatorCounts(waiting: 1, operators: 1, accounts: 2),
    );
  });

  test('suggests the accounts to name an operator as a handle is typed, '
      'not those operating already; nothing typed asks nothing', () async {
    expect(
      (await operators.appointable('@B')).map((each) => each.id),
      ['ben'],
      reason: 'one that waits is approved with it',
    );
    expect(await operators.appointable('an'), isEmpty);
    gateway.calls.clear();

    expect(await operators.appointable(' @ '), isEmpty);
    expect(gateway.calls, isEmpty);
  });

  test('every change says so, for the count to be asked anew; reading '
      "doesn't", () async {
    final changes = <void>[];
    final listening = operators.changes.listen(changes.add);
    addTearDown(listening.cancel);

    await operators.waiting();
    await operators.operators();
    await operators.approve('ben');
    await operators.suspend('ben');
    await operators.approve('ben');
    await operators.appoint('ben');
    await pumpEventQueue();

    expect(changes, hasLength(4));
  });

  test('a refused change says no change, and is refused', () async {
    final changes = <void>[];
    final listening = operators.changes.listen(changes.add);
    addTearDown(listening.cancel);

    await expectLater(
      operators.takeBack('anna'),
      throwsA(const OperatorFailed(OperatorProblem.lastOperator)),
    );
    await pumpEventQueue();

    expect(changes, isEmpty);
  });

  test("someone who doesn't operate the instance is refused everything "
      'but the question whether they do', () async {
    gateway.operates = false;

    expect(await operators.operating(), isNull);
    await expectLater(
      operators.waiting(),
      throwsA(const OperatorFailed(OperatorProblem.notAllowed)),
    );
    await expectLater(
      operators.approve('ben'),
      throwsA(const OperatorFailed(OperatorProblem.notAllowed)),
    );
    expect(gateway.accounts['ben']!.waits, isTrue);
  });
}
