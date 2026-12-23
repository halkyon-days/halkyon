import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/sitting_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

import '../../support/recording_device.dart';

/// A sitting under way (ADR 0038, D6): its time from the clock, the bells
/// at its start, between and at its end, the screen kept on while it runs,
/// and what is kept of it.
void main() {
  late RecordingBells bells;
  late RecordingScreen screen;
  late List<Sitting> kept;
  final start = DateTime.utc(2026, 11, 3, 7);

  setUp(() {
    bells = RecordingBells();
    screen = RecordingScreen();
    kept = [];
  });

  SittingCubit sitting({
    int minutes = 10,
    String? practiceId,
    EnhydraSettings settings = const EnhydraSettings(),
  }) => SittingCubit(
    SittingPlan(practiceId: practiceId, minutes: minutes),
    settings: settings,
    bells: bells,
    screen: screen,
    keep: (sitting) async => kept.add(sitting),
  );

  test('runs out after its length: the starting bell, then the bell at the '
      'end, and the sitting kept whole', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final cubit = sitting(practiceId: 'body-scan')..start();
        async.flushMicrotasks();
        expect(bells.rung, [Bell.bowl]);
        expect(screen.on, isTrue);
        expect(cubit.state.phase, SittingPhase.sitting);

        async.elapse(const Duration(minutes: 5));
        expect(cubit.state.elapsed, const Duration(minutes: 5));
        expect(cubit.state.remaining, const Duration(minutes: 5));

        async.elapse(const Duration(minutes: 5, seconds: 1));
        expect(cubit.state.phase, SittingPhase.done);
        expect(bells.rung, [Bell.bowl, Bell.bowl]);
        expect(screen.on, isFalse);
        expect(kept.single.practiceId, 'body-scan');
        expect(kept.single.plannedSeconds, 600);
        expect(kept.single.satSeconds, 600);
        expect(kept.single.startedAt, start);
        unawaited(cubit.close());
      });
    });
  });

  test('no starting bell, no screen kept on, where the person turned them '
      'off', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final cubit = sitting(
          settings: const EnhydraSettings(
            startBell: false,
            keepScreenOn: false,
            bell: Bell.smallBell,
          ),
          minutes: 1,
        )..start();
        async.elapse(const Duration(minutes: 1, seconds: 1));
        expect(bells.rung, [Bell.smallBell]);
        expect(screen.calls, isEmpty);
        unawaited(cubit.close());
      });
    });
  });

  test('interval bells ring between, never with the bell at the end', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final cubit = sitting(
          settings: const EnhydraSettings(
            startBell: false,
            intervalMinutes: 5,
            bell: Bell.woodBlock,
          ),
          minutes: 15,
        )..start();
        async.elapse(const Duration(minutes: 11));
        expect(bells.rung, [Bell.woodBlock, Bell.woodBlock]);
        async.elapse(const Duration(minutes: 5));
        // At 15 the end's bell alone.
        expect(bells.rung, hasLength(3));
        unawaited(cubit.close());
      });
    });
  });

  test('paused, the time stands; resumed, it runs on from there', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final cubit = sitting()..start();
        async.elapse(const Duration(minutes: 2));
        cubit.pause();
        expect(cubit.state.phase, SittingPhase.paused);
        async.elapse(const Duration(minutes: 30));
        expect(cubit.state.elapsed, const Duration(minutes: 2));
        expect(kept, isEmpty);

        cubit.resume();
        async.elapse(const Duration(minutes: 3));
        expect(cubit.state.elapsed, const Duration(minutes: 5));
        unawaited(cubit.close());
      });
    });
  });

  test('ended early and kept: what was sat; ended under a minute: nothing, '
      'whatever was asked', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final early = sitting()..start();
        async.elapse(const Duration(minutes: 3, seconds: 20));
        unawaited(early.end(keep: true));
        async.flushMicrotasks();
        expect(kept.single.satSeconds, 200);
        expect(kept.single.plannedSeconds, 600);
        expect(screen.on, isFalse);

        final brief = sitting()..start();
        async.elapse(const Duration(seconds: 59));
        unawaited(brief.end(keep: true));
        async.flushMicrotasks();
        expect(kept, hasLength(1));
        unawaited(early.close());
        unawaited(brief.close());
      });
    });
  });

  test('ended early and not kept: nothing kept', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final cubit = sitting()..start();
        async.elapse(const Duration(minutes: 4));
        unawaited(cubit.end(keep: false));
        async.flushMicrotasks();
        expect(kept, isEmpty);
        unawaited(cubit.close());
      });
    });
  });

  test('closed while running, the screen is let go', () {
    fakeAsync((async) {
      withClock(async.getClock(start), () {
        final cubit = sitting()..start();
        async.elapse(const Duration(minutes: 1));
        unawaited(cubit.close());
        async.flushMicrotasks();
        expect(screen.on, isFalse);
      });
    });
  });
}
