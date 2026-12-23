import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:intl/intl.dart';

/// A step's kind, as the app names it.
String stepKindName(AppLocalizations l10n, StepKind kind) => switch (kind) {
  StepKind.warmUp => l10n.stepWarmUp,
  StepKind.work => l10n.stepWork,
  StepKind.recovery => l10n.stepRecovery,
  StepKind.coolDown => l10n.stepCoolDown,
};

/// How long a step lasts: `4 min`, `1 min 30 s`, `20 s`, `400 m`, `1.2 km`,
/// or until a lap tap.
String stepLength(AppLocalizations l10n, String locale, StepEnd end) =>
    switch (end) {
      EndAfterTime(:final time) => clockLength(l10n, time),
      EndAfterDistance(:final metres) =>
        metres < 1000
            ? l10n.stepMetres(metres)
            : l10n.stepKilometres(
                NumberFormat.decimalPatternDigits(
                  locale: locale,
                  decimalDigits: 1,
                ).format(metres / 1000),
              ),
      EndWithLap() => l10n.stepUntilLap,
    };

/// [time] in minutes and seconds, the zeros left out.
String clockLength(AppLocalizations l10n, Duration time) {
  final minutes = time.inMinutes;
  final seconds = time.inSeconds % 60;
  return switch ((minutes, seconds)) {
    (0, _) => l10n.stepSeconds(seconds),
    (_, 0) => l10n.stepMinutes(minutes),
    _ => l10n.stepMinutesSeconds(minutes, seconds),
  };
}

/// Seconds as `m:ss`, as a pace or a split reads.
String minutesSeconds(double seconds) {
  final whole = seconds.round();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}

/// `m:ss` (or whole seconds) as seconds; null for anything else.
double? secondsOf(String text) {
  final parts = text.trim().split(':');
  final numbers = [for (final part in parts) int.tryParse(part)];
  return switch (numbers) {
    [final int seconds?] when seconds > 0 => seconds.toDouble(),
    [final int minutes?, final int seconds?]
        when seconds < 60 && minutes * 60 + seconds > 0 =>
      (minutes * 60 + seconds).toDouble(),
    _ => null,
  };
}

/// A target as the app shows it: `4:30–4:50 per km`, `Zone 4`, …
String targetText(AppLocalizations l10n, Target target) {
  String whole(double value) => value.round().toString();
  return switch (target.kind) {
    TargetKind.pace => l10n.targetPace(
      minutesSeconds(target.low),
      minutesSeconds(target.high),
    ),
    TargetKind.speed => l10n.targetSpeed(whole(target.low), whole(target.high)),
    TargetKind.heartRate => l10n.targetHeartRate(
      whole(target.low),
      whole(target.high),
    ),
    TargetKind.heartZone => l10n.targetZone(target.low.round()),
    TargetKind.split => l10n.targetSplit(
      minutesSeconds(target.low),
      minutesSeconds(target.high),
    ),
    TargetKind.watts => l10n.targetWatts(whole(target.low), whole(target.high)),
    TargetKind.strokeRate => l10n.targetStrokeRate(
      whole(target.low),
      whole(target.high),
    ),
  };
}

/// What a target measures, as the app names it.
String targetKindName(AppLocalizations l10n, TargetKind kind) => switch (kind) {
  TargetKind.pace => l10n.targetKindPace,
  TargetKind.speed => l10n.targetKindSpeed,
  TargetKind.heartRate => l10n.targetKindHeartRate,
  TargetKind.heartZone => l10n.targetKindHeartZone,
  TargetKind.split => l10n.targetKindSplit,
  TargetKind.watts => l10n.targetKindWatts,
  TargetKind.strokeRate => l10n.targetKindStrokeRate,
};

/// A plan's steps, time and distance in a line: `10 steps · 26 min · 1.6 km`.
String planSummary(AppLocalizations l10n, String locale, PlanContent plan) => [
  l10n.planSteps(plan.run.length),
  if (plan.timed > Duration.zero) clockLength(l10n, plan.timed),
  if (plan.metres > 0) stepLength(l10n, locale, EndAfterDistance(plan.metres)),
].join(' · ');
