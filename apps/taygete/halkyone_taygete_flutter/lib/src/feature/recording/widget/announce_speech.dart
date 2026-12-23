import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// How many distances are spelled out ahead: 100 km on foot, 500 km by
/// bike; further on, the recorder says the kilometres as digits.
const _distancesSpelled = 100;

/// Every how many metres a recording of [activity] is announced (ADR 0030,
/// D49): every kilometre on foot, every 5 km by bike, never indoors.
int? announceEvery(Activity activity) => switch (activity) {
  Activity.running || Activity.walking || Activity.hiking => 1000,
  Activity.cycling => 5000,
  Activity.indoorCycling ||
  Activity.indoorRowing ||
  Activity.other ||
  Activity.strength => null,
};

/// The announcements' words for [activity] as the recorder takes them, in
/// the app's language [locale] (a BCP 47 tag): `every`, the metres between
/// them; `distances`, what is said for the first, the second and on;
/// `hours`, `minutes` and `seconds`, what each count of them is said as,
/// which the recorder puts a time and a pace together from; `time`, `pace`
/// on foot or `speed` by bike (a number the recorder writes in [locale]),
/// and `heartRate`, each with its placeholder. Null where nothing is
/// announced.
Map<String, Object?>? recorderAnnouncementsOf(
  AppLocalizations l10n,
  String locale,
  Activity activity,
) {
  final every = announceEvery(activity);
  if (every == null) {
    return null;
  }
  return {
    'every': every,
    'locale': locale,
    'distances': [
      for (var n = 1; n <= _distancesSpelled; n++)
        l10n.announceKilometres(n * every ~/ 1000),
    ],
    'hours': [for (var n = 0; n < 24; n++) l10n.announceHours(n)],
    'minutes': [for (var n = 0; n < 60; n++) l10n.planSayMinutes(n)],
    'seconds': [for (var n = 0; n < 60; n++) l10n.planSaySeconds(n)],
    'time': l10n.announceTime('{time}'),
    if (activity == Activity.cycling)
      'speed': l10n.announceSpeed('{speed}')
    else
      'pace': l10n.announcePace('{pace}'),
    'heartRate': l10n.announceHeartRate('{bpm}'),
  };
}
