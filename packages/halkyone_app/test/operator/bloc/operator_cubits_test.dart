import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

/// The operator's screens (Halkyon's ADR 0021, D21 to D24, D61, D62):
/// the overview's counts, each list a page after another, found by the
/// start of a handle where it can be, each action one at a time with the
/// account it changed in its place; and the handles suggested as they are
/// typed, only of accounts there are.
void main() {
  late FakeInstanceOperatorGateway gateway;
  late InstanceOperatorRepository operators;

  OperatedAccount account(
    String handle, {
    bool operates = false,
    DateTime? waitingSince,
  }) => OperatedAccount(
    id: 'id-$handle',
    handle: handle,
    since: DateTime.utc(2026, 10),
    isOperator: operates,
    waitingSince: waitingSince,
  );

  setUp(() {
    gateway = FakeInstanceOperatorGateway()..operates = true;
    operators = InstanceOperatorRepository(gateway);
    addTearDown(operators.dispose);
  });

  group('OperatorListCubit', () {
    late OperatorListCubit<OperatedAccount> cubit;

    /// [count] accounts waiting, each a minute after the one before.
    void waiting(int count) {
      for (var each = 0; each < count; each++) {
        gateway.add(
          account(
            'p${'$each'.padLeft(3, '0')}',
            waitingSince: DateTime.utc(2026, 10, 1, 0, each),
          ),
        );
      }
    }

    setUp(() {
      cubit = OperatorListCubit(
        (query, offset) =>
            operators.accountsStartingWith(query, offset: offset),
        (account) => account.id,
      );
      addTearDown(cubit.close);
    });

    test('reads the first page, and says whether more may follow', () async {
      waiting(operatorPageSize + 10);
      expect(cubit.state.loading, isTrue);

      await cubit.load();

      expect(cubit.state.loading, isFalse);
      expect(cubit.state.items, hasLength(operatorPageSize));
      expect(cubit.state.more, isTrue);
      expect(gateway.calls, ['accounts  0']);
    });

    test('reads the next page from where the last ended, then no '
        'more', () async {
      waiting(operatorPageSize + 10);
      await cubit.load();

      await cubit.more();

      expect(cubit.state.items, hasLength(operatorPageSize + 10));
      expect(cubit.state.items.last.handle, 'p059');
      expect(cubit.state.more, isFalse);
      expect(gateway.calls.last, 'accounts  $operatorPageSize');

      await cubit.more();
      expect(gateway.calls, hasLength(2), reason: 'nothing more to read');
    });

    test('reads one page at a time, however often asked', () async {
      waiting(operatorPageSize * 3);
      await cubit.load();

      await Future.wait<void>([cubit.more(), cubit.more()]);

      expect(cubit.state.items, hasLength(operatorPageSize * 2));
      expect(gateway.calls, hasLength(2));
    });

    test('a page fewer than full is the last', () async {
      waiting(3);
      await cubit.load();

      expect(cubit.state.more, isFalse);
      await cubit.more();
      expect(gateway.calls, hasLength(1));
    });

    test('finds by the start of a handle, from its first page, and drops '
        'an answer come too late', () async {
      gateway
        ..add(account('anna'))
        ..add(account('ben'));
      await cubit.load();

      await Future.wait<void>([cubit.find('a'), cubit.find('b')]);

      expect(cubit.state.query, 'b');
      expect([for (final each in cubit.state.items) each.handle], ['ben']);
    });

    test("can't read a list where the person doesn't operate the "
        'instance', () async {
      gateway.operates = false;

      await cubit.load();

      expect(
        cubit.state.unreadable,
        const OperatorFailed(OperatorProblem.notAllowed),
      );
      expect(cubit.state.items, isEmpty);
    });

    test('an action puts what it made of the account in its place, or takes '
        'it off the list; the next page reads on from there', () async {
      waiting(operatorPageSize + 1);
      final list = OperatorListCubit<OperatedAccount>(
        (query, offset) => operators.waiting(offset: offset),
        (account) => account.id,
      );
      addTearDown(list.close);
      await list.load();
      final [first, second, ...] = list.state.items;

      await list.act(
        first.id,
        () => operators.approve(first.id),
        after: (account, failed) => null,
      );
      final renamed = account('renamed');
      await list.act(
        second.id,
        Future<void>.value,
        after: (account, failed) => renamed,
      );

      expect(list.state.items, hasLength(operatorPageSize - 1));
      expect(list.state.items, isNot(contains(first)));
      expect(list.state.items.first, renamed);
      expect(list.state.busy, isNull);
      await list.more();
      expect(
        gateway.calls.last,
        'waiting ${operatorPageSize - 1}',
        reason: 'the instance lists one fewer too',
      );
      expect(list.state.items, hasLength(operatorPageSize));
      expect(list.state.more, isFalse);
    });

    test('a failed action is the problem, and the account is as after '
        'it', () async {
      final anna = account('anna');
      gateway.add(anna);
      await cubit.load();

      OperatorFailed? seen;
      await cubit.act(
        anna.id,
        () => operators.suspend('id-nobody'),
        after: (account, failed) {
          seen = failed;
          return account;
        },
      );

      expect(seen, const OperatorFailed(OperatorProblem.notFound));
      expect(
        cubit.state.problem,
        const OperatorFailed(OperatorProblem.notFound),
      );
      expect(cubit.state.items, [anna]);
    });

    test('one action at a time', () async {
      final anna = account('anna');
      gateway.add(anna);
      await cubit.load();
      final release = Completer<void>();

      final first = cubit.act(
        anna.id,
        () => release.future,
        after: (account, failed) => account,
      );
      expect(cubit.state.busy, anna.id);
      var second = false;
      await cubit.act(
        anna.id,
        () async => second = true,
        after: (a, f) => a,
      );
      release.complete();
      await first;

      expect(second, isFalse);
      expect(cubit.state.busy, isNull);
    });
  });

  group('OperatorOverviewCubit', () {
    late FakeAssistantOperatorGateway assistants;
    late AssistantOperatorRepository assistantOperators;
    late OperatorOverviewCubit cubit;

    setUp(() {
      gateway
        ..add(account('anna', operates: true))
        ..add(account('ben', waitingSince: DateTime.utc(2026, 10, 24)))
        ..add(account('bea'));
      assistants = FakeAssistantOperatorGateway()
        ..set = const AssistantsSetUp(
          assistants: [
            SetUpAssistant(
              id: 'claude',
              name: 'Claude',
              protocol: 'anthropic',
              host: 'api.anthropic.com',
              model: 'claude-sonnet-5-5',
            ),
          ],
        )
        ..accounts.addAll({'id-bea': 'bea'});
      assistantOperators = AssistantOperatorRepository(assistants, gateway);
      cubit = OperatorOverviewCubit(operators, assistantOperators);
      addTearDown(() async {
        await cubit.close();
        await assistantOperators.dispose();
      });
    });

    test('counts who waits, operates and has an account, and the '
        'assistants set', () async {
      await cubit.load();

      expect(cubit.state.loading, isFalse);
      expect(
        cubit.state.counts,
        const OperatorCounts(waiting: 1, operators: 1, accounts: 3),
      );
      expect(cubit.state.setUp.assistants.single.id, 'claude');
      expect(cubit.state.setUp.people, 0);
    });

    test('counts anew after each change made on its screens', () async {
      await cubit.load();

      await operators.approve('id-ben');
      await assistantOperators.grant(
        accounts: ['id-bea'],
        assistants: ['claude'],
        budget: AssistantBudget.none,
      );
      await pumpEventQueue();

      expect(cubit.state.counts.waiting, 0);
      expect(cubit.state.setUp.people, 1);
    });

    test("reads nothing where the person doesn't operate the "
        'instance', () async {
      gateway.operates = false;

      await cubit.load();

      expect(
        cubit.state.unreadable,
        const OperatorFailed(OperatorProblem.notAllowed),
      );
    });
  });

  group('AccountSuggestionsCubit', () {
    late AccountSuggestionsCubit cubit;

    setUp(() {
      gateway
        ..add(account('anna', operates: true))
        ..add(account('annabel'))
        ..add(account('ben'));
      cubit = AccountSuggestionsCubit(operators.appointable);
      addTearDown(cubit.close);
    });

    test('suggests as typed, and matches only a handle there is', () async {
      await cubit.type('ann');

      expect(
        [for (final each in cubit.state.found) each.handle],
        [
          'annabel',
        ],
        reason: 'anna operates already',
      );
      expect(cubit.state.match, isNull, reason: 'only the start of one');

      await cubit.type('@Annabel ');
      expect(cubit.state.match?.id, 'id-annabel');

      await cubit.type('annabelle');
      expect(cubit.state.found, isEmpty);
      expect(cubit.state.match, isNull);
    });

    test('drops an answer come too late, and suggests nothing for nothing '
        'typed', () async {
      await Future.wait<void>([cubit.type('ann'), cubit.type('')]);

      expect(cubit.state.typed, '');
      expect(cubit.state.found, isEmpty);
    });

    test('a failure suggests nothing', () async {
      gateway.failing = const OperatorFailed(OperatorProblem.failed);

      await cubit.type('ann');

      expect(cubit.state.found, isEmpty);
      expect(cubit.state.match, isNull);
    });
  });
}
