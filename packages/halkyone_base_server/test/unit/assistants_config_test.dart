import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:serverpod/serverpod.dart' show UuidValue;
import 'package:test/test.dart';

void main() {
  final idKey = 'i' * assistantIdKeyMinLength;
  final claude = {
    'ASSISTANTS': 'claude',
    'ASSISTANT_ID_KEY': idKey,
    'ASSISTANT_CLAUDE_NAME': 'Claude Sonnet',
    'ASSISTANT_CLAUDE_PROTOCOL': 'anthropic',
    'ASSISTANT_CLAUDE_MODEL': 'claude-sonnet-5-5',
    'ASSISTANT_CLAUDE_KEY': 'sk-ant-key',
  };

  Matcher refusedNaming(String text) => throwsA(
    isA<StateError>().having(
      (error) => error.message,
      'message',
      contains(text),
    ),
  );

  group("The operator's assistants (deploy/assistants.env, ADR 0021, D37)", () {
    test('none set: no assistant, no personal keys', () {
      final assistants = assistantsFrom(<String, String>{}.get);
      expect(assistants.all, isEmpty);
      expect(assistants.ownKeys, isFalse);
      expect(assistants.currency, 'USD');
      expect(assistants.idKey, isNull);
    });

    test('empty values count as unset, as Compose passes them on', () {
      expect(
        assistantsFrom({'ASSISTANTS': '', 'ASSISTANT_OWN_KEYS': ''}.get).all,
        isEmpty,
      );
    });

    test('one is read with its name, protocol, model and key, on the '
        "provider's own address", () {
      final assistant = assistantsFrom(claude.get).all.single;
      expect(assistant.id, 'claude');
      expect(assistant.name, 'Claude Sonnet');
      expect(assistant.endpoint.protocol, LlmProtocol.anthropic);
      expect(assistant.endpoint.model, 'claude-sonnet-5-5');
      expect(assistant.endpoint.apiKey, 'sk-ant-key');
      expect(
        assistant.endpoint.baseUrl,
        Uri.parse('https://api.anthropic.com'),
      );
      expect(assistant.images, isFalse);
      expect(assistant.prices, isNull);
    });

    test('several, in the order listed, by comma or space, whatever their '
        'case; a name defaults to the ID', () {
      final assistants = assistantsFrom(
        {
          ...claude,
          'ASSISTANTS': ' Claude, gpt  local ',
          'ASSISTANT_GPT_PROTOCOL': 'openai-responses',
          'ASSISTANT_GPT_MODEL': 'gpt-6-astra',
          'ASSISTANT_GPT_KEY': 'sk-key',
          'ASSISTANT_LOCAL_PROTOCOL': 'openai',
          'ASSISTANT_LOCAL_BASE_URL': 'http://ollama:11434/v1',
          'ASSISTANT_LOCAL_MODEL': 'qwen3:8b',
        }.get,
      );
      expect(
        [for (final a in assistants.all) a.id],
        ['claude', 'gpt', 'local'],
      );
      expect(assistants.named('gpt')!.name, 'gpt');
      expect(
        assistants.named('gpt')!.endpoint.protocol,
        LlmProtocol.openaiResponses,
      );
      expect(assistants.named('local')!.endpoint.apiKey, '');
      expect(
        assistants.named('local')!.endpoint.baseUrl,
        Uri.parse('http://ollama:11434/v1'),
      );
      expect(assistants.named('nobody'), isNull);
    });

    test('images and personal keys only where on', () {
      final assistants = assistantsFrom(
        {
          ...claude,
          'ASSISTANT_CLAUDE_IMAGES': 'on',
          'ASSISTANT_OWN_KEYS': 'ON',
        }.get,
      );
      expect(assistants.all.single.images, isTrue);
      expect(assistants.ownKeys, isTrue);
      expect(
        assistantsFrom({...claude, 'ASSISTANT_CLAUDE_IMAGES': 'off'}.get)
            .all
            .single
            .images,
        isFalse,
      );
      expect(assistantsFrom({'ASSISTANT_OWN_KEYS': 'on'}.get).ownKeys, isTrue);
    });

    test('prices per million tokens, both or none, in the currency set '
        '(D38)', () {
      final assistants = assistantsFrom(
        {
          ...claude,
          'ASSISTANT_CLAUDE_PRICE_INPUT': '3',
          'ASSISTANT_CLAUDE_PRICE_OUTPUT': '15.50',
          'ASSISTANT_CURRENCY': 'eur',
        }.get,
      );
      final prices = assistants.all.single.prices!;
      expect((prices.input, prices.output), (3.0, 15.5));
      expect(assistants.currency, 'EUR');
      // 1,000 input tokens at 3 and 200 output at 15.50 per million:
      // 0.003 + 0.0031, in millionths.
      expect(prices.costMicros(inputTokens: 1000, outputTokens: 200), 6100);
    });

    group('how strong each is, as 1 to 3 bars beside its name (D71, the '
        "developer's, 27 Nov 2026)", () {
      Map<String, String> three({
        Map<String, String> extra = const {},
      }) => {
        'ASSISTANTS': 'haiku, sonnet, opus',
        'ASSISTANT_ID_KEY': idKey,
        for (final (id, model, input, output) in [
          ('HAIKU', 'claude-haiku-5-5', '1', '5'),
          ('SONNET', 'claude-sonnet-5-5', '3', '15'),
          ('OPUS', 'claude-opus-5-5', '5', '25'),
        ]) ...{
          'ASSISTANT_${id}_PROTOCOL': 'anthropic',
          'ASSISTANT_${id}_MODEL': model,
          'ASSISTANT_${id}_KEY': 'k',
          'ASSISTANT_${id}_PRICE_INPUT': input,
          'ASSISTANT_${id}_PRICE_OUTPUT': output,
        },
        ...extra,
      };
      List<int?> strengths(Assistants assistants) => [
        for (final assistant in assistants.all)
          assistants.strengthOf(assistant),
      ];

      test("the operator's tier where set", () {
        expect(
          strengths(
            assistantsFrom(
              three(
                extra: {
                  'ASSISTANT_HAIKU_TIER': '2',
                  'ASSISTANT_SONNET_TIER': '2',
                  'ASSISTANT_OPUS_TIER': '3',
                },
              ).get,
            ),
          ),
          [2, 2, 3],
        );
      });

      test('else by price, the cheapest 1 and the dearest 3, among every '
          'assistant priced', () {
        expect(strengths(assistantsFrom(three().get)), [1, 2, 3]);
        final two = three()..['ASSISTANTS'] = 'haiku, opus';
        expect(strengths(assistantsFrom(two.get)), [1, 3]);
      });

      test('none for one unpriced, or priced alone, or all priced alike', () {
        final unpriced = three()
          ..remove('ASSISTANT_OPUS_PRICE_INPUT')
          ..remove('ASSISTANT_OPUS_PRICE_OUTPUT');
        expect(strengths(assistantsFrom(unpriced.get)), [1, 3, null]);
        expect(strengths(assistantsFrom(claude.get)), [null]);
        final alike = three(
          extra: {
            'ASSISTANT_OPUS_PRICE_INPUT': '1',
            'ASSISTANT_OPUS_PRICE_OUTPUT': '5',
          },
        )..['ASSISTANTS'] = 'haiku, opus';
        expect(strengths(assistantsFrom(alike.get)), [null, null]);
      });

      test('a tier that is no 1, 2 or 3 is refused', () {
        for (final tier in ['0', '4', 'high', '1.5']) {
          expect(
            () =>
                assistantsFrom({...claude, 'ASSISTANT_CLAUDE_TIER': tier}.get),
            refusedNaming('ASSISTANT_CLAUDE_TIER'),
            reason: tier,
          );
        }
      });
    });

    test("the effort: the operator's default and highest level, by "
        "Anthropic's names, whatever their case (D63)", () {
      final assistant = assistantsFrom(
        {
          ...claude,
          'ASSISTANT_CLAUDE_EFFORT': 'Medium',
          'ASSISTANT_CLAUDE_MAX_EFFORT': 'xhigh',
        }.get,
      ).all.single;
      expect(assistant.effort, LlmEffort.medium);
      expect(assistant.efforts, [
        LlmEffort.low,
        LlmEffort.medium,
        LlmEffort.high,
        LlmEffort.xhigh,
      ]);
    });

    test("a default alone is the highest too; none: the model's own, and "
        'none to choose', () {
      final fixed = assistantsFrom(
        {...claude, 'ASSISTANT_CLAUDE_EFFORT': 'high'}.get,
      ).all.single;
      expect(fixed.effort, LlmEffort.high);
      expect(fixed.efforts, [LlmEffort.low, LlmEffort.medium, LlmEffort.high]);
      final own = assistantsFrom(claude.get).all.single;
      expect(own.effort, isNull);
      expect(own.efforts, isEmpty);
    });

    group('refuse what would go wrong later, so the server stops', () {
      test('an ID that is no name of a variable', () {
        expect(
          () => assistantsFrom({...claude, 'ASSISTANTS': 'claude, gpt-4'}.get),
          refusedNaming('gpt-4'),
        );
      });

      test('an ID twice', () {
        expect(
          () => assistantsFrom({...claude, 'ASSISTANTS': 'claude claude'}.get),
          refusedNaming('twice'),
        );
      });

      test('a protocol missing or unknown, naming those there are', () {
        expect(
          () => assistantsFrom(
            ({...claude}..remove('ASSISTANT_CLAUDE_PROTOCOL')).get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_PROTOCOL'),
        );
        expect(
          () => assistantsFrom(
            {...claude, 'ASSISTANT_CLAUDE_PROTOCOL': 'claude'}.get,
          ),
          refusedNaming('anthropic, openai, openai-responses'),
        );
      });

      test('a model missing', () {
        expect(
          () => assistantsFrom(
            ({...claude}..remove('ASSISTANT_CLAUDE_MODEL')).get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_MODEL'),
        );
      });

      test("a key missing for the provider's own address", () {
        expect(
          () =>
              assistantsFrom(({...claude}..remove('ASSISTANT_CLAUDE_KEY')).get),
          refusedNaming('ASSISTANT_CLAUDE_KEY'),
        );
      });

      test('a base URL that is no address, or http beyond this network', () {
        expect(
          () => assistantsFrom(
            {
              ...claude,
              'ASSISTANT_CLAUDE_BASE_URL': 'http://proxy.example.org',
            }.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_BASE_URL'),
        );
      });

      test('one price without the other, or one that is no number', () {
        expect(
          () => assistantsFrom(
            {...claude, 'ASSISTANT_CLAUDE_PRICE_INPUT': '3'}.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_PRICE_OUTPUT'),
        );
        expect(
          () => assistantsFrom(
            {
              ...claude,
              'ASSISTANT_CLAUDE_PRICE_INPUT': '3,00',
              'ASSISTANT_CLAUDE_PRICE_OUTPUT': '15',
            }.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_PRICE_INPUT'),
        );
        expect(
          () => assistantsFrom(
            {
              ...claude,
              'ASSISTANT_CLAUDE_PRICE_INPUT': '-1',
              'ASSISTANT_CLAUDE_PRICE_OUTPUT': '15',
            }.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_PRICE_INPUT'),
        );
      });

      test('an effort that is no level, naming those there are', () {
        expect(
          () => assistantsFrom(
            {...claude, 'ASSISTANT_CLAUDE_EFFORT': 'minimal'}.get,
          ),
          refusedNaming('low, medium, high, xhigh, max'),
        );
      });

      test('a highest effort without a default, or below it', () {
        expect(
          () => assistantsFrom(
            {...claude, 'ASSISTANT_CLAUDE_MAX_EFFORT': 'high'}.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_EFFORT'),
        );
        expect(
          () => assistantsFrom(
            {
              ...claude,
              'ASSISTANT_CLAUDE_EFFORT': 'high',
              'ASSISTANT_CLAUDE_MAX_EFFORT': 'low',
            }.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_MAX_EFFORT'),
        );
      });

      test("an effort the provider takes not: Mistral's none, Gemini's "
          'above high', () {
        final atMistral = {
          ...claude,
          'ASSISTANT_CLAUDE_PROTOCOL': 'openai',
          'ASSISTANT_CLAUDE_BASE_URL': 'https://api.mistral.ai/v1',
        };
        expect(
          () => assistantsFrom(
            {...atMistral, 'ASSISTANT_CLAUDE_EFFORT': 'low'}.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_EFFORT'),
        );
        expect(assistantsFrom(atMistral.get).all.single.efforts, isEmpty);
        expect(
          () => assistantsFrom(
            {
              ...claude,
              'ASSISTANT_CLAUDE_PROTOCOL': 'openai',
              'ASSISTANT_CLAUDE_BASE_URL':
                  'https://generativelanguage.googleapis.com/v1beta/openai',
              'ASSISTANT_CLAUDE_EFFORT': 'high',
              'ASSISTANT_CLAUDE_MAX_EFFORT': 'xhigh',
            }.get,
          ),
          refusedNaming('ASSISTANT_CLAUDE_MAX_EFFORT'),
        );
      });

      test('a switch neither on nor off', () {
        expect(
          () =>
              assistantsFrom({...claude, 'ASSISTANT_CLAUDE_IMAGES': 'yes'}.get),
          refusedNaming('ASSISTANT_CLAUDE_IMAGES'),
        );
        expect(
          () => assistantsFrom({'ASSISTANT_OWN_KEYS': 'true'}.get),
          refusedNaming('ASSISTANT_OWN_KEYS'),
        );
      });

      test('a currency that is no ISO 4217 code', () {
        expect(
          () => assistantsFrom({...claude, 'ASSISTANT_CURRENCY': 'Euro'}.get),
          refusedNaming('ASSISTANT_CURRENCY'),
        );
      });

      test("the opaque IDs' key missing or short where assistants are set "
          '(D30)', () {
        expect(
          () => assistantsFrom(({...claude}..remove('ASSISTANT_ID_KEY')).get),
          refusedNaming('ASSISTANT_ID_KEY'),
        );
        expect(
          () => assistantsFrom({...claude, 'ASSISTANT_ID_KEY': 'short'}.get),
          refusedNaming('ASSISTANT_ID_KEY'),
        );
      });
    });
  });

  group("The provider's opaque ID of a person (D30)", () {
    final assistants = assistantsFrom(claude.get);
    final anna = UuidValue.fromString('0193a3d4-5c6e-7f80-9a1b-2c3d4e5f6a7b');
    final ben = UuidValue.fromString('0193a3d4-5c6e-7f80-9a1b-2c3d4e5f6a7c');

    test('is the same for a person each time, and differs between people', () {
      expect(assistants.personIdOf(anna), assistants.personIdOf(anna));
      expect(assistants.personIdOf(anna), isNot(assistants.personIdOf(ben)));
    });

    test('is 43 characters of base64url, within what every provider takes, '
        'and never the account', () {
      final id = assistants.personIdOf(anna);
      expect(id, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
      expect(id, isNot(contains(anna.uuid)));
    });

    test('changes with the key', () {
      final other = assistantsFrom(
        {...claude, 'ASSISTANT_ID_KEY': 'j' * assistantIdKeyMinLength}.get,
      );
      expect(other.personIdOf(anna), isNot(assistants.personIdOf(anna)));
    });
  });
}

extension on Map<String, String> {
  String? get(String name) => this[name];
}
