import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/answerers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/conversation_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/private_sends.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:material_ui/material_ui.dart';

/// The assistant asked where the app asks for the person, beyond the field
/// (explaining a miss, D53): the one picked or asked last where that is an
/// assistant, else one agreed to, else any offered; null where none is.
AssistantChoice? nextAssistant(BuildContext context) {
  final next = currentAnswerer(
    [
      for (final choice in assistantChoicesOf(
        context.read<AssistantsCubit>().state,
      ))
        AssistantAnswerer(choice),
    ],
    askWith: context.read<DeviceSettingsBloc>().state.askWith,
  );
  return switch (next) {
    AssistantAnswerer(:final choice) => choice,
    _ => null,
  };
}

/// Whether [choice] may be sent what [scope] sends: a granted assistant
/// only once agreed to (D40), opening the agreement instead; a private
/// studyset's content only once agreed to go (D9, D17).
Future<bool> readyToAsk(
  BuildContext context, {
  required AssistantChoice choice,
  required AssistantScope scope,
}) async {
  if (choice case GrantedAssistant(:final assistant) when !assistant.agreed) {
    await showAssistantConsentSheet(
      context,
      assistant: assistant,
      cubit: context.read<AssistantsCubit>(),
    );
    return false;
  }
  return await confirmPrivateSends(context, choice: choice, scope: scope) &&
      context.mounted;
}

/// Asks [choice] [question], with the parts [chosen], within [scope] for
/// [task], in the conversation's sheet over the screen (D47), a new
/// conversation called [title] where given, at [effort] (D63; the
/// assistant's own where null), once [readyToAsk]. Whether it was asked.
Future<bool> askAssistant(
  BuildContext context, {
  required AssistantChoice choice,
  required AssistantScope scope,
  required String question,
  List<AssistantPart> chosen = const [],
  AssistantTask task = AssistantTask.ask,
  String? title,
  LlmEffort? effort,
}) async {
  if (!await readyToAsk(context, choice: choice, scope: scope) ||
      !context.mounted) {
    return false;
  }
  context.read<DeviceSettingsBloc>().add(
    DeviceSettingsEventAskedWith(AssistantAnswerer(choice).key),
  );
  unawaited(
    showConversation(
      context,
      choice: choice,
      assistant: assistantRefOf(choice),
      name: choice.name,
      scope: scope,
      task: task,
      title: title,
      question: question,
      chosen: chosen,
      effort: effort,
    ),
  );
  return true;
}

/// Asks [choice] why the card [topic] is about has the answer it has, from
/// its own parts (D53), or, where the person [typed] a reading, why that
/// isn't it (D54): a conversation of its own, called by the card's front.
Future<void> explainCard(
  BuildContext context, {
  required AssistantChoice choice,
  required AssistantTopicCard topic,
  String? typed,
}) async {
  final l10n = AppLocalizations.of(context);
  // The card's own parts, without the studyset's name.
  final chosen = [
    for (final part in topic.parts)
      if (part.kind != AssistantPartKind.studyset) part,
  ];
  final front = cardFrontText(topic.card);
  await askAssistant(
    context,
    choice: choice,
    scope: AssistantScope(
      studysetId: topic.studysetId,
      partsFrom: topic.partsFrom(chosen),
    ),
    question: typed == null
        ? l10n.assistantExplainQuestion
        : l10n.assistantWhyTyped(typed),
    chosen: chosen,
    task: AssistantTask.explain,
    title: front.isEmpty ? null : AssistantConversation.titleOf(front),
  );
}
