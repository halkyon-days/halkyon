import 'dart:async';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/assistant/assistant_conversation.dart';
import 'package:halkyone_base_server/src/assistant/assistant_grants.dart';
import 'package:halkyone_base_server/src/assistant/assistants_config.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:meta/meta.dart';
import 'package:serverpod/serverpod.dart';

// A question forwarded to the operator's assistant and its answer streamed
// back (Halkyon's ADR 0021, point 7, D35): checked first, then sent
// with the operator's key and the person's opaque ID (D30), and counted once
// the provider's reply ends (D38), on a session of its own.

/// The most questions one person has on their way at once: a modified app
/// asking many at once would pass a limit with all of them, as each is
/// checked against what was counted before it.
const maxQuestionsAtOnce = 2;

/// [pod]'s client of the providers: the one tests put in place
/// ([useLlmClient]), or one over HTTP for the process.
LlmClient llmClientOf(Serverpod pod) => switch (_clientOf[pod]) {
  (:final client?) => client,
  _ => _http ??= LlmClient(),
};

LlmClient? _http;

/// Puts [client] in place of the providers on [pod], null meaning HTTP's
/// again: tests do.
void useLlmClient(Serverpod pod, LlmClient? client) =>
    _clientOf[pod] = (client: client);

final _clientOf = Expando<({LlmClient? client})>('LLM client');

/// The questions on their way, per person, by the account's ID.
final _asking = <String, int>{};

/// The forwardings under way, until counted.
final _forwardings = <Future<void>>{};

/// Waits for the forwardings under way to be counted: tests do.
@visibleForTesting
Future<void> assistantUsageCounted() => Future.wait([..._forwardings]);

/// [person]'s [question], answered as the model writes: the text in
/// pieces, then the whole turn with what was counted. Refusals
/// ([AssistantRefusedException]) end the stream as its error, before
/// anything is sent (`admittedAssistant`, `requestOf`) or for the
/// provider's failure (`refusalOf`), which the server logs.
///
/// Once sent, the provider's reply is read to its end whatever the person
/// does, and counted then: cancelled half-way, an answer would still be
/// billed, and a provider that counts at the end (as OpenAI's chat
/// completions do) would otherwise have counted nothing. The last piece
/// comes once it is counted, so the next question of the app's loop is
/// checked against it.
Stream<AssistantAnswer> askAssistant(
  Session session,
  UuidValue person,
  AssistantQuestion question,
) {
  var listening = true;
  late final StreamController<AssistantAnswer> answers;
  answers = StreamController(
    onListen: () {
      final forwarding = _forward(
        session,
        person,
        question,
        answers,
        isListening: () => listening,
      );
      _forwardings.add(forwarding);
      unawaited(forwarding.whenComplete(() => _forwardings.remove(forwarding)));
    },
    onCancel: () => listening = false,
  );
  return answers.stream;
}

Future<void> _forward(
  Session session,
  UuidValue person,
  AssistantQuestion question,
  StreamController<AssistantAnswer> answers, {
  required bool Function() isListening,
}) async {
  final key = person.uuid;
  if ((_asking[key] ?? 0) >= maxQuestionsAtOnce) {
    answers.addError(
      AssistantRefusedException(refusal: AssistantRefusal.tooManyAtOnce),
    );
    unawaited(answers.close());
    return;
  }
  _asking[key] = (_asking[key] ?? 0) + 1;
  try {
    final pod = session.serverpod;
    final AssistantSetting assistant;
    final LlmRequest request;
    try {
      assistant = await admittedAssistant(
        session,
        person,
        question.assistant,
      );
      request = requestOf(
        question,
        assistant,
        personId: assistantsOf(pod).personIdOf(person),
      );
    } on AssistantRefusedException catch (refusal) {
      answers.addError(refusal);
      return;
    }
    LlmFinished? finished;
    LlmFailure? failure;
    try {
      await for (final event in llmClientOf(
        pod,
      ).send(assistant.endpoint, request)) {
        switch (event) {
          case LlmTextDelta(:final text):
            if (isListening()) {
              answers.add(AssistantAnswer(delta: text));
            }
          case final LlmFinished last:
            finished = last;
        }
      }
    } on LlmFailure catch (error) {
      failure = error;
    }
    await _count(
      pod,
      person,
      assistant,
      finished?.usage ?? failure?.usage ?? LlmUsage.none,
      failure: failure,
    );
    if (!isListening()) {
      return;
    }
    switch ((finished, failure)) {
      case (final last?, _):
        answers.add(
          AssistantAnswer(
            message: messageOf(last.message),
            stop: stopOf(last.stop),
            inputTokens: last.usage.inputTokens,
            outputTokens: last.usage.outputTokens,
          ),
        );
      case (null, final failed?):
        answers.addError(refusalOf(failed));
      case (null, null):
        answers.addError(
          AssistantRefusedException(refusal: AssistantRefusal.providerFailed),
        );
    }
  } on Object catch (error, st) {
    // Anything else (the database out of reach) as Serverpod handles an
    // endpoint's error: logged, and the app told of an internal error.
    answers.addError(error, st);
  } finally {
    final left = (_asking[key] ?? 1) - 1;
    if (left > 0) {
      _asking[key] = left;
    } else {
      _asking.remove(key);
    }
    // Not waited for: once the person cancelled, it would never be done.
    unawaited(answers.close());
  }
}

/// Counts one request on a session of its own, as the person's may have
/// closed with their cancelling, and logs the provider's [failure] there:
/// its kind, status and words, which name no person and quote no question
/// (halkyone_llm cuts them, and keys from them). A failure to count is
/// logged, never told the person, whose answer stands.
Future<void> _count(
  Serverpod pod,
  UuidValue person,
  AssistantSetting assistant,
  LlmUsage usage, {
  required LlmFailure? failure,
}) async {
  final session = await pod.createSession();
  try {
    if (failure != null) {
      session.log(
        'Assistant ${assistant.id} failed: ${failure.kind.name}'
        '${failure.status == null ? '' : ' (${failure.status})'}: '
        '${failure.detail}',
        level: LogLevel.warning,
      );
    }
    await countAssistantRequest(
      session,
      person: person,
      assistant: assistant,
      inputTokens: usage.inputTokens,
      outputTokens: usage.outputTokens,
      now: clock.now(),
    );
  } on Object catch (error) {
    session.log(
      'Counting a request to ${assistant.id} failed: ${error.runtimeType}',
      level: LogLevel.warning,
    );
  } finally {
    await session.close();
  }
}
