import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// When [editedAt] was, from [now], as people say it: "just now", "5 minutes
/// ago" and "3 hours ago" within a day; "yesterday" and "4 days ago" by the
/// local calendar after that; the date from a week on.
String editedAgo(
  AppLocalizations l10n,
  DateTime editedAt, {
  required DateTime now,
}) {
  final ago = now.difference(editedAt);
  if (ago.inMinutes < 1) {
    return l10n.timeJustNow;
  }
  if (ago.inHours < 1) {
    return l10n.timeMinutesAgo(ago.inMinutes);
  }
  if (ago.inHours < 24) {
    return l10n.timeHoursAgo(ago.inHours);
  }
  final days = _day(now).difference(_day(editedAt)).inDays;
  if (days < 7) {
    return l10n.timeDaysAgo(days);
  }
  return DateFormat.yMMMd(l10n.localeName).format(editedAt.toLocal());
}

/// The local calendar day of [time], as a UTC midnight, so days count whole
/// across a change of daylight saving time.
DateTime _day(DateTime time) {
  final local = time.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}
