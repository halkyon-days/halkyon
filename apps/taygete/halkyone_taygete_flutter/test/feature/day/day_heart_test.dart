import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// A day's 24/7 heart rate as its chart draws it (ADR 0030, D37, D65): the
/// samples a point a minute, what the band couldn't read left out.
void main() {
  test("a run's mean leaves out what the band couldn't read", () {
    const run = HeartRun(
      at: Duration.zero,
      trigger: HeartTrigger.timed,
      bpm: [70, 0, 72, 0],
    );
    const none = HeartRun(
      at: Duration.zero,
      trigger: HeartTrigger.timed,
      bpm: [0, 0],
    );

    expect(run.mean, 71);
    expect(none.mean, isNull);
  });

  test('the samples come a point a minute, averaged across runs, in time '
      'order, half a run lost contact or not', () {
    const at = Duration(hours: 7, minutes: 30);
    final points = heartByMinute([
      // Later, a run of its own.
      HeartRun(
        at: at + const Duration(minutes: 10),
        trigger: HeartTrigger.highActivity,
        bpm: const [140, 142],
      ),
      // Two minutes a sample a second, every other one not read.
      HeartRun(
        at: at,
        trigger: HeartTrigger.timed,
        bpm: [
          for (var i = 0; i < 120; i++)
            if (i.isOdd) 0 else if (i < 60) 60 else 64,
        ],
      ),
      // Within the first minute too.
      HeartRun(
        at: at + const Duration(seconds: 50),
        trigger: HeartTrigger.manual,
        bpm: const [90],
      ),
      // Nothing read at all.
      HeartRun(
        at: at + const Duration(minutes: 20),
        trigger: HeartTrigger.timed,
        bpm: const [0, 0, 0],
      ),
    ]);

    expect(points, [
      // 30 samples of 60 and one of 90.
      (at, 61),
      (at + const Duration(minutes: 1), 64),
      (at + const Duration(minutes: 10), 141),
    ]);
  });
}
