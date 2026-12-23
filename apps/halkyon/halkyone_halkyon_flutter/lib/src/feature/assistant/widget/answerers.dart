import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// Who answers a question asked in the field: the web search, or an
/// assistant (ADR 0021).
sealed class const Answerer() {
  /// How `DeviceSettings.askWith` names it.
  String get key;
}

/// The web search, which opens the question in the browser.
final class const WebAnswerer() extends Answerer {
  @override
  String get key => 'web';
}

/// An assistant, which answers in a conversation.
final class const AssistantAnswerer(final AssistantChoice choice)
    extends Answerer {
  @override
  String get key => assistantRefOf(choice).key;
}

/// The assistants [state] offers to ask: those the operator granted, then
/// the person's own, only where the operator allows them (D6).
List<AssistantChoice> assistantChoicesOf(AssistantsState state) => [
  for (final assistant in state.offer.assistants) GrantedAssistant(assistant),
  if (state.offer.ownKeys)
    for (final assistant in state.own) PersonalAssistant(assistant),
];

/// The assistant [ref] names among those [state] offers; null for one no
/// longer offered.
AssistantChoice? assistantChoiceOf(AssistantsState state, AssistantRef ref) =>
    assistantChoicesOf(
      state,
    ).where((choice) => assistantRefOf(choice) == ref).firstOrNull;

/// The effort [choice] is asked at by the person: the one this device last
/// chose for it ([chosen], `DeviceSettings.askEfforts`) while the operator
/// still allows it; null for the assistant's own (D63).
LlmEffort? effortFor(AssistantChoice choice, Map<String, LlmEffort> chosen) {
  final effort = chosen[assistantRefOf(choice).key];
  return choice.efforts.contains(effort) ? effort : null;
}

/// Who answers the field's question among [answerers]: the one picked or
/// asked last ([askWith], kept as soon as it is picked: the developer's
/// review, 17 Nov 2026), else an assistant agreed to, any assistant, the
/// web search; null for none at all.
Answerer? currentAnswerer(List<Answerer> answerers, {String? askWith}) {
  if (answerers.where((answerer) => answerer.key == askWith).firstOrNull
      case final answerer?) {
    return answerer;
  }
  final assistants = answerers.whereType<AssistantAnswerer>();
  return assistants
          .where(
            (answerer) => switch (answerer.choice) {
              GrantedAssistant(:final assistant) => assistant.agreed,
              PersonalAssistant() => true,
            },
          )
          .firstOrNull ??
      assistants.firstOrNull ??
      answerers.firstOrNull;
}
