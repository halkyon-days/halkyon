import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// What a Loop is set up with (ADR 0030, D33, D34): the profile's figures,
/// those Polar can do without filled with Polar's defaults for the band
/// alone, the others asked for.
void main() {
  final today = DateTime.utc(2026, 10, 28);
  final full = ProfileContent(
    sex: Sex.female,
    birthDate: DateTime.utc(1990, 11, 2),
    heightCm: 172,
    weightKg: 64.5,
    restingHeartRate: 52,
    maxHeartRate: 190,
    vo2Max: 48,
    trainingBackground: TrainingBackground.frequent,
    typicalDay: TypicalDay.mostlyMoving,
    sleepGoal: const Duration(hours: 8),
  );
  const blankFigures = ProfileContent(
    sex: Sex.male,
    heightCm: 180,
    weightKg: 80,
    trainingBackground: TrainingBackground.regular,
    typicalDay: TypicalDay.mostlySitting,
    sleepGoal: Duration(hours: 7, minutes: 30),
  );

  test('a full profile goes to the band as it is', () {
    final figures = loopFiguresOf(full, today)!;

    expect(figures.toMap(), {
      'sex': 'female',
      'birthDate': '1990-11-02',
      'heightCm': 172,
      'weightKg': 64.5,
      'restingHeartRate': 52,
      'maxHeartRate': 190,
      'vo2Max': 48,
      'trainingBackground': 'frequent',
      'typicalDay': 'mostlyMoving',
      'sleepGoalMinutes': 480,
    });
    expect(loopMissing(full), isEmpty);
  });

  test("resting and highest heart rate and VO2max blank take Polar's "
      'defaults', () {
    final figures = loopFiguresOf(
      ProfileContent(
        sex: blankFigures.sex,
        birthDate: DateTime.utc(1990, 11, 2),
        heightCm: blankFigures.heightCm,
        weightKg: blankFigures.weightKg,
        trainingBackground: blankFigures.trainingBackground,
        typicalDay: blankFigures.typicalDay,
        sleepGoal: blankFigures.sleepGoal,
      ),
      today,
    )!;

    // 35 on the day: 60 at rest, 220 less the age, the middle of Polar's
    // Moderate class for men of 35 to 39 (39–43).
    expect(figures.restingHeartRate, 60);
    expect(figures.maxHeartRate, 185);
    expect(figures.vo2Max, 41);
  });

  test("VO2max's default follows age and sex, the youngest and oldest rows "
      'for ages outside the table', () {
    expect(defaultVo2Max(Sex.female, 22), 39);
    expect(defaultVo2Max(Sex.male, 22), 47);
    expect(defaultVo2Max(Sex.female, 16), 39);
    expect(defaultVo2Max(Sex.female, 50), 28);
    expect(defaultVo2Max(Sex.male, 80), 31);
    expect(defaultVo2Max(Sex.female, 80), 23);
  });

  test("the highest heart rate's default stays within Polar's range", () {
    expect(defaultMaxHeartRate(10), 210);
    expect(defaultMaxHeartRate(130), 100);
  });

  test('what Polar needs and has no default for is asked; nothing else', () {
    expect(loopMissing(const ProfileContent()), {
      ProfileField.sex,
      ProfileField.birthDate,
      ProfileField.height,
      ProfileField.weight,
      ProfileField.trainingBackground,
      ProfileField.typicalDay,
      ProfileField.sleepGoal,
    });
    expect(loopMissing(blankFigures), {ProfileField.birthDate});
    expect(loopFiguresOf(blankFigures, today), isNull);
  });

  test("a height beyond Polar's range goes to the band at its edge", () {
    final figures = loopFiguresOf(
      ProfileContent(
        sex: full.sex,
        birthDate: full.birthDate,
        heightCm: 248,
        weightKg: full.weightKg,
        trainingBackground: full.trainingBackground,
        typicalDay: full.typicalDay,
        sleepGoal: full.sleepGoal,
      ),
      today,
    )!;

    expect(figures.heightCm, 240);
  });

  test('figures kept and read back are the same, and tell a change', () {
    final figures = loopFiguresOf(full, today)!;

    expect(LoopFigures.fromMap(figures.toMap()), figures);
    expect(
      loopFiguresOf(
        ProfileContent(
          sex: full.sex,
          birthDate: full.birthDate,
          heightCm: full.heightCm,
          weightKg: 63,
          restingHeartRate: full.restingHeartRate,
          maxHeartRate: full.maxHeartRate,
          vo2Max: full.vo2Max,
          trainingBackground: full.trainingBackground,
          typicalDay: full.typicalDay,
          sleepGoal: full.sleepGoal,
        ),
        today,
      ),
      isNot(figures),
    );
    expect(LoopFigures.fromMap(const {'sex': 'female'}), isNull);
  });
}
