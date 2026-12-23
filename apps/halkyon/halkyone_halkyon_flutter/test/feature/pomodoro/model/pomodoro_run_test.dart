import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';

void main() {
  final now = DateTime.utc(2026, 10, 8, 9);
  const classic = PomodoroProfile.classic;

  group('the built-in profiles', () {
    test('Classic: 25 minutes of focus, 5 of break, 15 after four', () {
      expect(classic.focusMinutes, 25);
      expect(classic.shortBreakMinutes, 5);
      expect(classic.longBreakMinutes, 15);
      expect(classic.longBreakAfter, 4);
      expect(classic.autoStartFocus, isFalse);
      expect(classic.autoStartBreaks, isFalse);
      expect(classic.doNotDisturb, isFalse);
    });

    test('52/17 has no long break', () {
      expect(PomodoroProfile.fiftyTwoSeventeen.focusMinutes, 52);
      expect(PomodoroProfile.fiftyTwoSeventeen.shortBreakMinutes, 17);
      expect(PomodoroProfile.fiftyTwoSeventeen.hasLongBreak, isFalse);
    });

    test('are what a person starts with, Classic chosen', () {
      const settings = PomodoroSettings();

      expect(settings.profiles, [
        PomodoroProfile.classic,
        PomodoroProfile.fiftyTwoSeventeen,
      ]);
      expect(settings.selected, PomodoroProfile.classic);
    });

    test('deleting the chosen profile chooses the first one left', () {
      const mine = PomodoroProfile(id: 'mine');
      const settings = PomodoroSettings(
        profiles: [PomodoroProfile.classic, mine],
        selectedId: 'mine',
      );

      expect(settings.withoutProfile('mine').selectedId, 'classic');
      expect(
        settings.withSelected('classic').withoutProfile('mine').selectedId,
        'classic',
      );
    });

    test('a chosen profile that is gone falls back to the first', () {
      const settings = PomodoroSettings(selectedId: 'gone');

      expect(settings.selected, PomodoroProfile.classic);
    });
  });

  group('a run', () {
    test('starts ready, paused at the full focus', () {
      final run = PomodoroRun.ready(classic);

      expect(run.phase, PomodoroPhase.focus);
      expect(run.isRunning, isFalse);
      expect(run.leftAt(now), const Duration(minutes: 25));
    });

    test('counts down while running, and keeps what is left while paused', () {
      final running = PomodoroRun.ready(classic).started(now);
      final later = now.add(const Duration(minutes: 10));

      expect(running.isRunning, isTrue);
      expect(running.endsAt, now.add(const Duration(minutes: 25)));
      expect(running.leftAt(later), const Duration(minutes: 15));

      final paused = running.paused(later);
      expect(paused.isRunning, isFalse);
      expect(
        paused.leftAt(later.add(const Duration(hours: 1))),
        const Duration(minutes: 15),
      );
      expect(
        paused.started(later).endsAt,
        later.add(const Duration(minutes: 15)),
      );
    });

    test('after a focus comes a short break, and after four a long one', () {
      var run = PomodoroRun.ready(classic);
      final phases = <PomodoroPhase>[];
      for (var i = 0; i < 9; i++) {
        run = run.next(now);
        phases.add(run.phase);
      }

      expect(phases, [
        PomodoroPhase.shortBreak,
        PomodoroPhase.focus,
        PomodoroPhase.shortBreak,
        PomodoroPhase.focus,
        PomodoroPhase.shortBreak,
        PomodoroPhase.focus,
        PomodoroPhase.longBreak,
        PomodoroPhase.focus,
        PomodoroPhase.shortBreak,
      ]);
    });

    test('a profile without a long break only ever takes short ones', () {
      var run = PomodoroRun.ready(PomodoroProfile.fiftyTwoSeventeen);
      for (var i = 0; i < 10; i++) {
        run = run.next(now);
        expect(run.phase, isNot(PomodoroPhase.longBreak));
      }
    });

    test('the next phase waits, paused at its full length, unless the '
        'profile starts it by itself', () {
      final waiting = PomodoroRun.ready(classic).started(now).next(now);
      expect(waiting.isRunning, isFalse);
      expect(waiting.leftAt(now), const Duration(minutes: 5));

      const breaksGoOn = PomodoroProfile(
        id: 'auto',
        autoStartBreaks: true,
      );
      final going = PomodoroRun.ready(breaksGoOn).started(now).next(now);
      expect(going.isRunning, isTrue);
      expect(going.endsAt, now.add(const Duration(minutes: 5)));
      expect(going.next(now).isRunning, isFalse, reason: 'focus waits');
    });

    test('catching up ends the phases that ran out meanwhile, each from '
        'when the last one ended', () {
      const allGoOn = PomodoroProfile(
        id: 'auto',
        autoStartFocus: true,
        autoStartBreaks: true,
      );
      final run = PomodoroRun.ready(allGoOn).started(now);

      // 25 + 5 + 25 minutes later, and 2 more into the second break.
      final (caughtUp, ended) = run.caughtUpTo(
        now.add(const Duration(minutes: 57)),
      );

      expect(ended, PomodoroPhase.focus);
      expect(caughtUp.phase, PomodoroPhase.shortBreak);
      expect(
        caughtUp.leftAt(now.add(const Duration(minutes: 57))),
        const Duration(minutes: 3),
      );
    });

    test('catching up stops at a phase that waits', () {
      final run = PomodoroRun.ready(classic).started(now);

      final (caughtUp, ended) = run.caughtUpTo(
        now.add(const Duration(hours: 3)),
      );

      expect(ended, PomodoroPhase.focus);
      expect(caughtUp.phase, PomodoroPhase.shortBreak);
      expect(caughtUp.isRunning, isFalse);
    });

    test('catching up before the end changes nothing', () {
      final run = PomodoroRun.ready(classic).started(now);

      expect(run.caughtUpTo(now.add(const Duration(minutes: 3))), (
        run,
        null,
      ));
    });

    test("shows where it is in the profile's cycle", () {
      final run = PomodoroRun.ready(classic).next(now).next(now);

      expect(run.cycle, [
        PomodoroPhase.focus,
        PomodoroPhase.shortBreak,
        PomodoroPhase.focus,
        PomodoroPhase.shortBreak,
        PomodoroPhase.focus,
        PomodoroPhase.shortBreak,
        PomodoroPhase.focus,
        PomodoroPhase.longBreak,
      ]);
      expect(run.indexInCycle, 2);
      expect(
        run.elapsedInCycleAt(now),
        const Duration(minutes: 30),
        reason: 'a focus and a break done',
      );
    });

    test('a profile changed under way keeps where the timer is within its '
        'cycle', () {
      var run = PomodoroRun.ready(PomodoroProfile.fiftyTwoSeventeen);
      for (var i = 0; i < 10; i++) {
        run = run.next(now);
      }
      final withLongBreaks = run.withProfile(
        PomodoroProfile.fiftyTwoSeventeen.copyWith(
          longBreakMinutes: 30,
          longBreakAfter: 4,
        ),
      );

      expect(withLongBreaks.phase, PomodoroPhase.focus);
      expect(
        withLongBreaks.indexInCycle,
        lessThan(withLongBreaks.cycle.length),
      );
      expect(withLongBreaks.focusDone, lessThan(4));
      final cycleLength = withLongBreaks.cycle.fold(
        Duration.zero,
        (sum, phase) => sum + withLongBreaks.lengthIn(phase),
      );
      expect(
        withLongBreaks.elapsedInCycleAt(now),
        lessThanOrEqualTo(cycleLength),
      );
    });

    test('a phase waiting at its full length takes the length of the changed '
        'profile; one under way keeps its end', () {
      final waiting = PomodoroRun.ready(classic);
      expect(
        waiting.withProfile(classic.copyWith(focusMinutes: 40)).leftAt(now),
        const Duration(minutes: 40),
      );

      final running = waiting.started(now);
      expect(
        running.withProfile(classic.copyWith(focusMinutes: 40)).endsAt,
        running.endsAt,
      );
    });

    test('a countdown past its end shows no time left', () {
      expect(formatPomodoroLeft(const Duration(seconds: -13)), '00:00');
      expect(formatPomodoroLeft(const Duration(minutes: 61)), '1:01:00');
    });

    test('survives being kept and read back', () {
      final run = PomodoroRun.ready(classic).next(now).started(now);

      expect(PomodoroRun.fromJson(run.toJson()), run);
    });
  });
}
