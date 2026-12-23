import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:intl/intl.dart';

/// The age a highest heart rate is guessed for where the profile gives no
/// birth date: 180 bpm by Polar's formula.
const _guessedAge = 40;

/// The highest heart rate a plan's zones are worked out from (D42): the
/// profile's, or Polar's guess at the person's age on [today].
int planMaxHeartRate(ProfileContent? profile, DateTime today) =>
    profile?.maxHeartRate ??
    defaultMaxHeartRate(profile?.ageOn(today) ?? _guessedAge);

/// [plan] as the recorder runs it (ADR 0030, D42), in the app's language
/// [locale] (a BCP 47 tag): `plan`, its payload and [maxHeartRate], which
/// the recording file keeps; `steps`, the run spelled out, each with its end (`seconds` or
/// `metres`, neither for a lap tap), its target, zones as the heart rates
/// they span for [maxHeartRate], what is said as it starts and, where
/// [cadence] knows the person's runs, the cadence a pace's or a speed's
/// step asks of the music (D47); `say`, the words for off target and for
/// the end.
Map<String, Object?> recorderPlanOf(
  AppLocalizations l10n,
  String locale,
  PlanContent plan, {
  required int maxHeartRate,
  CadenceModel? cadence,
}) => {
  'plan': {
    ...jsonDecode(utf8.decode(Uint8List.sublistView(encodePlan(plan))))
        as Map<String, Object?>,
    // For the workout's laps, which say whether a zone was held (D43).
    'maxHeartRate': maxHeartRate,
  },
  'offTargetCues': plan.offTargetCues,
  'locale': locale,
  'steps': [
    for (final run in plan.run)
      {
        ...switch (run.step.end) {
          EndAfterTime(:final time) => {'seconds': time.inSeconds},
          EndAfterDistance(:final metres) => {'metres': metres},
          EndWithLap() => const <String, Object?>{},
        },
        if (run.step.target case final target?)
          'target': switch (target.kind) {
            TargetKind.heartZone => () {
              final zone = heartZone(target.low.round(), maxHeartRate);
              return {
                'kind': TargetKind.heartRate.name,
                'low': zone.low,
                'high': zone.high,
              };
            }(),
            _ => {
              'kind': target.kind.name,
              'low': target.low,
              'high': target.high,
            },
          },
        'say': spokenStep(l10n, locale, run),
        if ((cadence, run.step.target) case (final model?, final target?))
          'cadence': ?model.forTarget(target),
      },
  ],
  'say': {
    'harder': l10n.planSayHarder,
    'easier': l10n.planSayEasier,
    'done': l10n.planSayDone,
  },
};

/// What is said as [run] starts: `Work, 2 of 4, 4 minutes, zone 4`.
String spokenStep(AppLocalizations l10n, String locale, RunStep run) => [
  stepKindName(l10n, run.step.kind),
  if (run.rounds > 1) l10n.planSayRound(run.round, run.rounds),
  _spokenLength(l10n, locale, run.step.end),
  if (run.step.target case final target?) _spokenTarget(l10n, target),
].join(', ');

String _spokenLength(AppLocalizations l10n, String locale, StepEnd end) =>
    switch (end) {
      EndAfterTime(:final time) => switch ((
        time.inMinutes,
        time.inSeconds % 60,
      )) {
        (0, final seconds) => l10n.planSaySeconds(seconds),
        (final minutes, 0) => l10n.planSayMinutes(minutes),
        (final minutes, final seconds) =>
          '${l10n.planSayMinutes(minutes)} ${l10n.planSaySeconds(seconds)}',
      },
      EndAfterDistance(:final metres) =>
        metres < 1000
            ? l10n.planSayMetres(metres)
            : l10n.planSayKilometres(
                NumberFormat.decimalPatternDigits(
                  locale: locale,
                  decimalDigits: metres % 1000 == 0 ? 0 : 1,
                ).format(metres / 1000),
              ),
      EndWithLap() => l10n.planSayUntilLap,
    };

String _spokenTarget(AppLocalizations l10n, Target target) {
  String whole(double value) => value.round().toString();
  final (low, high) = (target.low, target.high);
  return switch (target.kind) {
    TargetKind.pace => l10n.planSayPace(
      minutesSeconds(low),
      minutesSeconds(high),
    ),
    TargetKind.speed => l10n.planSaySpeed(whole(low), whole(high)),
    TargetKind.heartRate => l10n.planSayHeartRate(whole(low), whole(high)),
    TargetKind.heartZone => l10n.planSayZone(low.round()),
    TargetKind.split => l10n.planSaySplit(
      minutesSeconds(low),
      minutesSeconds(high),
    ),
    TargetKind.watts => l10n.planSayWatts(whole(low), whole(high)),
    TargetKind.strokeRate => l10n.planSayStrokeRate(whole(low), whole(high)),
  };
}
