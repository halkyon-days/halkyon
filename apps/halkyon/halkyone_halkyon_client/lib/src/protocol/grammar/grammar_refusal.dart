/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// Why a text wasn't checked (ADR 0024).
enum GrammarRefusal implements _isc.SerializableModel {
  /// This instance checks nothing (no `LANGUAGETOOL_URL`), or its
  /// LanguageTool didn't answer.
  unavailable,

  /// Its LanguageTool doesn't check the language asked for.
  unknownLanguage,

  /// Longer than one check takes (`GrammarEndpoint.maxText`).
  tooLong,

  /// More checks in the last minute than a person may ask for.
  tooOften;

  static GrammarRefusal fromJson(String name) {
    switch (name) {
      case 'unavailable':
        return GrammarRefusal.unavailable;
      case 'unknownLanguage':
        return GrammarRefusal.unknownLanguage;
      case 'tooLong':
        return GrammarRefusal.tooLong;
      case 'tooOften':
        return GrammarRefusal.tooOften;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "GrammarRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
