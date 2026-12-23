import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:intl/intl.dart';

/// What the timer's texts say, in the app's language.
extension PomodoroTexts on AppLocalizations {
  /// The name of [profile]: the person's, or the app's for a built-in one.
  String pomodoroProfileName(PomodoroProfile profile) =>
      switch ((profile.name?.trim(), profile.id)) {
        (final String name, _) when name.isNotEmpty => name,
        (_, 'classic') => pomodoroClassic,
        (_, '52-17') => '52/17',
        _ => pomodoroUnnamed,
      };

  /// The name of [phase].
  String pomodoroPhaseName(PomodoroPhase phase) => switch (phase) {
    PomodoroPhase.focus => pomodoroFocus,
    PomodoroPhase.shortBreak => pomodoroShortBreak,
    PomodoroPhase.longBreak => pomodoroLongBreak,
  };

  /// What [run]'s phase is, with how far into its round of focus phases
  /// the timer is where long breaks come.
  String pomodoroPhaseTitle(PomodoroRun run) =>
      run.phase == PomodoroPhase.focus && run.profile.hasLongBreak
      ? pomodoroFocusOf(run.focusDone + 1, run.profile.longBreakAfter)
      : pomodoroPhaseName(run.phase);

  /// How [profile] runs, in a line.
  String pomodoroSummaryOf(PomodoroProfile profile) => profile.hasLongBreak
      ? pomodoroSummaryLong(
          profile.focusMinutes,
          profile.shortBreakMinutes,
          profile.longBreakMinutes,
          profile.longBreakAfter,
        )
      : pomodoroSummary(profile.focusMinutes, profile.shortBreakMinutes);

  /// What the system shows of [run] at [now].
  PomodoroNotice pomodoroNotice(PomodoroRun run, DateTime now) {
    final name = pomodoroProfileName(run.profile);
    final next = run.next(run.endsAt ?? now);
    final nextName = pomodoroPhaseName(next.phase);
    return PomodoroNotice(
      title: pomodoroPhaseTitle(run),
      text: run.isRunning ? name : pomodoroPausedProfile(name),
      status: switch (run.endsAt) {
        final endsAt? => pomodoroUntil(
          DateFormat.Hm(localeName).format(endsAt.toLocal()),
        ),
        null => pomodoroLeft(formatPomodoroLeft(run.leftAt(now))),
      },
      phase: run.phase,
      endsAt: run.endsAt,
      left: run.leftAt(now),
      cycle: [
        for (final phase in run.cycle)
          (phase: phase, length: run.lengthIn(phase)),
      ],
      indexInCycle: run.indexInCycle,
      elapsedInCycle: run.elapsedInCycleAt(now),
      alertTitle: run.phase.isBreak
          ? pomodoroAlertBreakDone
          : pomodoroAlertFocusDone,
      alertText: next.isRunning
          ? pomodoroAlertStarts(nextName)
          : pomodoroAlertWaits(nextName),
      actions: {
        PomodoroAction.pause: pomodoroPause,
        PomodoroAction.resume: pomodoroResume,
        PomodoroAction.skip: pomodoroSkip,
        PomodoroAction.stop: pomodoroStop,
      },
      quiet:
          run.isRunning &&
          run.phase == PomodoroPhase.focus &&
          run.profile.doNotDisturb,
      timerName: homeWidgetPomodoro,
      alertsName: pomodoroAlerts,
    );
  }
}
