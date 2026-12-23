import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';

/// A phase of a Pomodoro timer.
enum PomodoroPhase() {
  /// Working, undisturbed.
  focus,

  /// A short rest.
  shortBreak,

  /// A longer rest after several focus phases.
  longBreak;

  /// Whether it is a rest.
  bool get isBreak => this != focus;
}

/// A Pomodoro timer on this device: its [profile], the [phase] it is in and
/// how many focus phases came since the last long break, and either when
/// the phase ends ([endsAt], while it runs) or how much of it is left
/// ([left], while paused).
///
/// A phase that ends leads to the next, which starts by itself where the
/// profile says so and otherwise waits, paused at its full length. All of it
/// is worked out from the time, so a timer kept while the app was closed
/// catches up when it opens again ([caughtUpTo]).
final class const PomodoroRun({
  /// How the timer runs.
  required final PomodoroProfile profile,

  /// The phase it is in.
  required final PomodoroPhase phase,

  /// How many focus phases ended since the last long break.
  final int focusDone = 0,

  /// When the phase ends; null while paused.
  final DateTime? endsAt,

  /// How much of the phase is left while paused.
  final Duration left = Duration.zero,
}) with Equatable {
  /// A timer on [profile] before its first focus phase, paused at its full
  /// length.
  factory ready(PomodoroProfile profile) => PomodoroRun(
    profile: profile,
    phase: PomodoroPhase.focus,
    left: _lengthOf(profile, PomodoroPhase.focus),
  );

  /// The timer that [json] keeps (see [toJson]); a [FormatException] for
  /// anything else.
  static PomodoroRun fromJson(Object? json) {
    if (json case {
      'profile': final Object profile,
      'phase': final String phase,
      'focusDone': final int focusDone,
      'leftMs': final int leftMs,
    }) {
      return PomodoroRun(
        profile: PomodoroProfile.fromJson(profile),
        phase:
            PomodoroPhase.values.asNameMap()[phase] ??
            (throw const FormatException('An unknown Pomodoro phase.')),
        focusDone: focusDone,
        endsAt: switch (json['endsAt']) {
          final String endsAt => DateTime.parse(endsAt).toUtc(),
          _ => null,
        },
        left: Duration(milliseconds: leftMs),
      );
    }
    throw const FormatException('Not a Pomodoro timer.');
  }

  /// This timer as JSON, to keep it while the app is closed.
  Map<String, Object?> toJson() => {
    'profile': profile.toJson(),
    'phase': phase.name,
    'focusDone': focusDone,
    'endsAt': ?endsAt?.toUtc().toIso8601String(),
    'leftMs': left.inMilliseconds,
  };

  /// Whether the phase is running.
  bool get isRunning => endsAt != null;

  /// How long [phase] lasts.
  Duration get length => _lengthOf(profile, phase);

  /// How much of the phase is left at [now].
  Duration leftAt(DateTime now) => switch (endsAt) {
    final endsAt? when endsAt.isAfter(now) => endsAt.difference(now),
    _? => Duration.zero,
    null => left,
  };

  /// This timer running from [now]; as it is if it runs already.
  PomodoroRun started(DateTime now) => isRunning
      ? this
      : PomodoroRun(
          profile: profile,
          phase: phase,
          focusDone: focusDone,
          endsAt: now.add(left),
        );

  /// This timer paused at [now], keeping what is left.
  PomodoroRun paused(DateTime now) => PomodoroRun(
    profile: profile,
    phase: phase,
    focusDone: focusDone,
    left: leftAt(now),
  );

  /// The phase after this one, from [now]: running if the profile starts it
  /// by itself, otherwise paused at its full length. Skipping a phase leads
  /// there too.
  PomodoroRun next(DateTime now) {
    final focusDone = phase == PomodoroPhase.focus
        ? this.focusDone + 1
        : phase == PomodoroPhase.longBreak
        ? 0
        : this.focusDone;
    final PomodoroPhase next;
    if (phase.isBreak) {
      next = PomodoroPhase.focus;
    } else if (profile.hasLongBreak && focusDone >= profile.longBreakAfter) {
      next = PomodoroPhase.longBreak;
    } else {
      next = PomodoroPhase.shortBreak;
    }
    final length = _lengthOf(profile, next);
    final startsByItself = next.isBreak
        ? profile.autoStartBreaks
        : profile.autoStartFocus;
    return PomodoroRun(
      profile: profile,
      phase: next,
      focusDone: focusDone,
      endsAt: startsByItself ? now.add(length) : null,
      left: startsByItself ? Duration.zero : length,
    );
  }

  /// This timer at [now], with every phase that ran out ended, each next one
  /// starting when the last ended; and the last phase that ended, or null
  /// when none did.
  (PomodoroRun, PomodoroPhase?) caughtUpTo(DateTime now) {
    var run = this;
    PomodoroPhase? ended;
    // A bound, should a profile ever make phases of no length.
    for (var i = 0; i < 10000; i++) {
      final endsAt = run.endsAt;
      if (endsAt == null || endsAt.isAfter(now)) {
        break;
      }
      ended = run.phase;
      run = run.next(endsAt);
    }
    return (run, ended);
  }

  /// This timer on [profile] from now on: the phase under way keeps its
  /// end (a phase waiting at its full length takes the new one), and where
  /// the timer is stays within the new profile's cycle.
  PomodoroRun withProfile(PomodoroProfile profile) {
    final after = profile.longBreakAfter;
    return PomodoroRun(
      profile: profile,
      phase: phase,
      focusDone: switch (phase) {
        _ when !profile.hasLongBreak => phase.isBreak ? 1 : 0,
        PomodoroPhase.focus => focusDone.clamp(0, after - 1),
        PomodoroPhase.shortBreak => focusDone.clamp(1, after - 1),
        PomodoroPhase.longBreak => after,
      },
      endsAt: endsAt,
      left: !isRunning && left == length ? _lengthOf(profile, phase) : left,
    );
  }

  /// The phases of a whole cycle of the profile: focus and short breaks up to
  /// the long break, or one focus and one break without long breaks.
  List<PomodoroPhase> get cycle => [
    if (profile.hasLongBreak) ...[
      for (var i = 1; i < profile.longBreakAfter; i++) ...[
        PomodoroPhase.focus,
        PomodoroPhase.shortBreak,
      ],
      PomodoroPhase.focus,
      PomodoroPhase.longBreak,
    ] else ...[
      PomodoroPhase.focus,
      PomodoroPhase.shortBreak,
    ],
  ];

  /// Where in [cycle] the timer is.
  int get indexInCycle =>
      (!profile.hasLongBreak
              ? (phase.isBreak ? 1 : 0)
              : switch (phase) {
                  PomodoroPhase.longBreak => cycle.length - 1,
                  PomodoroPhase.focus => focusDone * 2,
                  PomodoroPhase.shortBreak => focusDone * 2 - 1,
                })
          .clamp(0, cycle.length - 1);

  /// How long a phase of [cycle] lasts.
  Duration lengthIn(PomodoroPhase phase) => _lengthOf(profile, phase);

  /// How much of [cycle] has passed at [now].
  Duration elapsedInCycleAt(DateTime now) {
    final passed = length - leftAt(now);
    var elapsed = passed.isNegative ? Duration.zero : passed;
    for (final phase in cycle.take(indexInCycle)) {
      elapsed += _lengthOf(profile, phase);
    }
    return elapsed;
  }

  @override
  List<Object?> get props => [profile, phase, focusDone, endsAt, left];
}

Duration _lengthOf(PomodoroProfile profile, PomodoroPhase phase) => Duration(
  minutes: switch (phase) {
    PomodoroPhase.focus => profile.focusMinutes,
    PomodoroPhase.shortBreak => profile.shortBreakMinutes,
    PomodoroPhase.longBreak => profile.longBreakMinutes,
  },
);

/// [left] as a countdown: minutes and seconds, hours first from an hour on.
String formatPomodoroLeft(Duration left) {
  final seconds = math.max(0, (left.inMilliseconds / 1000).ceil());
  String two(int value) => value.toString().padLeft(2, '0');
  final hours = seconds ~/ 3600;
  final minutes = seconds % 3600 ~/ 60;
  return hours > 0
      ? '$hours:${two(minutes)}:${two(seconds % 60)}'
      : '${two(minutes)}:${two(seconds % 60)}';
}
