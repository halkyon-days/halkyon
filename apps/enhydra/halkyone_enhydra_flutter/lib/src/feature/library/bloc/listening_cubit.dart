import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/guide_player.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// What to listen to (ADR 0038, D16): a library item's recording, as a
/// lesson of [courseId] where it was opened from one.
final class const ListeningPlan({
  required final LibraryItem item,
  required final LibraryAudio audio,
  final String? courseId,
}) with Equatable {
  /// How long it plays, as the manifest says.
  Duration get length => Duration(seconds: audio.durationSeconds);

  @override
  List<Object?> get props => [item.id, audio.file, courseId];
}

/// Where the listening stands: [loading] until the recording plays,
/// [failed] where it can't.
enum ListeningPhase() {
  loading,
  playing,
  paused,
  done,
  failed,
}

final class const ListeningState({
  final ListeningPhase phase = ListeningPhase.loading,
  final Duration position = Duration.zero,
}) with Equatable {
  @override
  List<Object?> get props => [phase, position];
}

/// A recording of the library playing (ADR 0038, D16): play and pause, and
/// seeking. Played to its end, it is kept as a sitting of the item
/// ([libraryPracticeId]) of its whole length, so the figures count it, and
/// as its course's lesson done where it was one; stopped before, nothing is
/// kept.
class ListeningCubit(
  final ListeningPlan plan, {
  required final GuidePlayer player,

  /// Where the recording plays from; null where neither the device nor the
  /// instance has it.
  required final Future<GuideSource?> Function() source,

  /// Keeps a sitting (the person's repository).
  required final Future<void> Function(Sitting sitting) keep,

  /// Keeps the course's lesson as done.
  required final Future<void> Function(DoneLesson lesson) lessonDone,
}) extends Cubit<ListeningState> {
  this : super(const ListeningState());

  final _subscriptions = <StreamSubscription<void>>[];
  DateTime? _startedAt;

  /// Starts playing.
  Future<void> start() async {
    _subscriptions
      ..add(
        player.positions.listen((position) {
          if (state.phase == ListeningPhase.playing && !isClosed) {
            emit(ListeningState(phase: state.phase, position: position));
          }
        }),
      )
      ..add(player.finished.listen((_) => unawaited(_finish())));
    try {
      final from = await source();
      if (from == null) {
        throw StateError('No source for ${plan.audio.file}');
      }
      _startedAt = clock.now();
      await player.play(from);
      if (!isClosed && state.phase == ListeningPhase.loading) {
        emit(const ListeningState(phase: ListeningPhase.playing));
      }
    } on Object catch (error) {
      log('Not played: $error', name: 'Library');
      if (!isClosed) {
        emit(const ListeningState(phase: ListeningPhase.failed));
      }
    }
  }

  Future<void> pause() async {
    if (state.phase == ListeningPhase.playing) {
      emit(
        ListeningState(phase: ListeningPhase.paused, position: state.position),
      );
      await player.pause();
    }
  }

  Future<void> resume() async {
    if (state.phase == ListeningPhase.paused) {
      emit(
        ListeningState(phase: ListeningPhase.playing, position: state.position),
      );
      await player.resume();
    }
  }

  Future<void> seek(Duration position) async {
    if (state.phase case ListeningPhase.playing || ListeningPhase.paused) {
      emit(ListeningState(phase: state.phase, position: position));
      await player.seek(position);
    }
  }

  Future<void> _finish() async {
    final startedAt = _startedAt;
    if (isClosed || startedAt == null || state.phase == ListeningPhase.done) {
      return;
    }
    emit(ListeningState(phase: ListeningPhase.done, position: plan.length));
    final seconds = plan.audio.durationSeconds;
    await keep(
      Sitting(
        practiceId: libraryPracticeId(plan.item.id),
        startedAt: startedAt.toUtc(),
        offsetMinutes: startedAt.timeZoneOffset.inMinutes,
        plannedSeconds: seconds,
        satSeconds: seconds,
      ),
    );
    if (plan.courseId case final course?) {
      await lessonDone((course: course, item: plan.item.id));
    }
  }

  @override
  Future<void> close() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    if (state.phase != ListeningPhase.done) {
      unawaited(player.stop());
    }
    return super.close();
  }
}
