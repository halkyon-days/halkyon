import 'package:flutter/widgets.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// [content]'s name: the person's, or the time of day it started and its
/// activity (ADR 0030, D24): morning from 5, afternoon from 12, evening from
/// 17, night from 22, on the device's clock.
String workoutTitle(AppLocalizations l10n, WorkoutContent content) {
  if (content.name case final name?) {
    return name;
  }
  final when = switch (content.startedAt.toLocal().hour) {
    >= 5 && < 12 => 'morning',
    >= 12 && < 17 => 'afternoon',
    >= 17 && < 22 => 'evening',
    _ => 'night',
  };
  return l10n.workoutName('${when}_${content.activity.name}');
}

/// [activity]'s icon.
IconData activityIcon(Activity activity) => switch (activity) {
  Activity.running => LucideIcons.activity,
  Activity.walking => LucideIcons.footprints,
  Activity.hiking => LucideIcons.mountain,
  Activity.cycling || Activity.indoorCycling => LucideIcons.bike,
  Activity.indoorRowing => LucideIcons.waves,
  Activity.strength => LucideIcons.dumbbell,
  Activity.other => LucideIcons.heartPulse,
};

/// [metres] with their unit: `5.12 km`.
String distanceText(AppLocalizations l10n, String locale, int metres) =>
    l10n.recordingDistanceValue(kilometres(locale, metres));

/// The pace (on foot), the speed (cycling) or the split per 500 m (on the
/// rower) over [metres] in [time], with its unit; null where it went nowhere
/// or took no time.
String? paceText(
  AppLocalizations l10n,
  String locale,
  Activity activity,
  int metres,
  Duration time,
) {
  if (metres <= 0 || time <= Duration.zero) {
    return null;
  }
  final seconds = time.inMilliseconds / 1000;
  if (activity == Activity.indoorRowing) {
    return l10n.workoutSplitValue(
      clockTime(Duration(seconds: (seconds * 500 / metres).round())),
    );
  }
  return showsPace(activity)
      ? l10n.recordingPaceValue(
          clockTime(Duration(seconds: (seconds * 1000 / metres).round())),
        )
      : l10n.recordingSpeedValue(speed(locale, metres / seconds * 3.6));
}
