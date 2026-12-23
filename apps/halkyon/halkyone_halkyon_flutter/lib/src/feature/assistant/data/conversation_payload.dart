import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_prompt.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

// A conversation's and its turns' content as their synced rows store it (see
// core/content/payload), sealed with the person's key (ADR 0021, D13, D51).
// Schema 1 of both: a conversation's title, assistant, scope (where the
// parts chosen came from among it) and task, left out for a question, read
// as one where this app doesn't know it; a turn's messages and what they
// counted.

/// The schema this app writes a conversation in.
const conversationSchemaVersion = 1;

/// The schema this app writes a turn in.
const turnSchemaVersion = 1;

/// Encodes a conversation's [title], [assistant], [scope] and [task].
ByteData encodeConversationPayload({
  required String title,
  required AssistantRef assistant,
  required AssistantScope scope,
  AssistantTask task = AssistantTask.ask,
}) => encodePayload(conversationSchemaVersion, {
  'title': title,
  'assistant': {'id': assistant.id, if (assistant.own) 'own': true},
  'scope': {
    'reach': scope.reach.name,
    'studyset': ?scope.studysetId,
    if (scope.includePrivate) 'private': true,
    if (scope.partsFrom.isNotEmpty)
      'partsFrom': scope.partsFrom.toList()..sort(),
  },
  if (task != AssistantTask.ask) 'task': task.name,
});

/// Decodes the conversation [id]'s payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
AssistantConversation decodeConversationPayload(
  String id,
  ByteData payload, {
  required DateTime startedAt,
}) {
  final json = decodePayload(payload, newestSchema: conversationSchemaVersion);
  if (json case {
    'title': final String title,
    'assistant': {'id': final String assistant},
    'scope': {'reach': final String reach},
  }) {
    final scope = json['scope']! as Map<String, Object?>;
    return AssistantConversation(
      id: id,
      title: title,
      assistant: AssistantRef(
        id: assistant,
        own: (json['assistant']! as Map<String, Object?>)['own'] == true,
      ),
      scope: AssistantScope(
        reach: AssistantReach.values.firstWhere(
          (each) => each.name == reach,
          orElse: () => throw FormatException('Not a reach: $reach'),
        ),
        studysetId: switch (scope['studyset']) {
          final String studyset => studyset,
          _ => null,
        },
        includePrivate: scope['private'] == true,
        partsFrom: {
          if (scope['partsFrom'] case final List<Object?> from)
            ...from.whereType<String>(),
        },
      ),
      startedAt: startedAt,
      task:
          AssistantTask.values
              .where((task) => task.name == json['task'])
              .firstOrNull ??
          AssistantTask.ask,
    );
  }
  throw const FormatException('Not a conversation payload.');
}

/// Encodes a turn's [messages] and what they counted.
ByteData encodeTurnPayload(List<LlmMessage> messages, LlmUsage usage) =>
    encodePayload(turnSchemaVersion, {
      'messages': [for (final message in messages) _messageToJson(message)],
      'usage': {'input': usage.inputTokens, 'output': usage.outputTokens},
    });

/// Decodes the turn [id]'s payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
AssistantTurn decodeTurnPayload(
  String id,
  ByteData payload, {
  required DateTime writtenAt,
}) {
  final json = decodePayload(payload, newestSchema: turnSchemaVersion);
  if (json case {'messages': final List<Object?> messages}) {
    return AssistantTurn(
      id: id,
      messages: [for (final message in messages) _messageFromJson(message)],
      usage: switch (json['usage']) {
        {'input': final int input, 'output': final int output} => LlmUsage(
          inputTokens: input,
          outputTokens: output,
        ),
        _ => LlmUsage.none,
      },
      writtenAt: writtenAt,
    );
  }
  throw const FormatException('Not a turn payload.');
}

Map<String, Object?> _messageToJson(LlmMessage message) => {
  'role': message.role.name,
  'parts': [
    for (final part in message.parts)
      switch (part) {
        LlmText(:final text, :final extra) => {
          'type': 'text',
          'text': text,
          if (extra.isNotEmpty) 'extra': extra,
        },
        LlmImage() => {'type': 'text', 'text': imageNotKept},
        LlmToolCall(:final id, :final name, :final input, :final extra) => {
          'type': 'call',
          'id': id,
          'name': name,
          'input': input,
          if (extra.isNotEmpty) 'extra': extra,
        },
        LlmToolResult(:final callId, :final content, :final isError) => {
          'type': 'result',
          'call': callId,
          'content': content,
          if (isError) 'error': true,
        },
        LlmProviderBlock(:final protocol, :final block) => {
          'type': 'provider',
          'protocol': protocol.key,
          'block': block,
        },
      },
  ],
};

LlmMessage _messageFromJson(Object? json) {
  if (json case {'role': final String role, 'parts': final List<Object?> raw}) {
    final parts = [for (final part in raw) _partFromJson(part)];
    // What each role may hold, as LlmMessage allows it: anything else isn't
    // what this app wrote.
    final holds = switch (role) {
      'user' => (
        LlmPart part,
      ) => part is! LlmToolCall && part is! LlmProviderBlock,
      'assistant' => (
        LlmPart part,
      ) => part is! LlmImage && part is! LlmToolResult,
      _ => throw FormatException('Not a role: $role'),
    };
    if (parts.isEmpty || !parts.every(holds)) {
      throw FormatException('Not a turn of $role.');
    }
    return role == 'user'
        ? LlmMessage.user(parts)
        : LlmMessage.assistant(parts);
  }
  throw const FormatException('Not a message.');
}

LlmPart _partFromJson(Object? json) => switch (json) {
  {'type': 'text', 'text': final String text} => LlmText(
    text,
    extra: _object(json['extra']),
  ),
  {
    'type': 'call',
    'id': final String id,
    'name': final String name,
    'input': final Map<String, Object?> input,
  } =>
    LlmToolCall(
      id: id,
      name: name,
      input: input,
      extra: _object(json['extra']),
    ),
  {
    'type': 'result',
    'call': final String callId,
    'content': final String content,
  } =>
    LlmToolResult(
      callId: callId,
      content: content,
      isError: json['error'] == true,
    ),
  {
    'type': 'provider',
    'protocol': final String protocol,
    'block': final Map<String, Object?> block,
  } =>
    LlmProviderBlock(
      protocol:
          LlmProtocol.named(protocol) ??
          (throw FormatException('Not a protocol: $protocol')),
      block: block,
    ),
  _ => throw const FormatException('Not a part.'),
};

Map<String, Object?> _object(Object? json) => switch (json) {
  final Map<String, Object?> map => map,
  _ => const {},
};
