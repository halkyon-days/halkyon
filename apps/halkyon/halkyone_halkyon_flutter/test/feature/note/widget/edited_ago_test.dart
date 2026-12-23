import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/widget/edited_ago.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final now = DateTime(2026, 10, 2, 15);

  String ago(DateTime editedAt) => editedAgo(l10n, editedAt, now: now);

  // The app's localizations do this as they load.
  setUpAll(() => initializeDateFormatting('en'));

  test('says how long ago, by the clock within a day', () {
    expect(ago(now.subtract(const Duration(seconds: 30))), 'just now');
    expect(ago(now.subtract(const Duration(minutes: 1))), '1 minute ago');
    expect(ago(now.subtract(const Duration(minutes: 59))), '59 minutes ago');
    expect(ago(now.subtract(const Duration(hours: 23))), '23 hours ago');
  });

  test('by the calendar after that, and the date from a week on', () {
    expect(ago(DateTime(2026, 10, 1, 9)), 'yesterday');
    expect(ago(DateTime(2026, 9, 28, 23)), '4 days ago');
    expect(ago(DateTime(2026, 9, 20, 12)), 'Sep 20, 2026');
  });
}
