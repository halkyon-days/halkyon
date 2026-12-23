import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/assistant/assistants_config.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

// A question as the app sends it, as halkyone_llm's request, and the model's
// turn back as the app keeps it (Halkyon's ADR 0021, point 7): every
// part checked here, so a question the providers would refuse is refused
// before anything goes.

/// The most characters a question holds, all its text together (the system
/// prompt, the turns, the tools' results and calls, the tools' schemas):
/// about 100,000 tokens, which bounds what one question costs, as the
/// output's ceiling bounds the answer (D38, `outputCeilingAt`).
const assistantQuestionMaxCharacters = 400000;

/// The most bytes of one image: 5 MiB once in base64, the most Anthropic
/// takes of one.
const assistantImageMaxBytes = 3932160;

/// The most images in one question.
const assistantQuestionMaxImages = 20;

/// The image types every protocol's providers take.
const _imageTypes = {'image/jpeg', 'image/png', 'image/gif', 'image/webp'};

/// A tool's name as every protocol takes it.
final _toolName = RegExp(r'^[a-zA-Z0-9_-]{1,64}$');

Never _refused(AssistantRefusal refusal) =>
    throw AssistantRefusedException(refusal: refusal);

/// The request [question] stands for, to [assistant], with [personId] as the
/// provider's opaque ID of the person (D30). Refused
/// ([AssistantRefusedException]) for a turn out of place or a part without
/// what its kind needs ([AssistantRefusal.malformed]), an effort the
/// assistant doesn't offer ([AssistantRefusal.invalidEffort], D63), an image
/// to an assistant that reads none ([AssistantRefusal.imagesNotRead]) and a
/// question past the limits above ([AssistantRefusal.tooLarge]).
LlmRequest requestOf(
  AssistantQuestion question,
  AssistantSetting assistant, {
  required String personId,
}) {
  final asked = switch (question.effort) {
    null => null,
    final effort => LlmEffort.named(effort.name),
  };
  if (question.effort != null && !assistant.efforts.contains(asked)) {
    _refused(AssistantRefusal.invalidEffort);
  }
  var characters = question.system.length;
  var images = 0;
  final messages = <LlmMessage>[];
  for (final message in question.messages) {
    if (message.parts.isEmpty) {
      _refused(AssistantRefusal.malformed);
    }
    final parts = <LlmPart>[];
    for (final part in message.parts) {
      final converted = _partOf(part, message.role);
      switch (converted) {
        case LlmImage(:final bytes):
          if (!assistant.images) {
            _refused(AssistantRefusal.imagesNotRead);
          }
          if (bytes.length > assistantImageMaxBytes ||
              ++images > assistantQuestionMaxImages) {
            _refused(AssistantRefusal.tooLarge);
          }
        case _:
          characters +=
              (part.text?.length ?? 0) +
              (part.json?.length ?? 0) +
              (part.extra?.length ?? 0);
      }
      parts.add(converted);
    }
    messages.add(switch (message.role) {
      AssistantRole.user => LlmMessage.user(parts),
      AssistantRole.assistant => LlmMessage.assistant(parts),
    });
  }
  if (messages.isEmpty || messages.last.role != LlmRole.user) {
    _refused(AssistantRefusal.malformed);
  }
  final tools = [
    for (final tool in question.tools)
      if (_toolName.hasMatch(tool.name))
        LlmTool(
          name: tool.name,
          description: tool.description,
          inputSchema: _object(tool.inputSchema),
        )
      else
        _refused(AssistantRefusal.malformed),
  ];
  for (final tool in question.tools) {
    characters += tool.description.length + tool.inputSchema.length;
  }
  if (characters > assistantQuestionMaxCharacters) {
    _refused(AssistantRefusal.tooLarge);
  }
  return LlmRequest(
    system: question.system,
    messages: messages,
    tools: tools,
    maxOutputTokens: question.maxOutputTokens.clamp(
      1,
      assistant.outputCeilingAt(asked),
    ),
    effort: asked ?? assistant.effort,
    personId: personId,
  );
}

/// [part] of a turn of [role]'s, as halkyone_llm holds it: a person's turn
/// holds text, images and tools' results; the model's, text, tool calls and
/// its provider's blocks.
LlmPart _partOf(AssistantPart part, AssistantRole role) {
  final byPerson = role == AssistantRole.user;
  switch (part) {
    case AssistantPart(kind: AssistantPartKind.text, :final text?):
      return LlmText(text, extra: _objectOrNone(part.extra));
    case AssistantPart(
          kind: AssistantPartKind.image,
          :final mediaType?,
          :final bytes?,
        )
        when byPerson && _imageTypes.contains(mediaType):
      return LlmImage(
        mediaType: mediaType,
        bytes: Uint8List.sublistView(bytes),
      );
    case AssistantPart(
          kind: AssistantPartKind.toolResult,
          :final callId?,
          :final text?,
        )
        when byPerson && callId.isNotEmpty:
      return LlmToolResult(
        callId: callId,
        content: text,
        isError: part.isError ?? false,
      );
    case AssistantPart(
          kind: AssistantPartKind.toolCall,
          :final callId?,
          :final name?,
          :final json?,
        )
        when !byPerson && callId.isNotEmpty && name.isNotEmpty:
      return LlmToolCall(
        id: callId,
        name: name,
        input: _object(json),
        extra: _objectOrNone(part.extra),
      );
    case AssistantPart(
          kind: AssistantPartKind.providerBlock,
          :final protocol?,
          :final json?,
        )
        when !byPerson:
      return LlmProviderBlock(
        protocol:
            LlmProtocol.named(protocol) ?? _refused(AssistantRefusal.malformed),
        block: _object(json),
      );
    case _:
      _refused(AssistantRefusal.malformed);
  }
}

/// The JSON object [json] holds; refused as malformed for anything else.
Map<String, Object?> _object(String json) {
  try {
    if (jsonDecode(json) case final Map<String, Object?> object) {
      return object;
    }
  } on FormatException {
    // Below.
  }
  _refused(AssistantRefusal.malformed);
}

Map<String, Object?> _objectOrNone(String? json) =>
    json == null ? const {} : _object(json);

/// The model's turn [message], as the app keeps it and sends it back.
AssistantMessage messageOf(LlmMessage message) => AssistantMessage(
  role: switch (message.role) {
    LlmRole.user => AssistantRole.user,
    LlmRole.assistant => AssistantRole.assistant,
  },
  parts: [
    for (final part in message.parts)
      switch (part) {
        LlmText(:final text, :final extra) => AssistantPart(
          kind: AssistantPartKind.text,
          text: text,
          extra: extra.isEmpty ? null : jsonEncode(extra),
        ),
        LlmImage(:final mediaType, :final bytes) => AssistantPart(
          kind: AssistantPartKind.image,
          mediaType: mediaType,
          bytes: ByteData.sublistView(bytes),
        ),
        LlmToolCall(:final id, :final name, :final input, :final extra) =>
          AssistantPart(
            kind: AssistantPartKind.toolCall,
            callId: id,
            name: name,
            json: jsonEncode(input),
            extra: extra.isEmpty ? null : jsonEncode(extra),
          ),
        LlmToolResult(:final callId, :final content, :final isError) =>
          AssistantPart(
            kind: AssistantPartKind.toolResult,
            callId: callId,
            text: content,
            isError: isError,
          ),
        LlmProviderBlock(:final protocol, :final block) => AssistantPart(
          kind: AssistantPartKind.providerBlock,
          protocol: protocol.key,
          json: jsonEncode(block),
        ),
      },
  ],
);

/// Why the model stopped, as the app reads it.
AssistantStop stopOf(LlmStop stop) => switch (stop) {
  LlmStop.end => AssistantStop.end,
  LlmStop.maxTokens => AssistantStop.maxTokens,
  LlmStop.toolCalls => AssistantStop.toolCalls,
  LlmStop.refused => AssistantStop.refused,
  LlmStop.other => AssistantStop.other,
};

/// What a provider's [failure] tells the person: the key's
/// ([AssistantRefusal.providerKey]), busy for now
/// ([AssistantRefusal.providerBusy], with its wait), the question refused
/// ([AssistantRefusal.providerRefused]), or failed.
AssistantRefusedException refusalOf(LlmFailure failure) =>
    AssistantRefusedException(
      refusal: switch (failure.kind) {
        LlmFailureKind.key => AssistantRefusal.providerKey,
        LlmFailureKind.rateLimited ||
        LlmFailureKind.unavailable => AssistantRefusal.providerBusy,
        LlmFailureKind.request => AssistantRefusal.providerRefused,
        LlmFailureKind.provider ||
        LlmFailureKind.network ||
        LlmFailureKind.malformed => AssistantRefusal.providerFailed,
      },
      retryAfterSeconds: failure.retryAfter?.inSeconds,
    );
