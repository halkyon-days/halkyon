import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The cadence a person runs at a pace, learnt from their runs (ADR 0030,
/// D47, D48).
void main() {
  /// A run of [minutes] at [speed] m/s with a cadence of 150 + 8 × speed,
  /// saved as Taygete saves it.
  (WorkoutContent, List<SeriesChunk>) run(
    double speed, {
    int minutes = 5,
    bool steps = true,
  }) {
    final start = DateTime.utc(2026, 10, 1, 7);
    final spm = 150 + 8 * speed;
    final seconds = minutes * 60;
    return recordedWorkout(
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [
          for (var s = 0; s <= seconds; s++)
            Fix(
              time: start.add(Duration(seconds: s)),
              // 1e-7 degrees of latitude are 1.112 cm at the equator.
              latE7: (s * speed * 89.932).round(),
              lonE7: 0,
              accuracyCm: 500,
            ),
        ],
        steps: steps
            ? [
                for (var ms = 0.0; ms < seconds * 1000; ms += 60000 / spm)
                  start.add(Duration(milliseconds: ms.round())),
              ]
            : const [],
        endedAt: start.add(Duration(seconds: seconds)),
      ),
    );
  }

  test('three runs at different speeds give the line they ran', () {
    final model = cadenceModelOf([run(2.5), run(3.2), run(4)])!;
    expect(model.slope, closeTo(8, 1));
    expect(model.at(3), closeTo(174, 2));
    expect(model.usual, closeTo(175, 2));
  });

  test("a pace's or a speed's step asks for the cadence at its middle; any "
      'other target for none', () {
    const model = CadenceModel(intercept: 150, slope: 8, usual: 176);
    // 5:00 a km is 3.33 m/s.
    expect(model.forTarget(const Target(TargetKind.pace, 290, 310)), 177);
    expect(model.forTarget(const Target(TargetKind.speed, 12, 12)), 177);
    expect(model.forTarget(Target.zone(2)), isNull);
  });

  test('fewer than three runs with steps, or runs too short, give none', () {
    expect(cadenceModelOf([run(3), run(3.5)]), isNull);
    expect(cadenceModelOf([run(3), run(3.5), run(4, steps: false)]), isNull);
    expect(cadenceModelOf([run(3), run(3.5), run(4, minutes: 1)]), isNull);
  });

  test('runs at one speed give their usual cadence at any speed', () {
    final model = cadenceModelOf([run(3), run(3), run(3)])!;
    expect(model.slope, 0);
    expect(model.at(5), closeTo(174, 2));
  });
}
