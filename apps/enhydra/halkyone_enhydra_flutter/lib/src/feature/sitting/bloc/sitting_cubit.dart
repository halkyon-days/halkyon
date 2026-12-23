import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_enhydra_flutter/src/core/device/screen_awake.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/bell_player.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/guide_player.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// What to sit (ADR 0038, D6): a practice, or none for the silent timer,
/// for [minutes]; the silent timer with a sound of the library looped under
/// it where [sound] names its recording (D16).
final class const SittingPlan({
  final String? practiceId,
  required final int minutes,
  final ({String item, String file})? sound,
}) with Equatable {
  @override
  List<Object?> get props => [practiceId, minutes, sound];
}

/// Where a sitting stands.
enum SittingPhase() {
  sitting,
  paused,
  done,
}

/// A sitting's state: how long it is planned, how long was sat, and where
/// it stands.
final class const SittingState({
  required final Duration planned,
  required final Duration elapsed,
  required final SittingPhase phase,
}) with Equatable {
  /// What is left of it.
  Duration get remaining =>
      elapsed >= planned ? Duration.zero : planned - elapsed;

  /// How much of it has passed, from 0 to 1.
  double get fraction => planned == Duration.zero
      ? 1
      : (elapsed.inMilliseconds / planned.inMilliseconds).clamp(0, 1);

  @override
  List<Object?> get props => [planned, elapsed, phase];
}

/// The shortest sitting kept when ended early (D6): under a minute is a
/// start, not a sitting.
const shortestKept = Duration(minutes: 1);

/// A sitting under way (ADR 0038, D6). Its time comes from the clock, never
/// from counting ticks, so a device that slept keeps the time true; the
/// ticks only show it. The bell rings at the start where the person wants
/// it, between every [EnhydraSettings.intervalMinutes], and at the end;
/// the screen stays on while it runs where they want that. Sat to its end,
/// it is kept whole; ended early, [end] keeps what was sat, from a minute
/// on.
class SittingCubit(
  final SittingPlan plan, {
  required final EnhydraSettings settings,
  required final BellPlayer bells,
  required final ScreenAwake screen,

  /// Keeps a sitting (the person's repository).
  required final Future<void> Function(Sitting sitting) keep,

  /// Plays the plan's sound, looped while it runs (D16).
  final GuidePlayer sound = const NoGuidePlayer(),

  /// Where the plan's sound plays from; null for none.
  final Future<GuideSource?> Function()? soundSource,
}) extends Cubit<SittingState> {
  this
    : super(
        SittingState(
          planned: Duration(minutes: plan.minutes),
          elapsed: Duration.zero,
          phase: SittingPhase.paused,
        ),
      );

  Timer? _ticks;
  DateTime? _startedAt;

  /// When it last started running; null while paused.
  DateTime? _runningSince;

  /// What was sat before [_runningSince].
  var _sat = Duration.zero;

  /// How many bells rang between.
  var _intervals = 0;

  Duration get _elapsed => switch (_runningSince) {
    final since? => _sat + clock.now().difference(since),
    null => _sat,
  };

  /// Starts it.
  void start() {
    _startedAt = clock.now();
    if (settings.startBell) {
      unawaited(bells.ring(settings.bell));
    }
    if (settings.keepScreenOn) {
      unawaited(screen.keepOn(on: true));
    }
    if (soundSource != null) {
      unawaited(_startSound());
    }
    _run();
  }

  var _soundPlaying = false;

  /// Loops the plan's sound; a sound that can't play leaves the sitting
  /// silent, as a bell that can't ring.
  Future<void> _startSound() async {
    try {
      if (await soundSource!() case final source?) {
        await sound.play(source, loop: true);
        if (isClosed || state.phase == SittingPhase.done) {
          // Ended while the sound was being fetched.
          await sound.stop();
          return;
        }
        _soundPlaying = true;
        if (state.phase == SittingPhase.paused) {
          await sound.pause();
        }
      }
    } on Object catch (error) {
      log('The sound not played: $error', name: 'Sitting');
    }
  }

  /// Pauses it: the time stands.
  void pause() {
    if (state.phase != SittingPhase.sitting) {
      return;
    }
    _sat = _elapsed;
    _runningSince = null;
    _ticks?.cancel();
    if (_soundPlaying) {
      unawaited(sound.pause());
    }
    emit(
      SittingState(
        planned: state.planned,
        elapsed: _sat,
        phase: SittingPhase.paused,
      ),
    );
  }

  /// Runs on from where it was paused.
  void resume() {
    if (state.phase == SittingPhase.paused && _startedAt != null) {
      if (_soundPlaying) {
        unawaited(sound.resume());
      }
      _run();
    }
  }

  void _run() {
    _runningSince = clock.now();
    _ticks?.cancel();
    _ticks = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _tick();
  }

  void _tick() {
    final elapsed = _elapsed;
    if (elapsed >= state.planned) {
      unawaited(_finish());
      return;
    }
    final interval = settings.intervalMinutes;
    if (interval > 0) {
      final due = elapsed.inSeconds ~/ (interval * 60);
      if (due > _intervals) {
        _intervals = due;
        unawaited(bells.ring(settings.bell));
      }
    }
    emit(
      SittingState(
        planned: state.planned,
        elapsed: elapsed,
        phase: SittingPhase.sitting,
      ),
    );
  }

  Future<void> _finish() async {
    _stop();
    emit(
      SittingState(
        planned: state.planned,
        elapsed: state.planned,
        phase: SittingPhase.done,
      ),
    );
    unawaited(bells.ring(settings.bell));
    await _keep(state.planned);
  }

  /// Ends it early, keeping what was sat where [keep] says so and it was a
  /// minute or more; returns whether it was kept.
  Future<bool> end({required bool keep}) async {
    if (state.phase == SittingPhase.done) {
      return false;
    }
    final sat = _elapsed;
    _stop();
    emit(
      SittingState(
        planned: state.planned,
        elapsed: sat,
        phase: SittingPhase.done,
      ),
    );
    if (!keep || sat < shortestKept) {
      return false;
    }
    await _keep(sat);
    return true;
  }

  void _stop() {
    _ticks?.cancel();
    _ticks = null;
    _sat = _elapsed;
    _runningSince = null;
    if (settings.keepScreenOn) {
      unawaited(screen.keepOn(on: false));
    }
    if (_soundPlaying) {
      _soundPlaying = false;
      unawaited(sound.stop());
    }
  }

  Future<void> _keep(Duration sat) async {
    final startedAt = _startedAt;
    if (startedAt == null) {
      return;
    }
    await keep(
      Sitting(
        practiceId: plan.practiceId,
        startedAt: startedAt.toUtc(),
        offsetMinutes: startedAt.timeZoneOffset.inMinutes,
        plannedSeconds: state.planned.inSeconds,
        satSeconds: sat.inSeconds,
      ),
    );
  }

  @override
  Future<void> close() {
    if (_ticks != null) {
      _stop();
    }
    return super.close();
  }
}
