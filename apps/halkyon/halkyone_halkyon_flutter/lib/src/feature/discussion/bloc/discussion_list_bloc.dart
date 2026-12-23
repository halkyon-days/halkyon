import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';

/// A list of questions: those on the published studyset [_publicId] (within
/// [_topic], or about [_item] alone), found by what their titles say, a
/// page at a time; or, without a studyset, the discussions the person
/// follows (their inbox). Asks new questions, and reads anew whenever the
/// person wrote something.
class DiscussionListBloc(
  final DiscussionRepository _discussions, {
  final String? _publicId,
  final String? _topic,
  final DiscussionTarget? _item,
}) extends Bloc<DiscussionListEvent, DiscussionListState> {
  this : super(const DiscussionListState()) {
    _changes = _discussions.changes.listen(
      (_) => add(const DiscussionListEventLoaded()),
    );
    on<DiscussionListEventLoaded>((event, emit) => _load(emit, state.query));
    on<DiscussionListEventQueryChanged>(
      (event, emit) => _load(emit, event.query),
    );
    on<DiscussionListEventMoreRequested>((event, emit) async {
      final publicId = _publicId;
      if (publicId == null || !state.hasMore || state.loadingMore) {
        return;
      }
      emit(state.copyWith(loadingMore: true));
      final reading = ++_reading;
      try {
        final more = await _discussions.list(
          publicId,
          topic: _topic,
          item: _item,
          query: state.query,
          page: _page + 1,
        );
        if (reading != _reading) {
          return;
        }
        _page++;
        emit(
          state.copyWith(
            questions: [...state.questions, ...more],
            hasMore: more.length >= DiscussionRepository.page,
            loadingMore: false,
          ),
        );
      } on Object catch (error) {
        log('Reading more questions failed', name: 'Discussions', error: error);
        emit(state.copyWith(loadingMore: false));
      }
    });
    on<DiscussionListEventAsked>((event, emit) async {
      final publicId = _publicId;
      if (publicId == null) {
        return;
      }
      emit(state.copyWith(asking: true));
      try {
        final id = await _discussions.ask(
          publicId,
          event.target,
          event.title,
          event.content,
        );
        emit(
          state.copyWith(
            asking: false,
            asked: id,
            refusal: null,
            failed: false,
          ),
        );
      } on DiscussionRefusedException catch (error) {
        emit(state.copyWith(asking: false, refusal: error.reason));
      } on Object catch (error) {
        log('Asking failed', name: 'Discussions', error: error);
        emit(state.copyWith(asking: false, failed: true));
      }
    });
  }

  late final StreamSubscription<void> _changes;

  /// Which reading is the latest: an older one's answer is dropped.
  var _reading = 0;

  /// The last page read.
  var _page = 0;

  Future<void> _load(Emitter<DiscussionListState> emit, String query) async {
    final reading = ++_reading;
    if (query != state.query || state.status != DiscussionListStatus.ready) {
      emit(state.copyWith(query: query));
    }
    try {
      final publicId = _publicId;
      final questions = publicId == null
          ? await _discussions.inbox()
          : await _discussions.list(
              publicId,
              topic: _topic,
              item: _item,
              query: query,
            );
      final refusal = publicId == null
          ? null
          : await _discussions.askRefusal(publicId);
      if (reading != _reading) {
        return;
      }
      _page = 0;
      emit(
        state.copyWith(
          status: DiscussionListStatus.ready,
          questions: questions,
          hasMore:
              publicId != null && questions.length >= DiscussionRepository.page,
          askRefusal: refusal,
        ),
      );
    } on Object catch (error) {
      log('Reading questions failed', name: 'Discussions', error: error);
      if (reading == _reading) {
        emit(state.copyWith(status: DiscussionListStatus.unreachable));
      }
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await super.close();
  }
}

/// Whether a list could be read yet.
enum DiscussionListStatus() {
  loading,
  ready,
  unreachable,
}

/// A list of questions as read: those found by [query], whether more pages
/// may follow, why the person may not ask ([askRefusal]; null when they
/// may), and how the last question asked went: [asked] (its id), refused
/// for [refusal], or [failed] (the instance unreachable).
final class const DiscussionListState({
  final DiscussionListStatus status = DiscussionListStatus.loading,
  final List<DiscussionSummary> questions = const [],
  final String query = '',
  final bool hasMore = false,
  final bool loadingMore = false,
  final DiscussionRefusal? askRefusal,
  final bool asking = false,
  final String? asked,
  final DiscussionRefusal? refusal,
  final bool failed = false,
}) with Equatable {
  DiscussionListState copyWith({
    DiscussionListStatus? status,
    List<DiscussionSummary>? questions,
    String? query,
    bool? hasMore,
    bool? loadingMore,
    Object? askRefusal = _keep,
    bool? asking,
    Object? asked = _keep,
    Object? refusal = _keep,
    bool? failed,
  }) => DiscussionListState(
    status: status ?? this.status,
    questions: questions ?? this.questions,
    query: query ?? this.query,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    askRefusal: identical(askRefusal, _keep)
        ? this.askRefusal
        : askRefusal as DiscussionRefusal?,
    asking: asking ?? this.asking,
    asked: identical(asked, _keep) ? this.asked : asked as String?,
    refusal: identical(refusal, _keep)
        ? this.refusal
        : refusal as DiscussionRefusal?,
    failed: failed ?? this.failed,
  );

  @override
  List<Object?> get props => [
    status,
    questions,
    query,
    hasMore,
    loadingMore,
    askRefusal,
    asking,
    asked,
    refusal,
    failed,
  ];
}

/// What `DiscussionListState.copyWith` keeps as it is.
const _keep = Object();

/// What happens to a list of questions.
sealed class const DiscussionListEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Read it (anew).
final class const DiscussionListEventLoaded() extends DiscussionListEvent;

/// Find the questions whose titles say [query].
final class const DiscussionListEventQueryChanged(final String query)
    extends DiscussionListEvent {
  @override
  List<Object?> get props => [query];
}

/// Read the next page.
final class const DiscussionListEventMoreRequested()
    extends DiscussionListEvent;

/// Ask [title], saying [content], about [target].
final class const DiscussionListEventAsked(
  final DiscussionTarget target,
  final String title,
  final RichContent content,
) extends DiscussionListEvent {
  @override
  List<Object?> get props => [target, title, content];
}
