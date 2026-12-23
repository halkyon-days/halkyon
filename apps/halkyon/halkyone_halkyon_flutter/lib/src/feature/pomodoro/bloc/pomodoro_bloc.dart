import 'dart:async';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_run_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

/// The Pomodoro timer of this device and the person's profiles: starts,
/// pauses, skips and stops the timer, ends its phases as they run out, and
/// keeps it on the device while the app is closed (it catches up when the
/// app opens or comes back); changes the profiles in the person's settings,
/// a change to the profile running applying from then on.
///
/// What the system shows of it (notifications, the top bar) follows the
/// state, through `PomodoroPresenter`.
class PomodoroBloc(
  final SettingsRepository _settings,
  final PomodoroRunStore _runs, {

  /// Whether the timer was stopped outside the app while it was gone, so
  /// the timer kept is no more (`PomodoroPlatform.takeStoppedOutside`).
  Future<bool> Function()? stoppedOutside,
}) extends Bloc<PomodoroEvent, PomodoroState> {
  this : super(const PomodoroState()) {
    on<PomodoroEventStarted>(_onStarted);
    on<PomodoroEventSettingsChanged>((event, emit) async {
      final run = state.run;
      // The profile running, as it is now; the one chosen if it is gone.
      final profile =
          event.settings.profiles
              .where((each) => each.id == run?.profile.id)
              .firstOrNull ??
          event.settings.selected;
      await _emit(
        emit,
        settings: event.settings,
        run: run?.withProfile(profile),
      );
    });
    on<PomodoroEventStartRequested>(
      (event, emit) => _emit(
        emit,
        run: (state.run ?? PomodoroRun.ready(state.settings.selected)).started(
          clock.now().toUtc(),
        ),
      ),
    );
    on<PomodoroEventPauseRequested>(
      (event, emit) => _emit(emit, run: state.run?.paused(clock.now().toUtc())),
    );
    on<PomodoroEventResumeRequested>(
      (event, emit) =>
          _emit(emit, run: state.run?.started(clock.now().toUtc())),
    );
    on<PomodoroEventSkipRequested>(
      (event, emit) => _emit(emit, run: state.run?.next(clock.now().toUtc())),
    );
    on<PomodoroEventStopRequested>((event, emit) => _emit(emit, run: null));
    on<PomodoroEventCaughtUp>((event, emit) => _catchUp(emit));
    on<PomodoroEventProfileChosen>(
      (event, emit) => _settings.update(
        (settings) =>
            settings.withPomodoro(settings.pomodoro.withSelected(event.id)),
      ),
    );
    on<PomodoroEventProfileSaved>(
      (event, emit) => _settings.update(
        (settings) =>
            settings.withPomodoro(settings.pomodoro.withProfile(event.profile)),
      ),
    );
    on<PomodoroEventProfileDeleted>(
      (event, emit) => _settings.update(
        (settings) =>
            settings.withPomodoro(settings.pomodoro.withoutProfile(event.id)),
      ),
    );
  }

  final Future<bool> Function()? _stoppedOutside = stoppedOutside;
  StreamSubscription<void>? _settingsChanges;
  Timer? _phaseEnd;
  Timer? _looks;

  Future<void> _onStarted(
    PomodoroEventStarted event,
    Emitter<PomodoroState> emit,
  ) async {
    final settings = await _settings.read();
    var kept = await _runs.read();
    if (kept != null && (await _stoppedOutside?.call() ?? false)) {
      kept = null;
      await _runs.write(null);
    }
    // Caught up before it shows: a phase that ended while the app was
    // closed was alerted already.
    await _emit(
      emit,
      settings: settings.pomodoro,
      run: kept?.caughtUpTo(clock.now().toUtc()).$1,
    );
    _settingsChanges = _settings.watch().listen(
      (settings) => add(PomodoroEventSettingsChanged(settings.pomodoro)),
      // A read that failed leaves the profiles as they were.
      onError: (Object _) {},
    );
  }

  /// Ends the phases that ran out by now.
  Future<void> _catchUp(Emitter<PomodoroState> emit) async {
    if (state.run case final run?) {
      final (caughtUp, ended) = run.caughtUpTo(clock.now().toUtc());
      if (ended != null) {
        await _emit(emit, run: caughtUp);
      }
    }
  }

  /// Emits the state with what changed, keeps the timer on the device and
  /// waits for the end of its phase.
  Future<void> _emit(
    Emitter<PomodoroState> emit, {
    PomodoroSettings? settings,
    Object? run = _unchanged,
  }) async {
    final next = PomodoroState(
      settings: settings ?? state.settings,
      run: identical(run, _unchanged) ? state.run : run as PomodoroRun?,
      loaded: true,
    );
    final runChanged = next.run != state.run;
    emit(next);
    if (runChanged) {
      await _runs.write(next.run);
    }
    _phaseEnd?.cancel();
    _looks?.cancel();
    if (isClosed) {
      return;
    }
    if (next.run?.endsAt case final endsAt?) {
      _phaseEnd = Timer(
        endsAt.difference(clock.now().toUtc()) +
            const Duration(milliseconds: 1),
        () => add(const PomodoroEventCaughtUp()),
      );
      // Timers sleep with the device: a phase that ended meanwhile is seen
      // to soon after it wakes.
      _looks = Timer.periodic(
        const Duration(seconds: 15),
        (_) => add(const PomodoroEventCaughtUp()),
      );
    }
  }

  @override
  Future<void> close() async {
    _phaseEnd?.cancel();
    _looks?.cancel();
    await _settingsChanges?.cancel();
    await super.close();
  }
}

const _unchanged = Object();

/// The person's profiles and this device's timer.
final class const PomodoroState({
  /// The profiles, and the one chosen.
  final PomodoroSettings settings = const PomodoroSettings(),

  /// The timer; null when none is set.
  final PomodoroRun? run,

  /// Whether the profiles and the timer were read.
  final bool loaded = false,
}) with Equatable {
  @override
  List<Object?> get props => [settings, run, loaded];
}

/// What happens to the timer and the profiles.
sealed class const PomodoroEvent() with Equatable {
  @override
  List<Object?> get props => [];
}

/// The app opened: read the profiles and the timer kept.
final class const PomodoroEventStarted() extends PomodoroEvent;

/// Start the timer: the one paused, or a new one on the chosen profile.
final class const PomodoroEventStartRequested() extends PomodoroEvent;

/// Pause the timer.
final class const PomodoroEventPauseRequested() extends PomodoroEvent;

/// Go on with the paused timer.
final class const PomodoroEventResumeRequested() extends PomodoroEvent;

/// End the phase now, for the next.
final class const PomodoroEventSkipRequested() extends PomodoroEvent;

/// Take the timer away.
final class const PomodoroEventStopRequested() extends PomodoroEvent;

/// A phase may have run out (its end came, or the app came back): end it.
final class const PomodoroEventCaughtUp() extends PomodoroEvent;

/// Choose the profile [id] for the next timer.
final class const PomodoroEventProfileChosen(final String id)
    extends PomodoroEvent {
  @override
  List<Object?> get props => [id];
}

/// Keep [profile], in place of the one with its id or as a new one.
final class const PomodoroEventProfileSaved(final PomodoroProfile profile)
    extends PomodoroEvent {
  @override
  List<Object?> get props => [profile];
}

/// Delete the profile [id].
final class const PomodoroEventProfileDeleted(final String id)
    extends PomodoroEvent {
  @override
  List<Object?> get props => [id];
}

/// The person's profiles changed, here or on another device.
final class const PomodoroEventSettingsChanged(final PomodoroSettings settings)
    extends PomodoroEvent {
  @override
  List<Object?> get props => [settings];
}
