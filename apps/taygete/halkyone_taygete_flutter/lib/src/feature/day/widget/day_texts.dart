import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/stored_day.dart';
import 'package:intl/intl.dart';

/// [stored]'s figures as far as the band gave them, as Profile lists the
/// day and Home shows today (D60): its steps, active time, the night's
/// sleep and its Nightly Recharge.
List<String> dayFigures(AppLocalizations l10n, StoredDay stored) {
  final day = stored.day;
  final active = day?.activeTime;
  return [
    if (day?.steps case final steps?) l10n.daysSteps(steps),
    if (active != null && active > Duration.zero)
      l10n.daysActive(hoursMinutes(l10n, active)),
    if (stored.night?.asleep case final asleep?)
      l10n.daysAsleep(hoursMinutes(l10n, asleep)),
    if (day?.recharge?.known.recovery case final level?)
      l10n.daysRecharge(level),
  ];
}

/// [time] in hours and minutes, or minutes alone under an hour.
String hoursMinutes(AppLocalizations l10n, Duration time) {
  final minutes = time.inMinutes;
  return minutes < 60
      ? l10n.dayMinutes(minutes)
      : l10n.dayHoursMinutes(minutes ~/ 60, minutes % 60);
}

String sleepStateName(AppLocalizations l10n, SleepState state) =>
    switch (state) {
      SleepState.wake || SleepState.unknown => l10n.daySleepWake,
      SleepState.rem => l10n.daySleepRem,
      SleepState.light => l10n.daySleepLight,
      SleepState.deep => l10n.daySleepDeep,
    };

String ratingText(AppLocalizations l10n, SleepRating rating) =>
    switch (rating) {
      SleepRating.poorly => l10n.dayRatingPoorly,
      SleepRating.somewhatPoorly => l10n.dayRatingSomewhatPoorly,
      SleepRating.neither => l10n.dayRatingNeither,
      SleepRating.somewhatWell => l10n.dayRatingSomewhatWell,
      SleepRating.well => l10n.dayRatingWell,
    };

/// The band's date [date] (UTC midnight) as the person reads it: its
/// weekday, day and month.
String dayTitle(String locale, DateTime date) =>
    DateFormat.MMMMEEEEd(locale).format(date);

/// [value] with one decimal, a sign where [signed].
String decimal(String locale, double value, {bool signed = false}) {
  final text = NumberFormat('0.0', locale).format(value.abs());
  if (!signed || value == 0) {
    return value < 0 ? '−$text' : text;
  }
  return value < 0 ? '−$text' : '+$text';
}
