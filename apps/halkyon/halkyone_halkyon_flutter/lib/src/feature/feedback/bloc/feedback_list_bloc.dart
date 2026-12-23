import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';

/// A list of threads of reports and suggestions: the person's inbox (no
/// [_publicId] nor [_studysetId]), those on the published studyset
/// [_publicId], or those within the shared space of the studyset
/// [_studysetId] (Halkyon's ADR 0044, D47); and what
/// the person does in them. Every action reads the list anew. Opening a
/// thread shows it read at once, and deciding on one (closing, hiding,
/// declining) shows the decision at once, as it was again where the
/// instance can't record it (optimistic state); accepting a suggestion,
/// which changes the person's content and may not take, waits for it.
class FeedbackListBloc(
  final FeedbackRepository _feedback, {
  final String? _publicId,
  final String? _studysetId,

  /// Where given, the handle of the one writer whose threads alone are
  /// listed (Halkyon's ADR 0065, D17: a member's, from the Share sheet).
  final String? _writer,
}) extends Bloc<FeedbackListEvent, FeedbackListState> {
  this : super(const FeedbackListState()) {
    on<FeedbackListEventLoaded>((event, emit) => _load(emit));
    on<FeedbackListEventOpened>((event, emit) async {
      final thread = event.thread;
      if (thread.forMe && thread.kind == FeedbackKind.suggestion) {
        try {
          final current = await _feedback.currentOf(thread.target);
          emit(
            state.copyWith(
              current: {...state.current, thread.threadId: current},
            ),
          );
        } on Object catch (error) {
          log('Reading the item failed', name: 'Feedback', error: error);
        }
      }
      if (thread.unseen) {
        // Read at once; where the instance doesn't record it, it says so
        // as the list is next read, and nobody need be told.
        emit(state.copyWith(threads: _replaced(thread.seen)));
        try {
          await _feedback.markSeen(thread);
        } on Object catch (error) {
          log('Marking read failed', name: 'Feedback', error: error);
          return;
        }
        await _load(emit);
      }
    });
    on<FeedbackListEventReplied>(
      (event, emit) => _act(
        emit,
        () => _feedback.reply(event.thread, event.body),
        outcome: FeedbackOutcome.replied,
      ),
    );
    on<FeedbackListEventDecided>(
      (event, emit) => _act(
        emit,
        () => _feedback.decide(event.thread, event.decision),
        outcome: FeedbackOutcome.decided,
        shown: event.thread.decided(event.decision),
      ),
    );
    on<FeedbackListEventAccepted>(
      (event, emit) => _act(
        emit,
        () => _feedback.accept(event.thread),
        outcome: FeedbackOutcome.accepted,
      ),
    );
    on<FeedbackListEventBlocked>(
      (event, emit) => _act(
        emit,
        () => _feedback.block(event.person),
        outcome: FeedbackOutcome.blocked,
      ),
    );
  }

  Future<void> _load(Emitter<FeedbackListState> emit) async {
    try {
      final threads = switch ((_publicId, _studysetId)) {
        (final publicId?, _) => await _feedback.threadsOf(publicId),
        (_, final studysetId?) => await _feedback.threadsInSpaceOf(
          studysetId,
        ),
        _ => await _feedback.inbox(),
      };
      emit(
        FeedbackListState(
          status: FeedbackListStatus.ready,
          threads: switch (_writer) {
            final writer? => [
              for (final thread in threads)
                if (thread.writer.handle == writer) thread,
            ],
            null => threads,
          },
          current: state.current,
        ),
      );
    } on Object catch (error) {
      log('Reading feedback failed', name: 'Feedback', error: error);
      emit(const FeedbackListState(status: FeedbackListStatus.unreachable));
    }
  }

  /// The threads with [thread] in place of the one of its ID.
  List<FeedbackThread> _replaced(FeedbackThread thread) => [
    for (final each in state.threads)
      if (each.threadId == thread.threadId) thread else each,
  ];

  /// Does [action], says [outcome] once it is done, and reads the list
  /// anew; says what went wrong otherwise. Given the thread as the action
  /// leaves it ([shown]), shows it so at once, and as it was again where
  /// the action fails.
  Future<void> _act(
    Emitter<FeedbackListState> emit,
    Future<void> Function() action, {
    FeedbackOutcome? outcome,
    FeedbackThread? shown,
  }) async {
    final before = shown == null ? null : state.byId(shown.threadId);
    if (shown != null) {
      emit(state.copyWith(threads: _replaced(shown)));
    }
    void putBack() {
      if (before != null) {
        emit(state.copyWith(threads: _replaced(before)));
      }
    }

    try {
      await action();
    } on SuggestionNotTaken {
      putBack();
      emit(state.copyWith(outcome: FeedbackOutcome.notTaken));
      return;
    } on Object catch (error) {
      log('Acting on feedback failed', name: 'Feedback', error: error);
      putBack();
      emit(state.copyWith(outcome: FeedbackOutcome.failed));
      return;
    }
    await _load(emit);
    if (outcome != null) {
      emit(state.copyWith(outcome: outcome));
    }
  }
}

/// Where the list stands.
enum FeedbackListStatus() {
  loading,
  ready,
  unreachable,
}

/// What an action came to, said once.
enum FeedbackOutcome() {
  replied,
  decided,
  accepted,
  blocked,

  /// A suggestion that couldn't be taken.
  notTaken,

  /// The instance couldn't be reached.
  failed,
}

/// The list as its screen shows it, with the author's own items that
/// suggestions opened would change ([current], their payloads' JSON by
/// thread, null for one gone).
final class const FeedbackListState({
  final FeedbackListStatus status = FeedbackListStatus.loading,
  final List<FeedbackThread> threads = const [],
  final Map<String, Map<String, Object?>?> current = const {},
  final FeedbackOutcome? outcome,
}) with Equatable {
  /// This state with [threads] and [current] as given, and [outcome]
  /// (cleared unless given).
  FeedbackListState copyWith({
    List<FeedbackThread>? threads,
    Map<String, Map<String, Object?>?>? current,
    FeedbackOutcome? outcome,
  }) => FeedbackListState(
    status: status,
    threads: threads ?? this.threads,
    current: current ?? this.current,
    outcome: outcome,
  );

  /// The thread [threadId] as read last; null when it is gone.
  FeedbackThread? byId(String threadId) =>
      threads.where((thread) => thread.threadId == threadId).firstOrNull;

  @override
  List<Object?> get props => [status, threads, current, outcome];
}

/// What happens to the list.
sealed class const FeedbackListEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The list shows, or is asked for anew.
final class const FeedbackListEventLoaded() extends FeedbackListEvent;

/// The person opened [thread]: it is read, and a suggestion to them shows
/// beside their own item.
final class const FeedbackListEventOpened(final FeedbackThread thread)
    extends FeedbackListEvent {
  @override
  List<Object?> get props => [thread];
}

/// The person replied [body] in [thread].
final class const FeedbackListEventReplied(
  final FeedbackThread thread,
  final String body,
) extends FeedbackListEvent {
  @override
  List<Object?> get props => [thread, body];
}

/// The author decided [decision] on [thread].
final class const FeedbackListEventDecided(
  final FeedbackThread thread,
  final FeedbackDecision decision,
) extends FeedbackListEvent {
  @override
  List<Object?> get props => [thread, decision];
}

/// The author takes the suggestion [thread] into their studyset.
final class const FeedbackListEventAccepted(final FeedbackThread thread)
    extends FeedbackListEvent {
  @override
  List<Object?> get props => [thread];
}

/// The author keeps [person] from writing on their studysets.
final class const FeedbackListEventBlocked(final PublicPerson person)
    extends FeedbackListEvent {
  @override
  List<Object?> get props => [person];
}
