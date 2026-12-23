import 'package:flutter/widgets.dart';

/// The English a Halkyon app speaks wherever it can't speak the language
/// asked for: British English, which its template ARB file holds.
const _fallback = Locale('en', 'GB');

/// Which of the [supported] locales the app speaks, for a device that prefers
/// the [preferred] ones in this order (or a person who chose one): an app's
/// `localeListResolutionCallback`, as `AppFrame.localeListResolutionCallback`
/// too.
///
/// The first preferred language the app speaks wins: in its country's
/// variant where there is one, otherwise as the language alone, and English
/// of any other country as British English. Unlike Flutter's own resolution,
/// a country alone never picks a language (Spanish in the United States
/// isn't American English), and where none matches, the app speaks British
/// English rather than the first supported locale.
Locale resolveAppLocale(List<Locale>? preferred, Iterable<Locale> supported) {
  for (final locale in preferred ?? const <Locale>[]) {
    final sameLanguage = supported.where(
      (candidate) => candidate.languageCode == locale.languageCode,
    );
    if (sameLanguage.isEmpty) {
      continue;
    }
    for (final candidate in sameLanguage) {
      if (candidate.countryCode != null &&
          candidate.countryCode == locale.countryCode) {
        return candidate;
      }
    }
    if (locale.languageCode == _fallback.languageCode) {
      return _fallback;
    }
    return sameLanguage.firstWhere(
      (candidate) => candidate.countryCode == null,
      orElse: () => sameLanguage.first,
    );
  }
  return _fallback;
}
