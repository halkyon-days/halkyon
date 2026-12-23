import 'package:equatable/equatable.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// Which assistant a conversation is with (ADR 0021): one the operator
/// granted, by the instance's ID of it, or one with the person's own key,
/// by its ID in their settings.
final class const AssistantRef({
  /// Its ID.
  required final String id,

  /// Whether it is one of the person's own.
  final bool own = false,
}) with Equatable {
  /// How settings name it: `DeviceSettings.askWith`, and the agreements to
  /// send it private studysets (`PersonSettings.privateAgreements`).
  String get key => own ? 'own:$id' : 'assistant:$id';

  @override
  List<Object?> get props => [id, own];
}

/// How far a question reaches beyond the parts ticked (ADR 0021, D7, D49):
/// nothing, the studyset asked on, its tree, or the whole library.
enum AssistantReach() {
  /// Only the parts ticked; the model looks nothing up (D50).
  ticked,

  /// The studyset asked on, with everything inside it.
  studyset,

  /// The studyset asked on's tree, from its top studyset down.
  tree,

  /// Every studyset of the person's.
  library,
}

/// Where a conversation's questions are asked and how far they reach.
final class const AssistantScope({
  /// How far they reach.
  final AssistantReach reach = AssistantReach.ticked,

  /// The studyset asked on; null on Home or in the Library.
  final String? studysetId,

  /// Whether private studysets are within [reach] (D8): never unless the
  /// person switches it on.
  final bool includePrivate = false,

  /// The studysets the parts chosen with the first question came from:
  /// the one asked on, and a card's own studyset where a card was asked
  /// about; none while none were chosen. A follow-up sends them again, so
  /// the warning of D9 holds for them as for the question.
  final Set<String> partsFrom = const {},
}) with Equatable {
  @override
  List<Object?> get props => [reach, studysetId, includePrivate, partsFrom];
}

/// What a conversation is for (ADR 0021, D14), which the model is told with
/// every question of it.
enum AssistantTask() {
  /// The person's questions.
  ask,

  /// Explaining a card the person got wrong, from its own parts (D53).
  explain,

  /// Checking what the person wrote, saying what is wrong and why (D54).
  check,
}

/// A conversation with an assistant, kept sealed (ADR 0021, D13, D51): its
/// [title], who answers, its scope and what it is for; its turns are kept
/// apart.
final class const AssistantConversation({
  /// Its ID, a UUID v7.
  required final String id,

  /// What it is called: the first question, cut short.
  required final String title,

  /// Who answers.
  required final AssistantRef assistant,

  /// Where it was asked and how far its questions reach.
  required final AssistantScope scope,

  /// When it was started.
  required final DateTime startedAt,

  /// What it is for.
  final AssistantTask task = AssistantTask.ask,
}) with Equatable {
  /// How long a [title] is at most.
  static const maxTitleLength = 80;

  /// [question] as a title: its first line, cut to [maxTitleLength].
  static String titleOf(String question) {
    final line = question.trim().split('\n').first.trim();
    return line.length <= maxTitleLength
        ? line
        : '${line.substring(0, maxTitleLength - 1)}…';
  }

  @override
  List<Object?> get props => [id, title, assistant, scope, startedAt, task];
}

/// One turn of a conversation, never changed once kept: the person's
/// question and every message up to the model's answer, the lookups' calls
/// and results among them, as they are sent back with a follow-up.
final class const AssistantTurn({
  /// Its ID, a UUID v7, by which turns are in order.
  required final String id,

  /// Its messages, in order: the question first.
  required final List<LlmMessage> messages,

  /// What its requests counted, together.
  final LlmUsage usage = LlmUsage.none,

  /// When it was kept.
  required final DateTime writtenAt,
}) with Equatable {
  @override
  List<Object?> get props => [id, messages, usage, writtenAt];
}
