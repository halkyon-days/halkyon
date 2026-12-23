import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_app/src/assistant/model/assistant_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:serverpod_client/serverpod_client.dart';

// A conversation as halkyone_llm holds it, and as the module's assistant
// endpoint carries it (Halkyon's ADR 0021, point 7): the app's
// features speak halkyone_llm alone, whether the operator's assistant
// answers through the instance or a person's own key answers directly, so
// a feature never knows which. The module turns them back on its side
// (`requestOf`, `messageOf`), each part as it was.

/// [request] to [assistant] as the module's endpoint takes it; the person's
/// ID is the instance's to give (D30), so [LlmRequest.personId] stays here.
protocol.AssistantQuestion questionOf(String assistant, LlmRequest request) =>
    protocol.AssistantQuestion(
      assistant: assistant,
      system: request.system,
      messages: [for (final message in request.messages) messageOf(message)],
      tools: [
        for (final tool in request.tools)
          protocol.AssistantTool(
            name: tool.name,
            description: tool.description,
            inputSchema: jsonEncode(tool.inputSchema),
          ),
      ],
      maxOutputTokens: request.maxOutputTokens,
      effort: switch (request.effort) {
        final effort? => protocol.AssistantEffort.fromJson(effort.key),
        null => null,
      },
    );

/// [message] as the module's endpoint carries it.
protocol.AssistantMessage messageOf(LlmMessage message) =>
    protocol.AssistantMessage(
      role: switch (message.role) {
        LlmRole.user => protocol.AssistantRole.user,
        LlmRole.assistant => protocol.AssistantRole.assistant,
      },
      parts: [
        for (final part in message.parts)
          switch (part) {
            LlmText(:final text, :final extra) => protocol.AssistantPart(
              kind: protocol.AssistantPartKind.text,
              text: text,
              extra: extra.isEmpty ? null : jsonEncode(extra),
            ),
            LlmImage(:final mediaType, :final bytes) => protocol.AssistantPart(
              kind: protocol.AssistantPartKind.image,
              mediaType: mediaType,
              bytes: ByteData.sublistView(bytes),
            ),
            LlmToolCall(:final id, :final name, :final input, :final extra) =>
              protocol.AssistantPart(
                kind: protocol.AssistantPartKind.toolCall,
                callId: id,
                name: name,
                json: jsonEncode(input),
                extra: extra.isEmpty ? null : jsonEncode(extra),
              ),
            LlmToolResult(:final callId, :final content, :final isError) =>
              protocol.AssistantPart(
                kind: protocol.AssistantPartKind.toolResult,
                callId: callId,
                text: content,
                isError: isError,
              ),
            LlmProviderBlock(protocol: final of, :final block) =>
              protocol.AssistantPart(
                kind: protocol.AssistantPartKind.providerBlock,
                protocol: of.key,
                json: jsonEncode(block),
              ),
          },
      ],
    );

/// The model's turn [message], as the module's endpoint answers it, in
/// halkyone_llm's terms; a [FormatException] for a turn without parts or a
/// part that isn't one, or out of its turn.
LlmMessage llmMessageOf(protocol.AssistantMessage message) {
  final parts = [for (final part in message.parts) _partOf(part)];
  final byPerson = message.role == protocol.AssistantRole.user;
  if (parts.isEmpty ||
      parts.any(
        (part) => byPerson
            ? part is LlmToolCall || part is LlmProviderBlock
            : part is LlmImage || part is LlmToolResult,
      )) {
    throw const FormatException('Not a turn of its role');
  }
  return byPerson ? LlmMessage.user(parts) : LlmMessage.assistant(parts);
}

LlmPart _partOf(protocol.AssistantPart part) => switch (part) {
  protocol.AssistantPart(
    kind: protocol.AssistantPartKind.text,
    :final text?,
  ) =>
    LlmText(text, extra: _objectOrNone(part.extra)),
  protocol.AssistantPart(
    kind: protocol.AssistantPartKind.image,
    :final mediaType?,
    :final bytes?,
  ) =>
    LlmImage(mediaType: mediaType, bytes: Uint8List.sublistView(bytes)),
  protocol.AssistantPart(
    kind: protocol.AssistantPartKind.toolCall,
    :final callId?,
    :final name?,
    :final json?,
  ) =>
    LlmToolCall(
      id: callId,
      name: name,
      input: _object(json),
      extra: _objectOrNone(part.extra),
    ),
  protocol.AssistantPart(
    kind: protocol.AssistantPartKind.toolResult,
    :final callId?,
    :final text?,
  ) =>
    LlmToolResult(
      callId: callId,
      content: text,
      isError: part.isError ?? false,
    ),
  protocol.AssistantPart(
    kind: protocol.AssistantPartKind.providerBlock,
    protocol: final key?,
    :final json?,
  ) =>
    LlmProviderBlock(
      protocol:
          LlmProtocol.named(key) ??
          (throw FormatException('No protocol of this name', key)),
      block: _object(json),
    ),
  _ => throw FormatException('Not a part of its kind', part.kind.name),
};

Map<String, Object?> _object(String json) => switch (jsonDecode(json)) {
  final Map<String, Object?> object => object,
  _ => throw FormatException('Not a JSON object', json),
};

Map<String, Object?> _objectOrNone(String? json) =>
    json == null ? const {} : _object(json);

/// Why the model stopped, in halkyone_llm's terms.
LlmStop stopOf(protocol.AssistantStop? stop) => switch (stop) {
  protocol.AssistantStop.end => LlmStop.end,
  protocol.AssistantStop.maxTokens => LlmStop.maxTokens,
  protocol.AssistantStop.toolCalls => LlmStop.toolCalls,
  protocol.AssistantStop.refused => LlmStop.refused,
  protocol.AssistantStop.other || null => LlmStop.other,
};

/// The module's [answers] as halkyone_llm's events: each piece of text, then
/// the whole turn; its refusals, and failing to reach the instance, as
/// [AssistantFailed]. An answer that ends without its turn fails too, and
/// nothing comes after the first failure.
Stream<LlmEvent> eventsOf(Stream<protocol.AssistantAnswer> answers) {
  var ended = false;
  return answers.transform(
    StreamTransformer<protocol.AssistantAnswer, LlmEvent>.fromHandlers(
      handleData: (answer, sink) {
        if (ended) {
          return;
        }
        if (answer.delta case final delta? when delta.isNotEmpty) {
          sink.add(LlmTextDelta(delta));
        }
        if (answer.message case final message?) {
          ended = true;
          try {
            sink.add(
              LlmFinished(
                message: llmMessageOf(message),
                stop: stopOf(answer.stop),
                usage: LlmUsage(
                  inputTokens: answer.inputTokens ?? 0,
                  outputTokens: answer.outputTokens ?? 0,
                ),
              ),
            );
          } on FormatException {
            sink.addError(
              const AssistantFailed(AssistantProblem.providerFailed),
            );
          }
        }
      },
      handleError: (error, st, sink) {
        if (!ended) {
          ended = true;
          sink.addError(failureOf(error), st);
        }
      },
      handleDone: (sink) {
        if (!ended) {
          sink.addError(const AssistantFailed(AssistantProblem.failed));
        }
        sink.close();
      },
    ),
  );
}

/// [error] from the instance as an [AssistantFailed].
AssistantFailed failureOf(Object error) => switch (error) {
  final AssistantFailed failed => failed,
  protocol.AssistantRefusedException(
    :final refusal,
    :final resetsAt,
    :final retryAfterSeconds,
  ) =>
    AssistantFailed(
      switch (refusal) {
        protocol.AssistantRefusal.notGranted => AssistantProblem.notGranted,
        protocol.AssistantRefusal.notAgreed => AssistantProblem.notAgreed,
        protocol.AssistantRefusal.limitReached => AssistantProblem.limitReached,
        protocol.AssistantRefusal.invalidEffort =>
          AssistantProblem.invalidEffort,
        protocol.AssistantRefusal.imagesNotRead =>
          AssistantProblem.imagesNotRead,
        protocol.AssistantRefusal.malformed => AssistantProblem.malformed,
        protocol.AssistantRefusal.tooLarge => AssistantProblem.tooLarge,
        protocol.AssistantRefusal.tooManyAtOnce =>
          AssistantProblem.tooManyAtOnce,
        protocol.AssistantRefusal.providerKey => AssistantProblem.providerKey,
        protocol.AssistantRefusal.providerBusy => AssistantProblem.providerBusy,
        protocol.AssistantRefusal.providerRefused =>
          AssistantProblem.providerRefused,
        protocol.AssistantRefusal.providerFailed =>
          AssistantProblem.providerFailed,
      },
      resetsAt: resetsAt,
      retryAfter: switch (retryAfterSeconds) {
        final seconds? => Duration(seconds: seconds),
        null => null,
      },
    ),
  // A session without the scope, or none.
  ServerpodClientUnauthorized() || ServerpodClientForbidden() =>
    const AssistantFailed(AssistantProblem.notAllowed),
  _ => const AssistantFailed(AssistantProblem.failed),
};
