import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

import '../../../support/fake_conversation_gateway.dart';

// The person's conversations with assistants, kept sealed, a turn appended
// for each question (ADR 0021, D13, D51), and nothing kept where this
// device can't seal (D52).

const _claude = AssistantRef(id: 'claude');
const _scope = AssistantScope(studysetId: 'studyset-1');

List<LlmMessage> _turn(String question, String answer) => [
  LlmMessage.user([LlmText(question)]),
  LlmMessage.assistant([LlmText(answer)]),
];

void main() {
  late FakeConversationGateway gateway;
  late ConversationRepository conversations;

  setUp(() {
    gateway = FakeConversationGateway();
    conversations = ConversationRepository(gateway);
  });
  tearDown(() => conversations.dispose());

  test('starts a conversation titled by its first question', () async {
    final id = await conversations.start(
      question: 'Why て-form here?\nIn the second card.',
      assistant: _claude,
      scope: _scope,
    );

    final kept = await conversations.all();
    expect(kept.single.id, id);
    expect(kept.single.title, 'Why て-form here?');
    expect(kept.single.assistant, _claude);
    expect(kept.single.scope, _scope);
  });

  test('keeps a turn for each question, in order', () async {
    final id = await conversations.start(
      question: 'First',
      assistant: _claude,
      scope: _scope,
    );
    await conversations.keep(
      id,
      _turn('First', 'One'),
      const LlmUsage(inputTokens: 10, outputTokens: 2),
    );
    await conversations.keep(id, _turn('Then?', 'Two'), LlmUsage.none);

    final turns = await conversations.turnsOf(id);
    expect([for (final turn in turns) turn.messages.last.text], ['One', 'Two']);
    expect(turns.first.usage, const LlmUsage(inputTokens: 10, outputTokens: 2));
  });

  test('lists the newest first', () async {
    await conversations.start(
      question: 'Older',
      assistant: _claude,
      scope: _scope,
    );
    await conversations.start(
      question: 'Newer',
      assistant: _claude,
      scope: _scope,
    );

    expect(
      [for (final each in await conversations.all()) each.title],
      [
        'Newer',
        'Older',
      ],
    );
  });

  test('follows changes made here and synced from elsewhere', () async {
    final watched = expectLater(
      conversations.watch().map((all) => [for (final c in all) c.title]),
      emitsInOrder([
        isEmpty,
        ['Here'],
        ['There', 'Here'],
      ]),
    );
    await Future<void>.delayed(Duration.zero);

    await conversations.start(
      question: 'Here',
      assistant: _claude,
      scope: _scope,
    );
    await Future<void>.delayed(Duration.zero);
    gateway.receiveConversation(
      'conversation-900',
      encodeConversationPayload(
        title: 'There',
        assistant: _claude,
        scope: _scope,
      ),
    );
    await watched;
  });

  test(
    'deleting one blanks it and its turns first (ADR 0002, rule 2)',
    () async {
      final id = await conversations.start(
        question: 'Gone',
        assistant: _claude,
        scope: _scope,
      );
      await conversations.keep(id, _turn('Gone', 'Yes'), LlmUsage.none);

      await conversations.delete(id);

      expect(gateway.blanked, [id]);
      expect(await conversations.all(), isEmpty);
      expect(await conversations.turnsOf(id), isEmpty);
    },
  );

  test('skips what it cannot read, and keeps the rest', () async {
    gateway.receiveConversation(
      'conversation-900',
      encodeTurnPayload(
        _turn('a', 'b'),
        LlmUsage.none,
      ),
    );
    await conversations.start(
      question: 'Readable',
      assistant: _claude,
      scope: _scope,
    );

    expect(
      [for (final each in await conversations.all()) each.title],
      [
        'Readable',
      ],
    );
  });

  group("where this device can't seal (D52)", () {
    setUp(() => gateway.sealing = false);

    test('says it keeps nothing', () async {
      expect(await conversations.keeps(), isFalse);
    });

    test('refuses to start a conversation, writing nothing', () async {
      await expectLater(
        conversations.start(question: 'Hi', assistant: _claude, scope: _scope),
        throwsA(isA<ConversationNotKept>()),
      );
      expect(gateway.written, isEmpty);
    });

    test('refuses to keep a turn, writing nothing', () async {
      gateway.sealing = true;
      final id = await conversations.start(
        question: 'Hi',
        assistant: _claude,
        scope: _scope,
      );
      gateway.sealing = false;

      await expectLater(
        conversations.keep(id, _turn('Hi', 'Hello'), LlmUsage.none),
        throwsA(isA<ConversationNotKept>()),
      );
      expect(gateway.written.keys, [id]);
    });
  });
}
