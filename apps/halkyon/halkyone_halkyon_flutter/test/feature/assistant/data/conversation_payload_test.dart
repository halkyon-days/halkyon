import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_prompt.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

// A conversation's and its turns' payloads (ADR 0021, D51): what a follow-up
// sends back must come back from them as it was sent.

final _at = DateTime.utc(2026, 10, 26, 9);

void main() {
  group('a conversation', () {
    test('keeps its title, assistant and scope', () {
      const scope = AssistantScope(
        reach: AssistantReach.tree,
        studysetId: 'studyset-1',
        includePrivate: true,
        partsFrom: {'studyset-1', 'topic-2'},
      );
      final conversation = decodeConversationPayload(
        'c-1',
        encodeConversationPayload(
          title: 'Why て-form here?',
          assistant: const AssistantRef(id: 'own-1', own: true),
          scope: scope,
        ),
        startedAt: _at,
      );

      expect(
        conversation,
        AssistantConversation(
          id: 'c-1',
          title: 'Why て-form here?',
          assistant: const AssistantRef(id: 'own-1', own: true),
          scope: scope,
          startedAt: _at,
        ),
      );
    });

    test('keeps what it is for, a question unless said (D53, D54)', () {
      AssistantConversation read(AssistantTask? task) =>
          decodeConversationPayload(
            'c-1',
            encodeConversationPayload(
              title: '日',
              assistant: const AssistantRef(id: 'claude'),
              scope: const AssistantScope(),
              task: task ?? AssistantTask.ask,
            ),
            startedAt: _at,
          );

      expect(read(AssistantTask.explain).task, AssistantTask.explain);
      expect(read(AssistantTask.check).task, AssistantTask.check);
      expect(read(null).task, AssistantTask.ask);
      expect(
        decodePayload(
          encodeConversationPayload(
            title: '日',
            assistant: const AssistantRef(id: 'claude'),
            scope: const AssistantScope(),
          ),
          newestSchema: conversationSchemaVersion,
        ).keys,
        isNot(contains('task')),
      );
    });

    test('reads a task it does not know as a question', () {
      final conversation = decodeConversationPayload(
        'c-1',
        encodePayload(conversationSchemaVersion, {
          'title': 'Hi',
          'assistant': {'id': 'claude'},
          'scope': {'reach': 'ticked'},
          'task': 'translate',
        }),
        startedAt: _at,
      );

      expect(conversation.task, AssistantTask.ask);
    });

    test('starts with only what is ticked, and nothing private (D50, D8)', () {
      final conversation = decodeConversationPayload(
        'c-1',
        encodeConversationPayload(
          title: 'Hi',
          assistant: const AssistantRef(id: 'claude'),
          scope: const AssistantScope(),
        ),
        startedAt: _at,
      );

      expect(conversation.scope, const AssistantScope());
      expect(conversation.assistant.own, isFalse);
    });

    test("refuses one of a newer app's schema", () {
      expect(
        () => decodeConversationPayload(
          'c-1',
          encodePayload(conversationSchemaVersion + 1, {}),
          startedAt: _at,
        ),
        throwsFormatException,
      );
    });

    test('refuses a reach it does not know', () {
      expect(
        () => decodeConversationPayload(
          'c-1',
          encodePayload(conversationSchemaVersion, {
            'title': 'Hi',
            'assistant': {'id': 'claude'},
            'scope': {'reach': 'everything'},
          }),
          startedAt: _at,
        ),
        throwsFormatException,
      );
    });

    test('is titled by its first line, cut short', () {
      expect(AssistantConversation.titleOf('  Why?\nAnd how?'), 'Why?');
      final long = AssistantConversation.titleOf('a' * 200);
      expect(long, hasLength(AssistantConversation.maxTitleLength));
      expect(long, endsWith('…'));
    });
  });

  group('a turn', () {
    test('keeps every part a follow-up sends back, as it came', () {
      final messages = [
        LlmMessage.user([const LlmText('Which verbs are irregular?')]),
        LlmMessage.assistant([
          const LlmProviderBlock(
            protocol: LlmProtocol.anthropic,
            block: {'type': 'thinking', 'thinking': '…', 'signature': 'sig'},
          ),
          const LlmText('Let me look.', extra: {'phase': 'commentary'}),
          const LlmToolCall(
            id: 'call-1',
            name: 'find_cards',
            input: {'query': 'する'},
            extra: {
              'extra_content': {'google': 'x'},
            },
          ),
        ]),
        LlmMessage.user([
          const LlmToolResult(callId: 'call-1', content: '[]', isError: true),
        ]),
        LlmMessage.assistant([const LlmText('する and 来る.')]),
      ];

      final turn = decodeTurnPayload(
        't-1',
        encodeTurnPayload(
          messages,
          const LlmUsage(inputTokens: 900, outputTokens: 120),
        ),
        writtenAt: _at,
      );

      expect(
        encodeTurnPayload(turn.messages, turn.usage),
        _same(
          encodeTurnPayload(
            messages,
            const LlmUsage(inputTokens: 900, outputTokens: 120),
          ),
        ),
      );
      expect(turn.usage, const LlmUsage(inputTokens: 900, outputTokens: 120));
      expect(turn.writtenAt, _at);
      final call = turn.messages[1].toolCalls.single;
      expect(call.input, {'query': 'する'});
      expect(call.extra, {
        'extra_content': {'google': 'x'},
      });
      expect((turn.messages[2].parts.single as LlmToolResult).isError, isTrue);
    });

    test('keeps no image, only that one was sent', () {
      final turn = decodeTurnPayload(
        't-1',
        encodeTurnPayload([
          LlmMessage.user([
            const LlmText('What is this?'),
            LlmImage(mediaType: 'image/png', bytes: Uint8List(1024)),
          ]),
        ], LlmUsage.none),
        writtenAt: _at,
      );

      expect(turn.messages.single.parts, hasLength(2));
      expect((turn.messages.single.parts.last as LlmText).text, imageNotKept);
    });

    test('refuses a part it does not know', () {
      expect(
        () => decodeTurnPayload(
          't-1',
          encodePayload(turnSchemaVersion, {
            'messages': [
              {
                'role': 'user',
                'parts': [
                  {'type': 'audio'},
                ],
              },
            ],
          }),
          writtenAt: _at,
        ),
        throwsFormatException,
      );
    });

    test("refuses a part its role can't hold", () {
      expect(
        () => decodeTurnPayload(
          't-1',
          encodePayload(turnSchemaVersion, {
            'messages': [
              {
                'role': 'user',
                'parts': [
                  {
                    'type': 'call',
                    'id': 'c',
                    'name': 'n',
                    'input': <String, Object?>{},
                  },
                ],
              },
            ],
          }),
          writtenAt: _at,
        ),
        throwsFormatException,
      );
    });
  });
}

/// The same bytes as [expected].
Matcher _same(ByteData expected) => predicate<ByteData>(
  (actual) =>
      Uint8List.sublistView(actual).toString() ==
      Uint8List.sublistView(expected).toString(),
  'the same payload',
);
