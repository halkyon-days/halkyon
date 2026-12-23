import 'package:clock/clock.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:intl/intl.dart';

/// [activity]'s name in the app's language.
String activityName(AppLocalizations l10n, Activity activity) =>
    switch (activity) {
      Activity.running => l10n.activityRunning,
      Activity.walking => l10n.activityWalking,
      Activity.hiking => l10n.activityHiking,
      Activity.cycling => l10n.activityCycling,
      Activity.indoorCycling => l10n.activityIndoorCycling,
      Activity.indoorRowing => l10n.activityIndoorRowing,
      Activity.strength => l10n.activityStrength,
      Activity.other => l10n.activityOther,
    };

/// [time] as a clock shows it: `32:14`, `1:02:03` from an hour on.
String clockTime(Duration time) {
  String two(int n) => n.toString().padLeft(2, '0');
  final (h, m, s) = (
    time.inHours,
    time.inMinutes.remainder(60),
    time.inSeconds.remainder(60),
  );
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

/// [metres] in kilometres, two decimals in the app's language: `5.12`.
String kilometres(String locale, int metres) =>
    NumberFormat('0.00', locale).format(metres / 1000);

/// [kmh] with one decimal in the app's language: `24.3`.
String speed(String locale, double kmh) =>
    NumberFormat('0.0', locale).format(kmh);

/// [rate] strokes a minute, a half shown where there is one: `24`, `25.5`.
String strokeRateText(String locale, double rate) =>
    NumberFormat('0.#', locale).format(rate);

/// Whether [activity] shows its pace (min/km) rather than its speed.
bool showsPace(Activity activity) => !activity.rides;

/// What the recording's notification shows of [live] (ADR 0030, D21): the
/// activity, paused or not, and the distance; the time counts on by itself.
RecorderNotice noticeOf(
  AppLocalizations l10n,
  String locale,
  LiveRecording live,
) {
  final name = activityName(l10n, live.activity);
  return RecorderNotice(
    title: live.paused ? l10n.recordingNotificationPaused(name) : name,
    text: switch (live.distanceMetres) {
      final metres? => l10n.recordingDistanceValue(kilometres(locale, metres)),
      null => '',
    },
    moving: live.paused ? null : live.movingTime,
    shownAt: clock.now(),
    pause: l10n.recordingPause,
    resume: l10n.recordingResume,
    channelName: l10n.recordingNotificationChannel,
  );
}
