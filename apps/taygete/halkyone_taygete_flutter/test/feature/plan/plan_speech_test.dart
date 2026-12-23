import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations_de.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// What the recorder is handed to run a plan (ADR 0030, D42): the run
/// spelled out, zones as heart rates, and what is said.
void main() {
  final en = AppLocalizationsEn();
  const plan = PlanContent(
    name: '4×4',
    blocks: [
      PlanBlock(
        steps: [
          PlanStep(
            kind: StepKind.warmUp,
            end: EndAfterTime(Duration(minutes: 10)),
          ),
        ],
      ),
      PlanBlock(
        repeat: 2,
        steps: [
          PlanStep(
            kind: StepKind.work,
            end: EndAfterTime(Duration(minutes: 4)),
            target: Target(TargetKind.heartZone, 4, 4),
          ),
          PlanStep(
            kind: StepKind.recovery,
            end: EndAfterDistance(400),
            target: Target(TargetKind.pace, 330, 360),
          ),
        ],
      ),
      PlanBlock(
        steps: [PlanStep(kind: StepKind.coolDown, end: EndWithLap())],
      ),
    ],
    offTargetCues: false,
  );

  test('every round of every step goes, with its end, its target and what '
      'is said; zones as the heart rates they span', () {
    final json = recorderPlanOf(en, 'en-GB', plan, maxHeartRate: 190);

    expect(json['offTargetCues'], isFalse);
    expect(json['locale'], 'en-GB');
    expect(json['steps'], [
      {'seconds': 600, 'say': 'Warm-up, 10 minutes'},
      {
        'seconds': 240,
        'target': {'kind': 'heartRate', 'low': 152, 'high': 171},
        'say': 'Work, 1 of 2, 4 minutes, zone 4',
      },
      {
        'metres': 400,
        'target': {'kind': 'pace', 'low': 330.0, 'high': 360.0},
        'say': 'Recovery, 1 of 2, 400 metres, 5:30 to 6:00 a kilometre',
      },
      {
        'seconds': 240,
        'target': {'kind': 'heartRate', 'low': 152, 'high': 171},
        'say': 'Work, 2 of 2, 4 minutes, zone 4',
      },
      {
        'metres': 400,
        'target': {'kind': 'pace', 'low': 330.0, 'high': 360.0},
        'say': 'Recovery, 2 of 2, 400 metres, 5:30 to 6:00 a kilometre',
      },
      {'say': 'Cool-down, until you tap Lap'},
    ]);
    expect(json['say'], {
      'harder': 'Push a little',
      'easier': 'Ease off a little',
      'done': 'Plan done',
    });
  });

  test("with the person's cadence model, a pace's step asks the music for "
      "its cadence; a zone's for none (D47)", () {
    final json = recorderPlanOf(
      en,
      'en-GB',
      plan,
      maxHeartRate: 190,
      cadence: const CadenceModel(intercept: 150, slope: 8, usual: 172),
    );
    final steps = (json['steps']! as List<Object?>)
        .cast<Map<String, Object?>>();

    // 5:45 a km is 2.90 m/s: 150 + 8 × 2.90.
    expect(steps[2]['cadence'], 173);
    expect(steps[1].containsKey('cadence'), isFalse);
    expect(steps[0].containsKey('cadence'), isFalse);
  });

  test('the plan itself goes too, as its payload, for the recording file', () {
    final json = recorderPlanOf(en, 'en-GB', plan, maxHeartRate: 190);

    expect(json['plan'], containsPair('name', '4×4'));
    expect(json['plan'], containsPair('schemaVersion', 1));
  });

  test("it is said in the app's language", () {
    const step = PlanStep(
      kind: StepKind.work,
      end: EndAfterTime(Duration(seconds: 90)),
      target: Target(TargetKind.strokeRate, 24, 26),
    );

    expect(
      spokenStep(AppLocalizationsDe(), 'de', (step: step, round: 3, rounds: 8)),
      'Belastung, 3 von 8, 1 Minute 30 Sekunden, '
      '24 bis 26 Ruderschläge pro Minute',
    );
    expect(
      spokenStep(en, 'en', (
        step: const PlanStep(
          kind: StepKind.work,
          end: EndAfterDistance(1500),
        ),
        round: 1,
        rounds: 1,
      )),
      'Work, 1.5 kilometres',
    );
  });

  test("zones are worked out from the profile's highest heart rate, else "
      'from the age, else from a guess', () {
    final today = DateTime.utc(2026, 10, 28);

    expect(
      planMaxHeartRate(const ProfileContent(maxHeartRate: 185), today),
      185,
    );
    expect(
      planMaxHeartRate(
        ProfileContent(birthDate: DateTime.utc(1996, 3, 2)),
        today,
      ),
      190,
    );
    expect(planMaxHeartRate(null, today), 180);
  });
}
