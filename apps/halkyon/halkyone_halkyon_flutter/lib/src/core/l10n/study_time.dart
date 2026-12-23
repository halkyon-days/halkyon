import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';

/// [time] as the app says how long someone studied: minutes, rounded, and
/// from an hour on hours and minutes ("45 min", "2 h 5 min").
String studyTimeText(AppLocalizations l10n, Duration time) {
  final minutes = (time.inSeconds / 60).round();
  return minutes < 60
      ? l10n.progressMinutes(minutes)
      : l10n.progressHoursMinutes(minutes ~/ 60, minutes % 60);
}
