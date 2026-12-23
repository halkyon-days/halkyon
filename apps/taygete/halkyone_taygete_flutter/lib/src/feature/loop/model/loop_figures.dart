import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// What a Loop's first-time use sets on the band (ADR 0030, D34): every
/// figure Polar's SDK asks for, within the ranges it takes.
final class const LoopFigures({
  required final Sex sex,
  required final DateTime birthDate,
  required final int heightCm,
  required final double weightKg,
  required final int restingHeartRate,
  required final int maxHeartRate,
  required final int vo2Max,
  required final TrainingBackground trainingBackground,
  required final TypicalDay typicalDay,
  required final int sleepGoalMinutes,
}) with Equatable {
  /// The figures as the platform and `loop.json` take them; null where they
  /// don't read as such.
  static LoopFigures? fromMap(Map<String, Object?> map) => switch (map) {
    {
      'sex': final String sex,
      'birthDate': final String birthDate,
      'heightCm': final int heightCm,
      'weightKg': final num weightKg,
      'restingHeartRate': final int restingHeartRate,
      'maxHeartRate': final int maxHeartRate,
      'vo2Max': final int vo2Max,
      'trainingBackground': final String trainingBackground,
      'typicalDay': final String typicalDay,
      'sleepGoalMinutes': final int sleepGoalMinutes,
    }
        when Sex.values.asNameMap()[sex] != null &&
            TrainingBackground.values.asNameMap()[trainingBackground] != null &&
            TypicalDay.values.asNameMap()[typicalDay] != null =>
      LoopFigures(
        sex: Sex.values.byName(sex),
        birthDate: DateTime.parse('${birthDate}T00:00:00Z'),
        heightCm: heightCm,
        weightKg: weightKg.toDouble(),
        restingHeartRate: restingHeartRate,
        maxHeartRate: maxHeartRate,
        vo2Max: vo2Max,
        trainingBackground: TrainingBackground.values.byName(
          trainingBackground,
        ),
        typicalDay: TypicalDay.values.byName(typicalDay),
        sleepGoalMinutes: sleepGoalMinutes,
      ),
    _ => null,
  };

  Map<String, Object> toMap() => {
    'sex': sex.name,
    'birthDate': birthDate.toIso8601String().substring(0, 10),
    'heightCm': heightCm,
    'weightKg': weightKg,
    'restingHeartRate': restingHeartRate,
    'maxHeartRate': maxHeartRate,
    'vo2Max': vo2Max,
    'trainingBackground': trainingBackground.name,
    'typicalDay': typicalDay.name,
    'sleepGoalMinutes': sleepGoalMinutes,
  };

  @override
  List<Object?> get props => [
    sex,
    birthDate,
    heightCm,
    weightKg,
    restingHeartRate,
    maxHeartRate,
    vo2Max,
    trainingBackground,
    typicalDay,
    sleepGoalMinutes,
  ];
}

/// What the band needs that [profile] lacks and Polar has no default for,
/// which the setup asks for (D34).
Set<ProfileField> loopMissing(ProfileContent profile) => {
  if (profile.sex == null) ProfileField.sex,
  if (profile.birthDate == null) ProfileField.birthDate,
  if (profile.heightCm == null) ProfileField.height,
  if (profile.weightKg == null) ProfileField.weight,
  if (profile.trainingBackground == null) ProfileField.trainingBackground,
  if (profile.typicalDay == null) ProfileField.typicalDay,
  if (profile.sleepGoal == null) ProfileField.sleepGoal,
};

/// [profile] as the band takes it on [today], Polar's defaults filled in
/// where it has no resting or highest heart rate or VO2max (D33: for the
/// band alone, the profile keeping its blanks); null while [loopMissing]
/// names anything.
LoopFigures? loopFiguresOf(ProfileContent profile, DateTime today) {
  if (loopMissing(profile).isNotEmpty) {
    return null;
  }
  final sex = profile.sex!;
  final age = profile.ageOn(today)!;
  return LoopFigures(
    sex: sex,
    birthDate: profile.birthDate!,
    // Your body takes 100 to 250 cm; Polar 90 to 240.
    heightCm: profile.heightCm!.clamp(90, 240),
    weightKg: profile.weightKg!.clamp(15, 300).toDouble(),
    restingHeartRate: profile.restingHeartRate ?? 60,
    maxHeartRate: profile.maxHeartRate ?? defaultMaxHeartRate(age),
    vo2Max: profile.vo2Max ?? defaultVo2Max(sex, age),
    trainingBackground: profile.trainingBackground!,
    typicalDay: profile.typicalDay!,
    sleepGoalMinutes: profile.sleepGoal!.inMinutes.clamp(300, 660),
  );
}

/// Polar's default highest heart rate at [age]: 220 less it, within the
/// range the band takes.
int defaultMaxHeartRate(int age) => (220 - age).clamp(100, 240);

/// A VO2max for a person who doesn't know theirs: the middle of the
/// Moderate class of Polar's fitness levels (its manuals' tables, after
/// Shvartz and Reibold 1990), by sex and age in five-year rows from 20 to
/// 65; the first row below 20, the last above 65.
int defaultVo2Max(Sex sex, int age) {
  final row = ((age - 20) ~/ 5).clamp(0, 8);
  return switch (sex) {
    Sex.female => const [39, 38, 36, 34, 32, 30, 28, 26, 23],
    Sex.male => const [47, 46, 43, 41, 39, 37, 35, 33, 31],
  }[row];
}
