import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart'
    hide AssistantGrantee, AssistantUse, AssistantsSetUp;
import 'package:halkyone_base_client/halkyone_base_client.dart'
    as protocol
    show AssistantGrantee, AssistantUse, AssistantsSetUp;
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// An instance's assistants as the network shows them: Claude granted to
/// the person, with a budget partly used; or each call refuses as [refusals] says, by its
/// endpoint and method. Asking streams over a WebSocket, which this can't
/// fake: `eventsOf` is tested on its own.
final class _Instance() {
  static final anna = UuidValue.withValidation(
    '0191f0c4-1111-7000-8000-000000000001',
  );

  /// What each call refuses with: an HTTP status, or the module's
  /// exception.
  final refusals = <String, Object>{};

  /// What each call sent, by its endpoint and method.
  final bodies = <String, String>{};

  static final figures = [
    AssistantMonthFigures(
      account: anna,
      handle: 'anna',
      assistant: 'claude',
      month: DateTime.utc(2026, 10),
      requests: 3,
      inputTokens: 1200,
      outputTokens: 300,
      costMicros: 8100,
    ),
  ];

  static Object? _answer(String call) => switch (call) {
    'halkyone_base.assistant/offered' => AssistantsOffered(
      assistants: [
        AssistantOffer(
          id: 'claude',
          name: 'Claude',
          protocol: 'anthropic',
          host: 'api.anthropic.com',
          model: 'claude-sonnet-5-5',
          images: true,
          agreedAt: DateTime.utc(2026, 10, 25, 9),
          effort: AssistantEffort.medium,
          efforts: [AssistantEffort.low, AssistantEffort.medium],
          strength: 2,
        ),
      ],
      ownKeys: true,
      currency: 'EUR',
      budget: AssistantLimits(dailyCostMicros: 1000000, monthlyTokens: 50000),
      usedToday: protocol.AssistantUse(costMicros: 8100, tokens: 1500),
      usedThisMonth: protocol.AssistantUse(costMicros: 8100, tokens: 1500),
    ).toJson(),
    'halkyone_base.assistantOperator/setUp' => protocol.AssistantsSetUp(
      assistants: [
        AssistantInfo(
          id: 'claude',
          name: 'Claude',
          protocol: 'anthropic',
          host: 'api.anthropic.com',
          model: 'claude-sonnet-5-5',
          images: true,
          priceInput: 3,
          priceOutput: 15,
          effort: AssistantEffort.medium,
          maxEffort: AssistantEffort.high,
        ),
        AssistantInfo(
          id: 'local',
          name: 'Local',
          protocol: 'openai',
          host: 'models.example.org',
          model: 'qwen',
          images: false,
        ),
      ],
      currency: 'EUR',
      ownKeys: false,
      people: 1,
    ).toJson(),
    'halkyone_base.assistantOperator/grantees' ||
    'halkyone_base.assistantOperator/granteesOf' => [
      protocol.AssistantGrantee(
        account: anna,
        handle: 'anna',
        assistants: [
          AssistantGranted(
            assistant: 'claude',
            assistantSet: true,
            grantedAt: DateTime.utc(2026, 10, 20),
            agreedAt: DateTime.utc(2026, 10, 21),
          ),
          AssistantGranted(
            assistant: 'local',
            assistantSet: false,
            grantedAt: DateTime.utc(2026, 10, 20),
          ),
        ],
        budget: AssistantLimits(monthlyTokens: 2000000),
        usedToday: protocol.AssistantUse(costMicros: 0, tokens: 300),
        usedThisMonth: protocol.AssistantUse(costMicros: 900, tokens: 1500),
      ).toJson(),
    ],
    'halkyone_base.assistant/figures' ||
    'halkyone_base.assistantOperator/figures' => [
      for (final each in figures) each.toJson(),
    ],
    _ => null,
  };

  http.Client client() => MockClient((request) async {
    final call = request.url.path.substring(1);
    bodies[call] = request.body;
    if (refusals[call] case final refusal?) {
      return switch (refusal) {
        final int status => http.Response('', status),
        final AssistantRefusedException refused => http.Response(
          jsonEncode({
            'className': 'halkyone_base.AssistantRefusedException',
            'data': refused.toJson(),
          }),
          400,
        ),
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
      'halkyone_base.assistant/agree' ||
      'halkyone_base.assistantOperator/grant' ||
      'halkyone_base.assistantOperator/change' ||
      'halkyone_base.assistantOperator/revoke' => http.Response('null', 200),
      _ when _answer(call) != null => http.Response(
        jsonEncode(_answer(call)),
        200,
      ),
      _ => http.Response('', 404),
    };
  });
}

/// What a person's and an operator's apps ask of the module's assistants
/// (Halkyon's ADR 0021, step 2), and its refusals in the app's terms.
void main() {
  late _Instance instance;
  late BaseClient app;

  setUp(() {
    instance = _Instance();
    app = BaseClient(
      'https://learn.example.org/',
      httpClientOverride: instance.client(),
    );
    addTearDown(app.close);
  });

  group('the person', () {
    late ServerpodAssistantGateway gateway;

    setUp(() => gateway = ServerpodAssistantGateway(app.modules));

    test('reads what is offered, with its efforts, and the budget with '
        'what is left', () async {
      final offer = await gateway.offered();

      expect(
        offer,
        AssistantsOffer(
          assistants: [
            OfferedAssistant(
              id: 'claude',
              name: 'Claude',
              protocol: 'anthropic',
              host: 'api.anthropic.com',
              model: 'claude-sonnet-5-5',
              images: true,
              agreedAt: DateTime.utc(2026, 10, 25, 9),
              effort: LlmEffort.medium,
              efforts: [LlmEffort.low, LlmEffort.medium],
              strength: 2,
            ),
          ],
          ownKeys: true,
          currency: 'EUR',
          budget: const AssistantBudget(
            dailyCostMicros: 1000000,
            monthlyTokens: 50000,
          ),
          usedToday: const BudgetUse(costMicros: 8100, tokens: 1500),
          usedThisMonth: const BudgetUse(costMicros: 8100, tokens: 1500),
        ),
      );
      expect(offer.left, [
        (
          unit: AssistantLimitUnit.money,
          daily: true,
          limit: 1000000,
          left: 991900,
        ),
        (
          unit: AssistantLimitUnit.tokens,
          daily: false,
          limit: 50000,
          left: 48500,
        ),
      ]);
    });

    test("agrees by the assistant's ID, and reads its own figures", () async {
      await gateway.agree('claude');
      expect(
        jsonDecode(instance.bodies['halkyone_base.assistant/agree']!),
        {'assistant': 'claude'},
      );

      expect(await gateway.figures(), [
        AssistantUse(
          assistant: 'claude',
          month: DateTime.utc(2026, 10),
          requests: 3,
          inputTokens: 1200,
          outputTokens: 300,
          costMicros: 8100,
          account: '${_Instance.anna}',
          handle: 'anna',
        ),
      ]);
    });

    test("the instance's refusals, in the app's terms", () async {
      final resets = DateTime.utc(2026, 10, 26);
      instance.refusals['halkyone_base.assistant/agree'] =
          AssistantRefusedException(
            refusal: AssistantRefusal.notGranted,
            resetsAt: resets,
          );
      await expectLater(
        gateway.agree('gpt'),
        throwsA(
          AssistantFailed(AssistantProblem.notGranted, resetsAt: resets),
        ),
      );
    });

    test('without the scope or a session, not allowed; out of reach, '
        'failed', () async {
      for (final (status, problem) in [
        (401, AssistantProblem.notAllowed),
        (403, AssistantProblem.notAllowed),
        (500, AssistantProblem.failed),
      ]) {
        instance.refusals['halkyone_base.assistant/offered'] = status;
        await expectLater(
          gateway.offered(),
          throwsA(AssistantFailed(problem)),
          reason: '$status',
        );
      }
    });
  });

  group('the operator', () {
    late ServerpodAssistantOperatorGateway gateway;

    setUp(() => gateway = ServerpodAssistantOperatorGateway(app.modules));

    test('reads the assistants set, priced or not, with their efforts, '
        'without keys', () async {
      final setUp = await gateway.setUp();

      expect(setUp.currency, 'EUR');
      expect(setUp.ownKeys, isFalse);
      expect(setUp.people, 1);
      expect(setUp.named('claude')?.priced, isTrue);
      expect(setUp.named('claude')?.effort, LlmEffort.medium);
      expect(setUp.named('claude')?.maxEffort, LlmEffort.high);
      expect(setUp.named('local')?.priced, isFalse);
      expect(setUp.named('local')?.effort, isNull);
      expect(setUp.named('gpt'), isNull);
    });

    test('reads the people granted, a page by the start of their handle, '
        'with their budget and use', () async {
      final grantees = await gateway.grantees(startingWith: 'an', offset: 50);

      expect(grantees, [
        AssistantGrantee(
          account: '${_Instance.anna}',
          handle: 'anna',
          grants: [
            AssistantGrant(
              assistant: 'claude',
              grantedAt: DateTime.utc(2026, 10, 20),
              agreedAt: DateTime.utc(2026, 10, 21),
            ),
            AssistantGrant(
              assistant: 'local',
              assistantSet: false,
              grantedAt: DateTime.utc(2026, 10, 20),
            ),
          ],
          budget: const AssistantBudget(monthlyTokens: 2000000),
          usedToday: const BudgetUse(tokens: 300),
          usedThisMonth: const BudgetUse(costMicros: 900, tokens: 1500),
        ),
      ]);
      expect(
        jsonDecode(
          instance.bodies['halkyone_base.assistantOperator/grantees']!,
        ),
        {'startingWith': 'an', 'offset': 50},
      );

      await gateway.granteesOf(['${_Instance.anna}']);
      expect(
        jsonDecode(
          instance.bodies['halkyone_base.assistantOperator/granteesOf']!,
        ),
        {
          'accounts': ['${_Instance.anna}'],
        },
      );
    });

    test('grants several at once, changes and takes back by account ID, '
        'and asks a month in UTC', () async {
      final anna = '${_Instance.anna}';
      await gateway.grant(
        accounts: [anna],
        assistants: ['claude', 'local'],
        budget: const AssistantBudget(dailyCostMicros: 1000000),
      );
      await gateway.change(
        account: anna,
        assistants: ['claude'],
        budget: AssistantBudget.none,
      );
      await gateway.revoke(anna);
      await gateway.figures(DateTime.utc(2026, 10));

      expect(
        jsonDecode(instance.bodies['halkyone_base.assistantOperator/grant']!),
        {
          'accounts': [anna],
          'assistants': ['claude', 'local'],
          'budget': {
            '__className__': 'halkyone_base.AssistantLimits',
            'dailyCostMicros': 1000000,
          },
        },
      );
      expect(
        jsonDecode(instance.bodies['halkyone_base.assistantOperator/change']!),
        {
          'account': anna,
          'assistants': ['claude'],
          'budget': {'__className__': 'halkyone_base.AssistantLimits'},
        },
      );
      expect(
        jsonDecode(instance.bodies['halkyone_base.assistantOperator/revoke']!),
        {'account': anna},
      );
      expect(
        jsonDecode(instance.bodies['halkyone_base.assistantOperator/figures']!),
        {'month': '2026-10-01T00:00:00.000Z'},
      );
    });

    test("an account ID that isn't one fails, and nothing is sent", () async {
      await expectLater(
        gateway.revoke('anna'),
        throwsA(const OperatorFailed(OperatorProblem.failed)),
      );
      expect(instance.bodies, isEmpty);
    });

    test("the instance's refusals, in the app's terms", () async {
      for (final (refusal, problem) in [
        (OperatorRefusal.notFound, OperatorProblem.notFound),
        (OperatorRefusal.assistantNotSet, OperatorProblem.assistantNotSet),
        (OperatorRefusal.invalidLimit, OperatorProblem.invalidLimit),
      ]) {
        instance.refusals['halkyone_base.assistantOperator/grant'] =
            OperatorRefusedException(reason: refusal);
        await expectLater(
          gateway.grant(
            accounts: ['${_Instance.anna}'],
            assistants: ['claude'],
            budget: AssistantBudget.none,
          ),
          throwsA(OperatorFailed(problem)),
          reason: refusal.name,
        );
      }
    });

    test("someone who doesn't operate the instance is not allowed", () async {
      for (final status in [401, 403]) {
        instance.refusals['halkyone_base.assistantOperator/grantees'] = status;
        await expectLater(
          gateway.grantees(startingWith: '', offset: 0),
          throwsA(const OperatorFailed(OperatorProblem.notAllowed)),
          reason: '$status',
        );
      }
    });
  });
}
