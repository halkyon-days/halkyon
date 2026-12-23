import 'package:equatable/equatable.dart';

/// Sex as Polar's formulas take it (ADR 0030, D33): its guidance asks for
/// the biological one, for the most accurate figures.
enum Sex() {
  female,
  male,
}

/// How much the person trains, in Polar's six levels.
enum TrainingBackground() {
  occasional,
  regular,
  frequent,
  heavy,
  semiPro,
  pro,
}

/// What the person's day mostly is, in Polar's three.
enum TypicalDay() {
  mostlySitting,
  mostlyStanding,
  mostlyMoving,
}

/// What a weight is shown and typed in (decided 4 Nov 2026); kept in
/// kilograms whatever it is.
enum WeightUnit() {
  kilograms,
  pounds;

  /// A pound in kilograms, as defined.
  static const poundInKilograms = 0.45359237;

  /// Where the person chose none: pounds where the app's region weighs in
  /// them (the United States, Liberia, Myanmar), kilograms elsewhere.
  static WeightUnit ofRegion(String? countryCode) =>
      const {'US', 'LR', 'MM'}.contains(countryCode) ? pounds : kilograms;

  /// [kilograms] in this unit.
  double fromKilograms(double kilograms) =>
      this == pounds ? kilograms / poundInKilograms : kilograms;

  /// [value], in this unit, in kilograms.
  double toKilograms(double value) =>
      this == pounds ? value * poundInKilograms : value;
}

/// The figures of the person's body (D33), each null where they gave none.
final class const ProfileContent({
  final Sex? sex,

  /// Their birth date, its day alone (UTC midnight).
  final DateTime? birthDate,
  final int? heightCm,
  final double? weightKg,
  final int? restingHeartRate,
  final int? maxHeartRate,
  final int? vo2Max,
  final TrainingBackground? trainingBackground,
  final TypicalDay? typicalDay,

  /// How long they mean to sleep a night, 5 to 11 hours.
  final Duration? sleepGoal,

  /// What their weight is shown in; their region's ([WeightUnit.ofRegion])
  /// where they chose none.
  final WeightUnit? weightUnit,
}) with Equatable {
  /// What their weight is shown in, in the region [countryCode] where they
  /// chose none.
  WeightUnit weightUnitIn(String? countryCode) =>
      weightUnit ?? WeightUnit.ofRegion(countryCode);

  /// The same figures with the weight [kilograms], as a weight measured
  /// last sets it (D64).
  ProfileContent withWeight(double kilograms) => ProfileContent(
    sex: sex,
    birthDate: birthDate,
    heightCm: heightCm,
    weightKg: kilograms,
    restingHeartRate: restingHeartRate,
    maxHeartRate: maxHeartRate,
    vo2Max: vo2Max,
    trainingBackground: trainingBackground,
    typicalDay: typicalDay,
    sleepGoal: sleepGoal,
    weightUnit: weightUnit,
  );

  /// Their age on [day], in whole years; null without a birth date.
  int? ageOn(DateTime day) {
    final born = birthDate;
    if (born == null) {
      return null;
    }
    final hadBirthday =
        day.month > born.month ||
        (day.month == born.month && day.day >= born.day);
    return day.year - born.year - (hadBirthday ? 0 : 1);
  }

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
    sleepGoal,
    weightUnit,
  ];
}

/// Each of the profile's fields, for a form that asks for some alone.
enum ProfileField() {
  sex,
  birthDate,
  height,
  weight,
  restingHeartRate,
  maxHeartRate,
  vo2Max,
  trainingBackground,
  typicalDay,
  sleepGoal,
}
