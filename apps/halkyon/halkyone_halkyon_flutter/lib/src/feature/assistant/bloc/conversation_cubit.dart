import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_lookups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_prompt.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// A question on its way: the turn's [messages] so far, the question first
/// and the lookups made, the [text] of the answer being written, and the
/// image the model asks to see while the person is [approving] it (D12).
final class const Asking({
  required final List<LlmMessage> messages,
  final String text = '',
  final AskedImage? approving,
}) with Equatable {
  @override
  List<Object?> get props => [messages, text, approving];
}

/// A question that got no answer: [failure] says why, or null where the
/// person stopped it. Nothing of it was kept.
final class const Unanswered({
  required final LlmMessage question,
  final AssistantFailed? failure,
}) with Equatable {
  @override
  List<Object?> get props => [question, failure];
}

/// A conversation as its sheet shows it (ADR 0021, D47): its [id] once
/// kept, its [turns], the question [asking] or [unanswered], and whether
/// this device [keeps] it (D52).
final class const ConversationState({
  /// Its id; null until its first answer is kept, and on a device that
  /// keeps none.
  final String? id,

  /// The turns answered, in order.
  final List<AssistantTurn> turns = const [],

  /// Whether a kept conversation's turns are still being read.
  final bool reading = false,

  /// The question on its way.
  final Asking? asking,

  /// The last question, where it got no answer.
  final Unanswered? unanswered,

  /// Whether this device keeps it: only where it can seal it.
  final bool keeps = true,
}) with Equatable {
  /// This state with what is given changed; a question on its way or
  /// unanswered only where given.
  ConversationState next({
    String? id,
    List<AssistantTurn>? turns,
    bool? reading,
    Asking? asking,
    Unanswered? unanswered,
    bool? keeps,
  }) => ConversationState(
    id: id ?? this.id,
    turns: turns ?? this.turns,
    reading: reading ?? this.reading,
    asking: asking,
    unanswered: unanswered,
    keeps: keeps ?? this.keeps,
  );

  @override
  List<Object?> get props => [id, turns, reading, asking, unanswered, keeps];
}

/// Who [choice] is, as a conversation names it.
AssistantRef assistantRefOf(AssistantChoice choice) => switch (choice) {
  GrantedAssistant(:final assistant) => AssistantRef(id: assistant.id),
  PersonalAssistant(:final assistant) => AssistantRef(
    id: assistant.id,
    own: true,
  ),
};

/// A conversation with an assistant (ADR 0021, D7, D47, D51, D52): asks
/// [_choice] each question with the conversation so far, answers the
/// model's lookups on the device within [_scope], shows it an image only
/// where it reads them and the person chose or approves it (D12), and
/// keeps each turn, sealed, once it is answered, without its images:
/// nothing of a question stopped or failed, and nothing at all where the
/// device can't seal it. Continues the kept conversation whose id it is
/// given, if any.
class ConversationCubit({
  required final AssistantRepository _assistants,
  required final AssistantLookups _lookups,
  required final ConversationRepository _conversations,

  /// Who answers; null where the conversation's assistant is no longer
  /// there, which asks nothing.
  required final AssistantChoice? _choice,

  /// Who answers, as the conversation is kept.
  required final AssistantRef _assistant,
  required final AssistantScope _scope,
  String? conversationId,

  /// What the conversation is for, which the model is told with every
  /// question.
  final AssistantTask _task = AssistantTask.ask,

  /// What a new conversation is called; its first question when null.
  final String? _title,

  /// The language the app speaks to the person, as a BCP 47 tag, which a
  /// check is answered in.
  final String? _answerIn,

  /// The effort every question asks at, one [_choice] offers (D63); null
  /// for the assistant's own.
  final LlmEffort? _effort,
}) extends Cubit<ConversationState> {
  this
    : super(
        ConversationState(
          id: conversationId,
          reading: conversationId != null,
        ),
      );

  /// How many rounds of lookups a question gets: the round after is told
  /// to answer with what it found, and lookups asked for after that end
  /// the turn.
  static const maxLookupRounds = 8;

  StreamSubscription<LlmEvent>? _answering;
  Completer<LlmFinished>? _answered;
  Completer<bool>? _approval;
  var _stopping = false;

  /// Whether the assistant answering reads images.
  bool get _readsImages => _choice?.images ?? false;

  /// Reads whether this device keeps the conversation and, where it
  /// continues one, its turns.
  Future<void> open() async {
    final keeps = await _conversations.keeps();
    var turns = const <AssistantTurn>[];
    if (state.id case final id?) {
      try {
        turns = await _conversations.turnsOf(id);
      } on Exception catch (error) {
        log('Reading a conversation failed', name: _log, error: error);
      }
    }
    if (!isClosed) {
      emit(state.next(turns: turns, reading: false, keeps: keeps));
    }
  }

  /// Asks [question] with the parts [chosen], one of which holds something;
  /// nothing while a question is on its way or the turns are read. An
  /// image chosen or attached goes only to an assistant that reads
  /// images, which is told where one can't be had.
  Future<void> ask(String question, List<AssistantPart> chosen) async {
    final sent = [
      for (final part in chosen)
        if (_readsImages ||
            (part.kind != AssistantPartKind.image && part.image == null))
          part,
    ];
    if (question.trim().isEmpty && sent.isEmpty) {
      return;
    }
    final images = <String, LlmImage>{};
    for (final part in sent) {
      if (part.kind == AssistantPartKind.image) {
        try {
          if (await _lookups.chosenImage(part.text) case final image?) {
            images[part.text] = image;
          }
        } on Exception catch (error) {
          log('Reading an image failed', name: _log, error: error);
        }
      }
    }
    await _ask(questionMessage(question, sent, images: images));
  }

  /// Shows the model the image it asks to see, where [approved], or tells
  /// it the person chose not to.
  void approveImage({required bool approved}) {
    if (_approval case final approval? when !approval.isCompleted) {
      approval.complete(approved);
    }
  }

  /// Asks the question that got no answer again.
  Future<void> retry() async {
    if (state.unanswered case Unanswered(:final question)) {
      await _ask(question);
    }
  }

  /// Stops the answer on its way; its question can be asked again.
  Future<void> stop() async {
    if (state.asking == null) {
      return;
    }
    _stopping = true;
    approveImage(approved: false);
    await _answering?.cancel();
    if (_answered case final answered? when !answered.isCompleted) {
      answered.completeError(const _Stopped());
    }
  }

  Future<void> _ask(LlmMessage question) async {
    final choice = _choice;
    if (choice == null || state.asking != null || state.reading) {
      return;
    }
    _stopping = false;
    final history = [for (final turn in state.turns) ...turn.messages];
    final turn = [question];
    var usage = LlmUsage.none;
    emit(state.next(asking: Asking(messages: [question])));
    try {
      final system = systemPrompt(
        _scope,
        task: _task,
        studysetTitle: await _lookups.titleOf(_scope),
        language: _task == AssistantTask.check
            ? await _lookups.languageOf(_scope)
            : null,
        answerIn: _answerIn,
      );
      final tools = _lookups.toolsFor(_scope, images: _readsImages);
      for (var round = 0; ; round++) {
        if (_stopping) {
          throw const _Stopped();
        }
        final finished = await _answer(
          choice,
          LlmRequest(
            messages: [...history, ...turn],
            // Room for the thinking its effort allows, which counts
            // towards it, and the answer after.
            maxOutputTokens: choice.outputCeilingAt(_effort),
            system: system,
            tools: tools,
            effort: _effort,
          ),
          turn,
        );
        usage = LlmUsage(
          inputTokens: usage.inputTokens + finished.usage.inputTokens,
          outputTokens: usage.outputTokens + finished.usage.outputTokens,
        );
        turn.add(finished.message);
        final calls = finished.message.toolCalls;
        if (calls.isEmpty) {
          break;
        }
        // Every call gets its result, those of the last round too, or the
        // conversation could no longer be sent; the images approved come
        // after them, as a tool's result holds only text.
        final results = <LlmPart>[];
        final shown = <LlmPart>[];
        for (final call in calls) {
          final (result, image) = await _resultOf(call, round, turn);
          results.add(result);
          shown.addAll(image);
        }
        turn.add(LlmMessage.user([...results, ...shown]));
        if (round > maxLookupRounds) {
          break;
        }
        if (!isClosed) {
          emit(state.next(asking: Asking(messages: [...turn])));
        }
      }
    } on AssistantFailed catch (failure) {
      _unanswered(Unanswered(question: question, failure: failure));
      return;
    } on _Stopped {
      _unanswered(Unanswered(question: question));
      return;
    }
    await _keep(question, turn, usage);
  }

  void _unanswered(Unanswered unanswered) {
    if (!isClosed) {
      emit(state.next(unanswered: unanswered));
    }
  }

  /// [request]'s answer, its text shown as it comes after the [turn] so
  /// far.
  Future<LlmFinished> _answer(
    AssistantChoice choice,
    LlmRequest request,
    List<LlmMessage> turn,
  ) {
    final answered = _answered = Completer<LlmFinished>();
    final messages = [...turn];
    var text = '';
    LlmFinished? finished;
    _answering = _assistants
        .ask(choice, request)
        .listen(
          (event) {
            switch (event) {
              case LlmTextDelta(text: final more):
                text += more;
                if (!isClosed) {
                  emit(
                    state.next(
                      asking: Asking(messages: messages, text: text),
                    ),
                  );
                }
              case final LlmFinished whole:
                finished = whole;
            }
          },
          onError: (Object error) {
            _answering = null;
            if (!answered.isCompleted) {
              answered.completeError(switch (error) {
                final AssistantFailed failure => failure,
                _ => const AssistantFailed(AssistantProblem.failed),
              });
            }
          },
          onDone: () {
            _answering = null;
            if (answered.isCompleted) {
              return;
            }
            switch (finished) {
              case final whole?:
                answered.complete(whole);
              case null:
                answered.completeError(
                  const AssistantFailed(AssistantProblem.failed),
                );
            }
          },
          cancelOnError: true,
        );
    return answered.future;
  }

  /// [call]'s result in [round], with the image it shows: the lookup's
  /// within the scope for the first [maxLookupRounds], then an error
  /// telling the model to answer. An image the model asks to see goes
  /// once the person approves it, the [turn] so far shown meanwhile.
  Future<(LlmToolResult, List<LlmPart>)> _resultOf(
    LlmToolCall call,
    int round,
    List<LlmMessage> turn,
  ) async {
    (LlmToolResult, List<LlmPart>) refused(String why) => (
      LlmToolResult(callId: call.id, content: why, isError: true),
      const [],
    );
    if (round == maxLookupRounds) {
      return refused('No more lookups: answer with what you found.');
    }
    if (round > maxLookupRounds) {
      return refused('The question ends here.');
    }
    try {
      if (_readsImages && (LookupKind.ofTool(call.name)?.showsImage ?? false)) {
        final asked = await _lookups.askedImage(call, _scope);
        if (asked == null) {
          return refused('There is no such image within reach.');
        }
        if (!await _approve(asked, turn)) {
          return refused('The person chose not to show it.');
        }
        final image = await _lookups.imageOf(asked, _scope);
        if (image == null) {
          return refused('That image cannot be had now.');
        }
        return (
          LlmToolResult(callId: call.id, content: 'The image follows.'),
          [LlmText(asked.label), image],
        );
      }
      return (
        await _lookups.answer(call, _scope, images: _readsImages),
        const <LlmPart>[],
      );
    } on Exception catch (error) {
      log('A lookup failed', name: _log, error: error);
      return refused('The lookup failed.');
    }
  }

  /// Whether the person approves showing the model [asked], which the
  /// sheet asks after the [turn] so far; never once they stopped.
  Future<bool> _approve(AskedImage asked, List<LlmMessage> turn) async {
    if (_stopping || isClosed) {
      return false;
    }
    final approval = _approval = Completer<bool>();
    emit(
      state.next(
        asking: Asking(messages: [...turn], approving: asked),
      ),
    );
    final approved = await approval.future;
    _approval = null;
    if (!isClosed) {
      emit(state.next(asking: Asking(messages: [...turn])));
    }
    return approved;
  }

  /// Keeps the turn [messages] answered, starting the conversation with
  /// its first [question]; where this device keeps none, in this sheet
  /// alone.
  Future<void> _keep(
    LlmMessage question,
    List<LlmMessage> messages,
    LlmUsage usage,
  ) async {
    var id = state.id;
    var keeps = state.keeps;
    String? turnId;
    if (keeps) {
      try {
        id ??= await _conversations.start(
          question: _title ?? _titleOf(question),
          assistant: _assistant,
          scope: _scope,
          task: _task,
        );
        turnId = await _conversations.keep(id, messages, usage);
      } on ConversationNotKept {
        keeps = false;
      } on Exception catch (error) {
        log('Keeping a turn failed', name: _log, error: error);
        keeps = false;
      }
    }
    if (isClosed) {
      return;
    }
    emit(
      state.next(
        id: id,
        turns: [
          ...state.turns,
          AssistantTurn(
            id: turnId ?? 'unkept-${state.turns.length + 1}',
            messages: withoutImages(messages),
            usage: usage,
            writtenAt: clock.now().toUtc(),
          ),
        ],
        keeps: keeps,
      ),
    );
  }

  /// What titles a conversation begun with [question]: the question, or
  /// the first part sent where it went alone.
  static String _titleOf(LlmMessage question) {
    final asked = askedIn(question);
    return asked.question.isNotEmpty
        ? asked.question
        : asked.parts.firstOrNull?.text ?? '';
  }

  @override
  Future<void> close() async {
    approveImage(approved: false);
    await _answering?.cancel();
    await super.close();
  }

  static const _log = 'Conversation';
}

/// The person stopped the answer.
final class const _Stopped() implements Exception;
