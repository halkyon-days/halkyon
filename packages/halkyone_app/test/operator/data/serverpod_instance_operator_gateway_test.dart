import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart'
    hide OperatorCounts;
import 'package:halkyone_base_client/halkyone_base_client.dart'
    as protocol
    show OperatorCounts;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// An instance's halkyone_base as the network shows it to an operator: two
/// accounts, one waiting; or each call refuses as [refusals] says, by its
/// endpoint and method.
final class _Instance() {
  static final anna = UuidValue.withValidation(
    '0191f0c4-1111-7000-8000-000000000001',
  );
  static final ben = UuidValue.withValidation(
    '0191f0c4-2222-7000-8000-000000000002',
  );

  /// What each call refuses with: an HTTP status, or the module's
  /// exception.
  final refusals = <String, Object>{};

  /// What each call sent, by its endpoint and method.
  final bodies = <String, String>{};

  /// How many accounts wait; null as for someone who doesn't operate.
  int? waiting = 1;

  static final overviews = [
    AccountOverview(
      account: anna,
      handle: 'anna',
      since: DateTime.utc(2026, 10),
      isOperator: true,
      suspended: false,
    ),
    AccountOverview(
      account: ben,
      since: DateTime.utc(2026, 10, 24),
      isOperator: false,
      waitingSince: DateTime.utc(2026, 10, 24, 9),
      words: ['abandon', 'ability', 'able', 'about'],
      suspended: false,
    ),
  ];

  http.Client client() => MockClient((request) async {
    final call = request.url.path.substring(1);
    bodies[call] = request.body;
    if (refusals[call] case final refusal?) {
      return switch (refusal) {
        final int status => http.Response('', status),
        final OperatorRefusedException refused => http.Response(
          jsonEncode({
            'className': 'halkyone_base.OperatorRefusedException',
            'data': refused.toJson(),
          }),
          400,
        ),
        _ => throw ArgumentError.value(refusal),
      };
    }
    return switch (call) {
      'halkyone_base.account/operating' => http.Response(
        jsonEncode(waiting),
        200,
      ),
      'halkyone_base.instanceOperator/counts' => http.Response(
        jsonEncode(
          protocol.OperatorCounts(waiting: 1, operators: 1, accounts: 2),
        ),
        200,
      ),
      'halkyone_base.instanceOperator/waiting' ||
      'halkyone_base.instanceOperator/accounts' ||
      'halkyone_base.instanceOperator/operators' => http.Response(
        jsonEncode([for (final each in overviews) each.toJson()]),
        200,
      ),
      'halkyone_base.instanceOperator/approve' ||
      'halkyone_base.instanceOperator/refuse' ||
      'halkyone_base.instanceOperator/suspend' ||
      'halkyone_base.instanceOperator/appoint' ||
      'halkyone_base.instanceOperator/takeBack' => http.Response('null', 200),
      _ => http.Response('', 404),
    };
  });
}

Matcher failsWith(OperatorProblem problem) => throwsA(OperatorFailed(problem));

/// What an operator's app asks of the module (Halkyon's ADR 0021,
/// D21 to D24, D34), and its refusals in the app's terms.
void main() {
  late _Instance instance;
  late BaseClient app;
  late ServerpodInstanceOperatorGateway gateway;

  setUp(() {
    instance = _Instance();
    app = BaseClient(
      'https://learn.example.org/',
      httpClientOverride: instance.client(),
    );
    gateway = ServerpodInstanceOperatorGateway(app.modules);
    addTearDown(app.close);
  });

  test('counts the accounts that wait; null for someone who operates '
      'nothing', () async {
    expect(await gateway.operating(), 1);

    instance.waiting = null;
    expect(await gateway.operating(), isNull);
  });

  test('reads accounts as the instance knows them, words while they wait, '
      'and never more', () async {
    final waiting = await gateway.waiting(offset: 0);

    expect(waiting, [
      OperatedAccount(
        id: '${_Instance.anna}',
        handle: 'anna',
        since: DateTime.utc(2026, 10),
        isOperator: true,
      ),
      OperatedAccount(
        id: '${_Instance.ben}',
        since: DateTime.utc(2026, 10, 24),
        waitingSince: DateTime.utc(2026, 10, 24, 9),
        words: const ['abandon', 'ability', 'able', 'about'],
      ),
    ]);
    expect(waiting.last.waits, isTrue);
    expect(waiting.first.waits, isFalse);
    expect(await gateway.operators(), waiting);
    expect(await gateway.accountsStartingWith('an', offset: 50), waiting);
    expect(
      jsonDecode(instance.bodies['halkyone_base.instanceOperator/accounts']!),
      {'startingWith': 'an', 'offset': 50},
    );
  });

  test('reads a page of those waiting from where the last ended, and how '
      'many there are of each', () async {
    await gateway.waiting(offset: 100);
    expect(
      jsonDecode(instance.bodies['halkyone_base.instanceOperator/waiting']!),
      {'offset': 100},
    );

    expect(
      await gateway.counts(),
      const OperatorCounts(waiting: 1, operators: 1, accounts: 2),
    );
  });

  test('names accounts by their ID, and an operator to be by handle', () async {
    final ben = '${_Instance.ben}';
    await gateway.approve(ben);
    await gateway.refuse(ben);
    await gateway.suspend(ben);
    await gateway.takeBack(ben);
    await gateway.appoint('ben');

    for (final call in ['approve', 'refuse', 'suspend', 'takeBack']) {
      expect(
        jsonDecode(instance.bodies['halkyone_base.instanceOperator/$call']!),
        {'account': ben},
        reason: call,
      );
    }
    expect(
      jsonDecode(instance.bodies['halkyone_base.instanceOperator/appoint']!),
      {'handle': 'ben'},
    );
  });

  test("an account ID that isn't one fails, and nothing is sent", () async {
    await expectLater(
      gateway.approve('ben'),
      failsWith(OperatorProblem.failed),
    );
    expect(instance.bodies, isEmpty);
  });

  test("the instance's refusals, in the app's terms", () async {
    for (final (refusal, problem) in [
      (OperatorRefusal.notFound, OperatorProblem.notFound),
      (OperatorRefusal.isOperator, OperatorProblem.isOperator),
      (OperatorRefusal.lastOperator, OperatorProblem.lastOperator),
      (OperatorRefusal.assistantNotSet, OperatorProblem.assistantNotSet),
      (OperatorRefusal.invalidLimit, OperatorProblem.invalidLimit),
    ]) {
      instance.refusals['halkyone_base.instanceOperator/suspend'] =
          OperatorRefusedException(reason: refusal);
      await expectLater(
        gateway.suspend('${_Instance.ben}'),
        failsWith(problem),
      );
    }
  });

  test("someone who doesn't operate the instance, or no longer, is not "
      'allowed: without the scope, or without a session', () async {
    instance.refusals['halkyone_base.instanceOperator/waiting'] = 403;
    await expectLater(
      gateway.waiting(offset: 0),
      failsWith(OperatorProblem.notAllowed),
    );

    instance.refusals['halkyone_base.instanceOperator/waiting'] = 401;
    await expectLater(
      gateway.waiting(offset: 0),
      failsWith(OperatorProblem.notAllowed),
    );
  });

  test('an instance out of reach or failing fails, and says no more', () async {
    instance.refusals['halkyone_base.instanceOperator/approve'] = 500;
    await expectLater(
      gateway.approve('${_Instance.ben}'),
      failsWith(OperatorProblem.failed),
    );
  });
}
