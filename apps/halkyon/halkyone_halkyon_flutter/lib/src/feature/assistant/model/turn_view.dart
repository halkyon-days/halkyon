import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_prompt.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// A turn as a conversation shows it, read from its messages: what was
/// asked and sent along, each lookup the model made, its answer, and
/// whether it stopped looking things up before it answered.
final class const TurnView({
  /// The question as typed; empty where only parts went.
  required final String question,

  /// The parts that went along, in order.
  final List<AssistantPart> sent = const [],

  /// The lookups, in the order made.
  final List<AssistantLookup> lookups = const [],

  /// The model's text, each of its messages' a paragraph apart.
  required final String answer,

  /// Whether the turn ended on lookups, as one that looked up too often
  /// does.
  final bool stoppedEarly = false,
}) with Equatable {
  /// [messages], a turn's or one on its way, as shown: the question first.
  factory of(List<LlmMessage> messages) {
    final asked = askedIn(messages.first);
    final results = {
      for (final message in messages)
        if (message.role == LlmRole.user)
          for (final result in message.parts.whereType<LlmToolResult>())
            result.callId: result,
    };
    final answers = messages
        .skip(1)
        .where(
          (message) => message.role == LlmRole.assistant,
        );
    return TurnView(
      question: asked.question,
      sent: asked.parts,
      lookups: [
        for (final message in answers)
          for (final call in message.toolCalls)
            if (results[call.id] case final result?)
              ?describeLookup(call, result),
      ],
      answer: [
        for (final message in answers)
          if (message.text.trim() case final text when text.isNotEmpty) text,
      ].join('\n\n'),
      stoppedEarly: messages.length > 1 && messages.last.role == LlmRole.user,
    );
  }

  @override
  List<Object?> get props => [question, sent, lookups, answer, stoppedEarly];
}
