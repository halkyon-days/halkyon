import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // How the language is resolved is halkyone_app's (`resolveAppLocale`),
  // tested there; Learn's own languages are tested here.
  test('every language offered is one the app speaks', () {
    for (final language in appLanguages) {
      final locale = localeOfTag(language.tag);
      expect(
        resolveAppLocale([locale], AppLocalizations.supportedLocales),
        isIn(AppLocalizations.supportedLocales),
        reason: language.tag,
      );
    }
  });

  test('British and American English differ in spelling', () {
    expect(
      lookupAppLocalizations(const Locale('en', 'GB')).studysetSheetColor,
      'Colour',
    );
    expect(
      lookupAppLocalizations(const Locale('en', 'US')).studysetSheetColor,
      'Color',
    );
  });
}
