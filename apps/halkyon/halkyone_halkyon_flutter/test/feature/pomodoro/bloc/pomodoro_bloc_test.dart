import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/bloc/pomodoro_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

import '../../../support/fake_settings_gateway.dart';
import '../../../support/memory_pomodoro_run_store.dart';

void main() {
  final start = DateTime.utc(2026, 10, 8, 9);

  /// Runs [body] with a bloc over fresh settings and [kept] as the timer the
  /// device kept, in fake time from [start].
  void withBloc(
    void Function(
      FakeAsync async,
      PomodoroBloc bloc,
      SettingsRepository settings,
      MemoryPomodoroRunStore store,
    )
    body, {
    PomodoroRun? kept,
  }) => fakeAsync((async) {
    withClock(async.getClock(start), () {
      final settings = SettingsRepository(FakeSettingsGateway());
      final store = MemoryPomodoroRunStore(kept);
      final bloc = PomodoroBloc(settings, store)
        ..add(const PomodoroEventStarted());
      async.flushMicrotasks();
      body(async, bloc, settings, store);
      bloc.close();
      settings.dispose();
      async.flushMicrotasks();
    });
  });

  test("starts with the person's chosen profile and no timer", () {
    withBloc((async, bloc, settings, store) {
      expect(bloc.state.loaded, isTrue);
      expect(bloc.state.settings.selected, PomodoroProfile.classic);
      expect(bloc.state.run, isNull);
    });
  });

  test('start runs the focus; pause keeps what is left; resume goes on', () {
    withBloc((async, bloc, settings, store) {
      bloc.add(const PomodoroEventStartRequested());
      async.flushMicrotasks();
      expect(bloc.state.run!.isRunning, isTrue);
      expect(bloc.state.run!.phase, PomodoroPhase.focus);
      expect(store.kept, bloc.state.run, reason: 'kept on the device');

      async.elapse(const Duration(minutes: 10));
      bloc.add(const PomodoroEventPauseRequested());
      async.flushMicrotasks();
      expect(bloc.state.run!.isRunning, isFalse);
      expect(
        bloc.state.run!.leftAt(clock.now()),
        const Duration(minutes: 15),
      );

      async.elapse(const Duration(hours: 1));
      bloc.add(const PomodoroEventResumeRequested());
      async.flushMicrotasks();
      expect(
        bloc.state.run!.endsAt,
        clock.now().add(const Duration(minutes: 15)),
      );
    });
  });

  test('when the focus ends, the break waits to be started', () {
    withBloc((async, bloc, settings, store) {
      bloc.add(const PomodoroEventStartRequested());
      async
        ..flushMicrotasks()
        ..elapse(const Duration(minutes: 25, seconds: 1));

      expect(bloc.state.run!.phase, PomodoroPhase.shortBreak);
      expect(bloc.state.run!.isRunning, isFalse);
    });
  });

  test('skip goes to the next phase, and stop forgets the timer', () {
    withBloc((async, bloc, settings, store) {
      bloc.add(const PomodoroEventStartRequested());
      async.flushMicrotasks();
      bloc.add(const PomodoroEventSkipRequested());
      async.flushMicrotasks();
      expect(bloc.state.run!.phase, PomodoroPhase.shortBreak);

      bloc.add(const PomodoroEventStopRequested());
      async.flushMicrotasks();
      expect(bloc.state.run, isNull);
      expect(store.kept, isNull);
    });
  });

  test('a timer the device kept catches up when the app opens', () {
    withBloc(
      (async, bloc, settings, store) {
        expect(bloc.state.run!.phase, PomodoroPhase.shortBreak);
        expect(bloc.state.run!.isRunning, isFalse);
      },
      kept: PomodoroRun.ready(
        PomodoroProfile.classic,
      ).started(start.subtract(const Duration(hours: 1))),
    );
  });

  test('a change to the profile running applies from now on', () {
    withBloc((async, bloc, settings, store) {
      bloc.add(const PomodoroEventStartRequested());
      async.flushMicrotasks();

      bloc.add(
        PomodoroEventProfileSaved(
          PomodoroProfile.classic.copyWith(shortBreakMinutes: 10),
        ),
      );
      async.flushMicrotasks();
      bloc.add(const PomodoroEventSkipRequested());
      async.flushMicrotasks();

      expect(bloc.state.run!.length, const Duration(minutes: 10));
    });
  });

  test('a timer on a profile deleted goes on with the one chosen then', () {
    withBloc((async, bloc, settings, store) {
      const mine = PomodoroProfile(
        id: 'mine',
        name: 'Mine',
        shortBreakMinutes: 9,
      );
      bloc
        ..add(const PomodoroEventProfileSaved(mine))
        ..add(const PomodoroEventProfileChosen('mine'));
      async.flushMicrotasks();
      bloc.add(const PomodoroEventStartRequested());
      async.flushMicrotasks();
      expect(bloc.state.run!.profile, mine);

      bloc.add(const PomodoroEventProfileDeleted('mine'));
      async.flushMicrotasks();

      expect(bloc.state.settings.selected, PomodoroProfile.classic);
      expect(bloc.state.run!.profile, PomodoroProfile.classic);
      expect(bloc.state.run!.isRunning, isTrue, reason: 'it goes on');
    });
  });

  test("adds, chooses and deletes profiles in the person's settings", () {
    withBloc((async, bloc, settings, store) {
      const mine = PomodoroProfile(id: 'mine', name: 'Mine');
      bloc
        ..add(const PomodoroEventProfileSaved(mine))
        ..add(const PomodoroEventProfileChosen('mine'));
      async.flushMicrotasks();
      expect(bloc.state.settings.selected, mine);

      bloc.add(const PomodoroEventProfileDeleted('mine'));
      async.flushMicrotasks();
      expect(bloc.state.settings.selected, PomodoroProfile.classic);
      expect(bloc.state.settings.profiles, hasLength(2));
    });
  });

  test('a timer kept while the app was closed shows caught up, never as it '
      'was', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final settings = SettingsRepository(FakeSettingsGateway());
        final store = MemoryPomodoroRunStore(
          PomodoroRun.ready(
            PomodoroProfile.classic,
          ).started(start.subtract(const Duration(hours: 1))),
        );
        final bloc = PomodoroBloc(settings, store);
        final states = <PomodoroState>[];
        bloc.stream.listen(states.add);
        bloc.add(const PomodoroEventStarted());
        async.flushMicrotasks();

        expect(
          states.where((state) => state.run?.isRunning ?? false),
          isEmpty,
        );
        expect(states.last.run?.phase, PomodoroPhase.shortBreak);
        bloc.close();
        settings.dispose();
        async.flushMicrotasks();
      });
    });
  });

  test('a timer stopped outside the app while it was gone is no more', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final settings = SettingsRepository(FakeSettingsGateway());
        final store = MemoryPomodoroRunStore(
          PomodoroRun.ready(PomodoroProfile.classic).started(start),
        );
        final bloc = PomodoroBloc(
          settings,
          store,
          stoppedOutside: () async => true,
        )..add(const PomodoroEventStarted());
        async.flushMicrotasks();

        expect(bloc.state.loaded, isTrue);
        expect(bloc.state.run, isNull);
        expect(store.kept, isNull);
        bloc.close();
        settings.dispose();
        async.flushMicrotasks();
      });
    });
  });
}
