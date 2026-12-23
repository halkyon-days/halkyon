import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_reviews.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';

/// Where a draft's review stands.
enum DraftReviewStatus() {
  /// Reading it.
  loading,

  /// Read: ticked, looked at, accepted or declined.
  ready,

  /// Its thread is gone, or is no draft.
  gone,

  /// Its pack doesn't open here, or its studyset isn't on this device.
  unreadable,

  /// Accepting what is ticked; `progress` says how far.
  accepting,

  /// Accepted: `taken` items.
  accepted,

  /// Declined.
  declined,
}

/// What became of the last action that didn't end the review.
enum DraftReviewOutcome() {
  /// Accepting was cancelled; nothing was taken.
  cancelled,

  /// It names what isn't the studyset's or the draft's, or the thread was
  /// decided meanwhile; nothing was taken.
  notTaken,

  /// It failed (the instance, the device); nothing was taken.
  failed,
}

/// A draft's review (Halkyon's ADR 0065, D6, D7, D16): the draft [threadId]
/// within the shared space of [studysetId], what is ticked, the item shown,
/// and accepting or declining it.
class DraftReviewCubit(
  final FeedbackRepository _feedback,
  final DraftReviews _reviews, {
  required final String studysetId,
  required final String threadId,
}) extends Cubit<DraftReviewState> {
  this : super(const DraftReviewState());

  AbortSignal? _abort;

  /// Reads the thread and its draft.
  Future<void> load() async {
    try {
      final thread = (await _feedback.threadsInSpaceOf(
        studysetId,
      )).where((thread) => thread.threadId == threadId).firstOrNull;
      if (thread == null || thread.kind != FeedbackKind.draft) {
        emit(const DraftReviewState(status: DraftReviewStatus.gone));
        return;
      }
      final review = await _reviews.open(thread);
      emit(
        DraftReviewState(
          status: DraftReviewStatus.ready,
          thread: thread,
          review: review,
          ticked: review.initiallyTicked,
        ),
      );
    } on Object catch (error) {
      log('Reading a draft failed', name: 'Draft', error: error);
      emit(const DraftReviewState(status: DraftReviewStatus.unreadable));
    }
  }

  /// Ticks [keys] or not ([on]), as the review's rules have it.
  void tick(Iterable<DraftKey> keys, {required bool on}) {
    if (state case DraftReviewState(:final review?, :final decidable)
        when decidable) {
      emit(state.copyWith(ticked: review.tick(state.ticked, keys, on: on)));
    }
  }

  /// Shows the item [key].
  void select(DraftKey key) => emit(state.copyWith(selected: key));

  /// Accepts what is ticked, its reply saying [body] of how many of all
  /// were taken.
  Future<void> accept({
    required String Function(int taken, int of) body,
  }) async {
    final DraftReviewState(:thread, :review, :ticked) = state;
    if (thread == null || review == null || !state.decidable) {
      return;
    }
    final abort = _abort = AbortSignal();
    emit(
      state.copyWith(
        status: DraftReviewStatus.accepting,
        progress: (done: 0, total: 1),
      ),
    );
    try {
      final taken = await _reviews.accept(
        thread,
        review,
        ticked,
        body: body,
        abort: abort,
        onProgress: (progress) => emit(state.copyWith(progress: progress)),
      );
      emit(state.copyWith(status: DraftReviewStatus.accepted, taken: taken));
    } on WorkAborted {
      emit(_back(DraftReviewOutcome.cancelled));
    } on SuggestionNotTaken {
      emit(_back(DraftReviewOutcome.notTaken));
    } on Object catch (error) {
      log('Accepting a draft failed', name: 'Draft', error: error);
      emit(_back(DraftReviewOutcome.failed));
    } finally {
      _abort = null;
    }
  }

  /// Asks accepting to stop, undoing what it wrote, until its removals.
  void cancel() => _abort?.abort();

  /// Declines the draft.
  Future<void> decline() async {
    final thread = state.thread;
    if (thread == null || !state.decidable) {
      return;
    }
    try {
      await _feedback.decide(thread, FeedbackDecision.declined);
      emit(state.copyWith(status: DraftReviewStatus.declined));
    } on Object catch (error) {
      log('Declining a draft failed', name: 'Draft', error: error);
      emit(state.copyWith(outcome: DraftReviewOutcome.failed, sequence: true));
    }
  }

  DraftReviewState _back(DraftReviewOutcome outcome) => state.copyWith(
    status: DraftReviewStatus.ready,
    outcome: outcome,
    sequence: true,
  );
}

/// A draft's review as it stands: its [thread] and [review], what is
/// [ticked], the item [selected], how far accepting has come, what it
/// [taken], and the last [outcome] (each a new [sequence] number, so the
/// same outcome twice is told twice).
final class const DraftReviewState({
  final DraftReviewStatus status = DraftReviewStatus.loading,
  final FeedbackThread? thread,
  final DraftReview? review,
  final Set<DraftKey> ticked = const {},
  final DraftKey? selected,
  final DraftProgress? progress,
  final int taken = 0,
  final DraftReviewOutcome? outcome,
  final int sequence = 0,
}) with Equatable {
  /// Whether the person may accept or decline it: a decider's, still open.
  bool get decidable =>
      status == DraftReviewStatus.ready &&
      (thread?.forMe ?? false) &&
      thread?.status == FeedbackStatus.open;

  /// This state with what is given changed; [sequence] true counts a new
  /// outcome.
  DraftReviewState copyWith({
    DraftReviewStatus? status,
    Set<DraftKey>? ticked,
    DraftKey? selected,
    DraftProgress? progress,
    int? taken,
    DraftReviewOutcome? outcome,
    bool sequence = false,
  }) => DraftReviewState(
    status: status ?? this.status,
    thread: thread,
    review: review,
    ticked: ticked ?? this.ticked,
    selected: selected ?? this.selected,
    progress: progress ?? this.progress,
    taken: taken ?? this.taken,
    outcome: outcome ?? this.outcome,
    sequence: sequence ? this.sequence + 1 : this.sequence,
  );

  @override
  List<Object?> get props => [
    status,
    thread,
    review,
    ticked,
    selected,
    progress,
    taken,
    outcome,
    sequence,
  ];
}
