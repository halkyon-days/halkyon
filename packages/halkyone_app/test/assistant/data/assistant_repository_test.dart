import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

// Who answers a person's question (Halkyon's ADR 0021, points 7 and
// 10): an assistant granted, through the instance, or their own key,
// directly; and the operator granting assistants to several people at once,
// with one budget each (points 2, 6, D58), suggesting only handles there are
// (D61).

const _claude = OfferedAssistant(
  id: 'claude',
  name: 'Claude',
  protocol: 'anthropic',
  host: 'api.anthropic.com',
  model: 'claude-sonnet-5-5',
);

const _own = OwnAssistant(
  id: 'own-1',
  name: 'My GPT',
  protocol: LlmProtocol.openai,
  model: 'gpt-5',
  apiKey: 'sk-own',
);

LlmRequest _request() => LlmRequest(
  messages: [
    LlmMessage.user(const [LlmText('What does 猫 mean?')]),
  ],
  maxOutputTokens: 400,
  system: 'You help with flashcards.',
  personId: 'person-1',
  effort: LlmEffort.high,
);

void main() {
  group('AssistantRepository', () {
    late FakeAssistantGateway gateway;
    late FakeLlmClient llm;
    late AssistantRepository repository;

    setUp(() {
      gateway = FakeAssistantGateway()
        ..offer = const AssistantsOffer(assistants: [_claude], ownKeys: true);
      llm = FakeLlmClient();
      repository = AssistantRepository(gateway, llm: llm);
      addTearDown(repository.dispose);
    });

    test('asks a granted assistant through the instance, by its ID, and '
        'never its provider directly', () async {
      final finished = LlmFinished(
        message: LlmMessage.assistant(const [LlmText('Cat.')]),
        stop: LlmStop.end,
        usage: const LlmUsage(inputTokens: 10, outputTokens: 2),
      );
      gateway.answers.add([const LlmTextDelta('Cat.'), finished]);

      final events = await repository
          .ask(const GrantedAssistant(_claude), _request())
          .toList();

      expect(events.last, same(finished));
      expect(gateway.asked.single.$1, 'claude');
      expect(gateway.asked.single.$2.effort, LlmEffort.high);
      expect(llm.sent, isEmpty);
    });

    test("asks a person's own assistant directly, with their key, without "
        'their ID, and never through the instance', () async {
      llm.replyText('Cat.');

      final events = await repository
          .ask(const PersonalAssistant(_own), _request())
          .toList();

      expect((events.last as LlmFinished).message.text, 'Cat.');
      final (endpoint, request) = llm.sent.single;
      expect(endpoint.protocol, LlmProtocol.openai);
      expect(endpoint.host, 'api.openai.com');
      expect(endpoint.model, 'gpt-5');
      expect(endpoint.apiKey, 'sk-own');
      expect(request.personId, isNull);
      expect(request.effort, isNull, reason: 'own keys choose no effort');
      expect(request.system, 'You help with flashcards.');
      expect(request.maxOutputTokens, 400);
      expect(gateway.calls, isEmpty);
    });

    test("a personal key's provider failing ends the answer as the app's "
        'failure', () async {
      llm.fail(LlmFailureKind.key);

      await expectLater(
        repository.ask(const PersonalAssistant(_own), _request()),
        emitsError(const AssistantFailed(AssistantProblem.providerKey)),
      );
    });

    test("an own assistant's address that isn't one fails before anything "
        'is sent', () async {
      const plain = OwnAssistant(
        id: 'own-2',
        name: 'Plain',
        protocol: LlmProtocol.openai,
        baseUrl: 'ftp://models.example.org',
        model: 'local',
        apiKey: 'sk-plain',
      );

      await expectLater(
        repository.ask(const PersonalAssistant(plain), _request()),
        emitsError(const AssistantFailed(AssistantProblem.providerFailed)),
      );
      expect(llm.sent, isEmpty);
    });

    test('agreeing records it and tells what shows the assistants', () async {
      final changed = expectLater(repository.changes, emits(null));

      await repository.agree('claude');

      await changed;
      expect((await repository.offered()).assistants.single.agreed, isTrue);
    });

    test('agreeing to an assistant not granted fails, and changes '
        'nothing', () async {
      var changes = 0;
      repository.changes.listen((_) => changes++);

      await expectLater(
        repository.agree('gpt'),
        throwsA(const AssistantFailed(AssistantProblem.notGranted)),
      );
      await pumpEventQueue();
      expect(changes, 0);
    });

    test("dispose closes the personal keys' HTTP client", () async {
      await repository.dispose();
      expect(llm.closed, isTrue);
    });
  });

  group('the effort a question may ask at, and its ceiling (D63)', () {
    const thinking = OfferedAssistant(
      id: 'opus',
      name: 'Opus',
      protocol: 'anthropic',
      host: 'api.anthropic.com',
      model: 'claude-opus-5-5',
      effort: LlmEffort.low,
      efforts: [LlmEffort.low, LlmEffort.medium, LlmEffort.high],
    );

    test("a granted assistant offers the operator's range, its default "
        'first', () {
      const choice = GrantedAssistant(thinking);
      expect(choice.efforts, [LlmEffort.low, LlmEffort.medium, LlmEffort.high]);
      expect(choice.effort, LlmEffort.low);
    });

    test('a question asks for the ceiling of its effort, else of the '
        "assistant's", () {
      const choice = GrantedAssistant(thinking);
      expect(choice.outputCeilingAt(LlmEffort.high), 16384);
      expect(choice.outputCeilingAt(null), LlmEffort.low.outputCeiling);
    });

    test("one without an effort asks for the models' default ceiling", () {
      const choice = GrantedAssistant(_claude);
      expect(choice.efforts, isEmpty);
      expect(choice.effort, isNull);
      expect(choice.outputCeilingAt(null), LlmEffort.defaultOutputCeiling);
    });

    test('an own key offers no effort and asks for the small ceiling it '
        'always had, whatever its model allows', () {
      const choice = PersonalAssistant(_own);
      expect(choice.efforts, isEmpty);
      expect(choice.effort, isNull);
      expect(choice.outputCeilingAt(LlmEffort.max), 4096);
    });
  });

  group('AssistantOperatorRepository', () {
    const anna = 'account-anna';
    const annabel = 'account-annabel';
    const ben = 'account-ben';
    late FakeAssistantOperatorGateway gateway;
    late FakeInstanceOperatorGateway accounts;
    late AssistantOperatorRepository repository;

    const budget = AssistantBudget(dailyCostMicros: 1000000);

    setUp(() {
      gateway = FakeAssistantOperatorGateway()
        ..set = const AssistantsSetUp(
          assistants: [
            SetUpAssistant(
              id: 'claude',
              name: 'Claude',
              protocol: 'anthropic',
              host: 'api.anthropic.com',
              model: 'claude-sonnet-5-5',
              priceInput: 3,
              priceOutput: 15,
            ),
            SetUpAssistant(
              id: 'opus',
              name: 'Opus',
              protocol: 'anthropic',
              host: 'api.anthropic.com',
              model: 'claude-opus-5-5',
            ),
          ],
        )
        ..accounts.addAll({anna: 'Anna', annabel: 'annabel', ben: 'ben'});
      accounts = FakeInstanceOperatorGateway()
        ..operates = true
        ..add(OperatedAccount(id: anna, handle: 'Anna', since: DateTime(2026)))
        ..add(
          OperatedAccount(
            id: annabel,
            handle: 'annabel',
            since: DateTime(2026),
          ),
        )
        ..add(
          OperatedAccount(
            id: 'account-anders',
            handle: 'anders',
            since: DateTime(2026),
            waitingSince: DateTime(2026),
          ),
        )
        ..add(OperatedAccount(id: 'account-none', since: DateTime(2026)));
      repository = AssistantOperatorRepository(gateway, accounts);
      addTearDown(repository.dispose);
    });

    test('grants several people several assistants at once, each the same '
        'budget, and tells the screens', () async {
      final changed = expectLater(repository.changes, emits(null));

      await repository.grant(
        accounts: [anna, ben],
        assistants: ['claude', 'opus'],
        budget: budget,
      );

      await changed;
      for (final account in [anna, ben]) {
        final grantee = gateway.people[account]!;
        expect(
          [for (final grant in grantee.grants) grant.assistant],
          ['claude', 'opus'],
        );
        expect(grantee.budget, budget);
      }
    });

    test('suggests approved accounts whose handle starts as typed, an @ and '
        'its case left out, at most as many as asked', () async {
      expect(
        [for (final account in await repository.grantable(' @AN ')) account.id],
        [anna, annabel],
        reason: 'anders waits, and an account without a handle is none',
      );
      expect(await repository.grantable('an', count: 1), hasLength(1));
      expect(await repository.grantable('bob'), isEmpty);
    });

    test('suggests nothing for nothing typed, and asks nothing', () async {
      for (final typed in ['', ' ', '@']) {
        expect(await repository.grantable(typed), isEmpty, reason: typed);
      }
      expect(accounts.calls, isEmpty);
    });

    test('reads the people a grant would replace the budget of; none asked, '
        'none read', () async {
      await repository.grant(
        accounts: [anna],
        assistants: ['claude'],
        budget: budget,
      );

      final asked = gateway.calls.length;
      expect(await repository.granteesOf(const []), isEmpty);
      expect(gateway.calls, hasLength(asked));
      expect(
        [
          for (final grantee in await repository.granteesOf([anna, ben]))
            grantee.account,
        ],
        [anna],
      );
    });

    test('reads the people granted by the start of their handle, an @ left '
        'out, a page from where the last ended', () async {
      await repository.grantees(' @an', offset: 50);

      expect(gateway.calls.single, 'grantees an 50');
    });

    test("the instance's refusals pass through, and change nothing", () async {
      var changes = 0;
      repository.changes.listen((_) => changes++);

      await expectLater(
        repository.grant(
          accounts: [anna],
          assistants: ['gpt'],
          budget: AssistantBudget.none,
        ),
        throwsA(const OperatorFailed(OperatorProblem.assistantNotSet)),
      );
      await expectLater(
        repository.change(
          account: anna,
          assistants: ['claude'],
          budget: const AssistantBudget(monthlyTokens: -1),
        ),
        throwsA(const OperatorFailed(OperatorProblem.invalidLimit)),
      );
      await expectLater(
        repository.grant(
          accounts: [anna, 'account-gone'],
          assistants: ['claude'],
          budget: AssistantBudget.none,
        ),
        throwsA(const OperatorFailed(OperatorProblem.notFound)),
      );
      await expectLater(
        repository.revoke(ben),
        throwsA(const OperatorFailed(OperatorProblem.notFound)),
      );
      await pumpEventQueue();
      expect(changes, 0);
      expect(gateway.people, isEmpty);
    });

    test('changing keeps the agreements of the assistants kept; taking back '
        'removes every one and the budget', () async {
      await repository.grant(
        accounts: [anna],
        assistants: ['claude', 'opus'],
        budget: budget,
      );
      final agreed = DateTime.utc(2026, 10, 25);
      gateway.people[anna] = AssistantGrantee(
        account: anna,
        handle: 'Anna',
        grants: [
          for (final grant in gateway.people[anna]!.grants)
            AssistantGrant(
              assistant: grant.assistant,
              grantedAt: grant.grantedAt,
              agreedAt: agreed,
            ),
        ],
        budget: budget,
      );

      await repository.change(
        account: anna,
        assistants: ['opus'],
        budget: AssistantBudget.none,
      );
      final changed = gateway.people[anna]!;
      expect(changed.grants.single.assistant, 'opus');
      expect(changed.grants.single.agreedAt, agreed);
      expect(changed.budget, AssistantBudget.none);

      await repository.revoke(anna);
      expect(gateway.people, isEmpty);
    });

    test('asks the figures of the UTC month a moment is in', () async {
      await repository.figures(DateTime.utc(2026, 10, 31, 23, 30));
      await repository.figures(DateTime.utc(2026, 11));

      expect(gateway.calls, [
        'figures ${DateTime.utc(2026, 10).toIso8601String()}',
        'figures ${DateTime.utc(2026, 11).toIso8601String()}',
      ]);
    });
  });
}
