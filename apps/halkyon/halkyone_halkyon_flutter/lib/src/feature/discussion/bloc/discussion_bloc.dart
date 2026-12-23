import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';

/// One discussion, the question [_questionId] with its answers and
/// comments, and what the person does in it: answering, commenting,
/// editing and deleting their own, accepting an answer to their question,
/// and, as the studyset's author, hiding posts and blocking people.
/// Reading it marks it read; every action reads it anew. Accepting,
/// hiding, showing and deleting show at once (optimistic state), and as
/// they were again where the instance refuses or can't be reached;
/// writing waits for the instance, [DiscussionState.busy] meanwhile.
class DiscussionBloc(
  final DiscussionRepository _discussions, {
  required final String _questionId,
}) extends Bloc<DiscussionEvent, DiscussionState> {
  this : super(const DiscussionState()) {
    on<DiscussionEventLoaded>((event, emit) async {
      await _load(emit);
      if (state.status == DiscussionStatus.ready) {
        try {
          await _discussions.markSeen(_questionId);
        } on Object catch (error) {
          log('Marking read failed', name: 'Discussions', error: error);
        }
      }
    });
    on<DiscussionEventAnswered>(
      (event, emit) => _act(
        emit,
        () => _discussions.answer(_questionId, event.content),
        DiscussionOutcome.answered,
      ),
    );
    on<DiscussionEventCommented>(
      (event, emit) => _act(
        emit,
        () => _discussions.comment(event.onId, event.text),
        DiscussionOutcome.commented,
      ),
    );
    on<DiscussionEventEdited>(
      (event, emit) => _act(
        emit,
        () =>
            _discussions.edit(event.postId, event.content, title: event.title),
        DiscussionOutcome.edited,
      ),
    );
    on<DiscussionEventCommentEdited>(
      (event, emit) => _act(
        emit,
        () => _discussions.editComment(event.commentId, event.text),
        DiscussionOutcome.edited,
      ),
    );
    on<DiscussionEventDeleted>(
      (event, emit) => _act(
        emit,
        () => _discussions.delete(event.postId),
        DiscussionOutcome.deleted,
        shown: (discussion) => discussion.withPost(
          event.postId,
          (post) => post.copyWith(deleted: true),
        ),
      ),
    );
    on<DiscussionEventAccepted>(
      (event, emit) => _act(
        emit,
        () => _discussions.accept(_questionId, event.answerId),
        event.answerId == null
            ? DiscussionOutcome.unaccepted
            : DiscussionOutcome.accepted,
        shown: (discussion) => discussion.withAccepted(event.answerId),
      ),
    );
    on<DiscussionEventHidden>(
      (event, emit) => _act(
        emit,
        () => _discussions.hide(event.postId, hidden: event.hidden),
        event.hidden ? DiscussionOutcome.hidden : DiscussionOutcome.shown,
        shown: (discussion) => discussion.withPost(
          event.postId,
          (post) => post.copyWith(hidden: event.hidden),
        ),
      ),
    );
    on<DiscussionEventBlocked>(
      (event, emit) => _act(
        emit,
        () => _discussions.block(event.person),
        DiscussionOutcome.blocked,
      ),
    );
  }

  Future<void> _load(Emitter<DiscussionState> emit) async {
    try {
      final discussion = await _discussions.read(_questionId);
      emit(
        state.copyWith(status: DiscussionStatus.ready, discussion: discussion),
      );
    } on DiscussionMissing {
      emit(state.copyWith(status: DiscussionStatus.missing));
    } on Object catch (error) {
      log('Reading the discussion failed', name: 'Discussions', error: error);
      if (state.discussion == null) {
        emit(state.copyWith(status: DiscussionStatus.unreachable));
      }
    }
  }

  /// Does [action], then reads the discussion anew, saying how it went.
  ///
  /// Given what the action makes of the discussion ([shown]), it shows that
  /// at once rather than being busy until the instance answers, and the
  /// discussion as it was again where the action fails.
  Future<void> _act(
    Emitter<DiscussionState> emit,
    Future<void> Function() action,
    DiscussionOutcome outcome, {
    Discussion Function(Discussion discussion)? shown,
  }) async {
    final before = state.discussion;
    if (shown != null && before != null) {
      emit(state.copyWith(discussion: shown(before)));
    } else {
      emit(state.copyWith(busy: true));
    }
    void putBack() {
      if (shown != null && before != null) {
        emit(state.copyWith(discussion: before));
      }
    }

    try {
      await action();
      await _load(emit);
      emit(
        state.copyWith(
          busy: false,
          outcome: outcome,
          refusal: null,
          outcomes: state.outcomes + 1,
        ),
      );
    } on DiscussionRefusedException catch (error) {
      putBack();
      emit(
        state.copyWith(
          busy: false,
          outcome: DiscussionOutcome.refused,
          refusal: error.reason,
          outcomes: state.outcomes + 1,
        ),
      );
    } on Object catch (error) {
      log('Acting in a discussion failed', name: 'Discussions', error: error);
      putBack();
      await _load(emit);
      emit(
        state.copyWith(
          busy: false,
          outcome: DiscussionOutcome.failed,
          outcomes: state.outcomes + 1,
        ),
      );
    }
  }
}

/// Whether the discussion could be read: still reading, read, gone (or not
/// the person's to see), or the instance unreachable.
enum DiscussionStatus() {
  loading,
  ready,
  missing,
  unreachable,
}

/// What an action came to.
enum DiscussionOutcome() {
  answered,
  commented,
  edited,
  deleted,
  accepted,
  unaccepted,
  hidden,
  shown,
  blocked,

  /// Refused, for the state's refusal.
  refused,

  /// The instance couldn't be reached.
  failed,
}

/// A discussion as read, whether an action is under way ([busy]), and how
/// the last one went: its [outcome] (with [refusal] when refused);
/// [outcomes] counts them, so the same outcome twice is told twice.
final class const DiscussionState({
  final DiscussionStatus status = DiscussionStatus.loading,
  final Discussion? discussion,
  final bool busy = false,
  final DiscussionOutcome? outcome,
  final DiscussionRefusal? refusal,
  final int outcomes = 0,
}) with Equatable {
  DiscussionState copyWith({
    DiscussionStatus? status,
    Discussion? discussion,
    bool? busy,
    DiscussionOutcome? outcome,
    Object? refusal = _keep,
    int? outcomes,
  }) => DiscussionState(
    status: status ?? this.status,
    discussion: discussion ?? this.discussion,
    busy: busy ?? this.busy,
    outcome: outcome ?? this.outcome,
    refusal: identical(refusal, _keep)
        ? this.refusal
        : refusal as DiscussionRefusal?,
    outcomes: outcomes ?? this.outcomes,
  );

  @override
  List<Object?> get props => [
    status,
    discussion,
    busy,
    outcome,
    refusal,
    outcomes,
  ];
}

/// What `DiscussionState.copyWith` keeps as it is.
const _keep = Object();

/// What happens in a discussion.
sealed class const DiscussionEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Read it (anew).
final class const DiscussionEventLoaded() extends DiscussionEvent;

/// The person answers, saying [content].
final class const DiscussionEventAnswered(final RichContent content)
    extends DiscussionEvent {
  @override
  List<Object?> get props => [content];
}

/// The person comments [text] on [onId], the question or an answer.
final class const DiscussionEventCommented(
  final String onId,
  final String text,
) extends DiscussionEvent {
  @override
  List<Object?> get props => [onId, text];
}

/// The person changes their question or answer [postId] to say [content],
/// and a question's [title].
final class const DiscussionEventEdited(
  final String postId,
  final RichContent content, {
  final String? title,
}) extends DiscussionEvent {
  @override
  List<Object?> get props => [postId, content, title];
}

/// The person changes their comment [commentId] to say [text].
final class const DiscussionEventCommentEdited(
  final String commentId,
  final String text,
) extends DiscussionEvent {
  @override
  List<Object?> get props => [commentId, text];
}

/// The person deletes their post [postId].
final class const DiscussionEventDeleted(final String postId)
    extends DiscussionEvent {
  @override
  List<Object?> get props => [postId];
}

/// The asker accepts [answerId]; null accepts none.
final class const DiscussionEventAccepted(final String? answerId)
    extends DiscussionEvent {
  @override
  List<Object?> get props => [answerId];
}

/// The author hides the post [postId], or shows it again.
final class const DiscussionEventHidden(
  final String postId, {
  required final bool hidden,
}) extends DiscussionEvent {
  @override
  List<Object?> get props => [postId, hidden];
}

/// The author keeps [person] from writing on their studysets.
final class const DiscussionEventBlocked(final PublicPerson person)
    extends DiscussionEvent {
  @override
  List<Object?> get props => [person];
}
