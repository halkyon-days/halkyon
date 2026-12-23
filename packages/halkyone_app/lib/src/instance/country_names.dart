import 'dart:convert';

import 'package:flutter/services.dart';

/// Countries' names by their code (ISO 3166-1 alpha-2), in a language.
/// [AssetCountryNames] reads Unicode CLDR's, which come with the package;
/// tests give them with [MemoryCountryNames].
abstract interface class CountryNames() {
  /// [code]'s name in [language], else in English; null for a code without
  /// one.
  Future<String?> nameOf(String code, String language);
}

/// Unicode CLDR's names of countries in English and German, from the
/// package's own asset ([countryNamesAsset], written by its
/// `tool/country_names.py`), read when first asked for and kept.
class const AssetCountryNames() implements CountryNames {
  /// The names read, by language and then code; kept as values, never as a
  /// future (a widget test's fake clock never completes one made in its
  /// real zone).
  static Map<String, Map<String, String>>? _names;

  @override
  Future<String?> nameOf(String code, String language) async {
    final names = _names ??= _read(
      await rootBundle.loadString(countryNamesAsset),
    );
    final key = code.toUpperCase();
    return names[language]?[key] ?? names['en']?[key];
  }

  static Map<String, Map<String, String>> _read(String json) => {
    for (final MapEntry(:key, :value)
        in (jsonDecode(json) as Map<String, Object?>).entries)
      if (value is Map<String, Object?>) key: value.cast<String, String>(),
  };
}

/// Where the names are, among this package's assets: an object of
/// languages, each of codes and names; German holds only the names that
/// differ from English.
const countryNamesAsset =
    'packages/halkyone_app/assets/countries/countries.json';

/// The names given, by code and then language, as a test gives them.
class MemoryCountryNames(final Map<String, Map<String, String>> _names)
    implements CountryNames {
  @override
  Future<String?> nameOf(String code, String language) async =>
      countryNameIn(_names, code, language);
}

/// [code]'s name in [language] among [names] (by code, then language), else
/// in English; null for a code without one. Codes are matched whatever
/// their case.
String? countryNameIn(
  Map<String, Map<String, String>> names,
  String code,
  String language,
) {
  final of = names[code.toUpperCase()];
  return of?[language] ?? of?['en'];
}
