import 'dart:convert';

import 'package:flutter/services.dart';

/// Subdivisions' names (states, regions, provinces) by their code (ISO
/// 3166-2, `US-CA`), in a language. [AssetSubdivisionNames] reads Unicode
/// CLDR's, which come with the package; tests give them with
/// [MemorySubdivisionNames].
abstract interface class SubdivisionNames() {
  /// [code]'s name in [language], else in English; null for a code without
  /// one.
  Future<String?> nameOf(String code, String language);
}

/// Unicode CLDR's names of subdivisions in English and German, from the
/// package's own asset ([subdivisionNamesAsset], written by the workspace's
/// `tool/subdivision_names.py`), read when first asked for and kept.
class const AssetSubdivisionNames() implements SubdivisionNames {
  /// The names read, by language and then code; kept as values, never as a
  /// future (a widget test's fake clock never completes one made in its
  /// real zone).
  static Map<String, Map<String, String>>? _names;

  @override
  Future<String?> nameOf(String code, String language) async {
    final names = _names ??= _read(
      await rootBundle.loadString(subdivisionNamesAsset),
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
const subdivisionNamesAsset =
    'packages/halkyone_app/assets/subdivisions/subdivisions.json';

/// The names given, by code and then language, as a test gives them.
class const MemorySubdivisionNames(
  final Map<String, Map<String, String>> _names,
) implements SubdivisionNames {
  @override
  Future<String?> nameOf(String code, String language) async {
    final of = _names[code.toUpperCase()];
    return of?[language] ?? of?['en'];
  }
}
