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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../grammar/grammar_match.dart' as _idb2htis;

/// What LanguageTool found in a text (ADR 0024). Neither the text nor this is
/// kept.
abstract class GrammarCheck
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GrammarCheck._({
    required this.matches,
    required this.language,
    required this.truncated,
  });

  factory GrammarCheck({
    required List<_idb2htis.GrammarMatch> matches,
    required String language,
    required bool truncated,
  }) = _GrammarCheckImpl;

  factory GrammarCheck.fromJson(Map<String, dynamic> jsonSerialization) {
    return GrammarCheck(
      matches: _it1aqsy8.Protocol().deserialize<List<_idb2htis.GrammarMatch>>(
        jsonSerialization['matches'],
      ),
      language: jsonSerialization['language'] as String,
      truncated: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['truncated'],
      ),
    );
  }

  /// What it found, in the text's order; at most 200.
  List<_idb2htis.GrammarMatch> matches;

  /// The language it checked in (`de-DE`): the one asked for, or the one it
  /// recognised where none was.
  String language;

  /// Whether it found more than [matches] hold.
  bool truncated;

  /// Returns a shallow copy of this [GrammarCheck]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GrammarCheck copyWith({
    List<_idb2htis.GrammarMatch>? matches,
    String? language,
    bool? truncated,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GrammarCheck',
      'matches': matches.toJson(valueToJson: (v) => v.toJson()),
      'language': language,
      'truncated': truncated,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GrammarCheck',
      'matches': matches.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'language': language,
      'truncated': truncated,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _GrammarCheckImpl extends GrammarCheck {
  _GrammarCheckImpl({
    required List<_idb2htis.GrammarMatch> matches,
    required String language,
    required bool truncated,
  }) : super._(
         matches: matches,
         language: language,
         truncated: truncated,
       );

  /// Returns a shallow copy of this [GrammarCheck]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GrammarCheck copyWith({
    List<_idb2htis.GrammarMatch>? matches,
    String? language,
    bool? truncated,
  }) {
    return GrammarCheck(
      matches: matches ?? this.matches.map((e0) => e0.copyWith()).toList(),
      language: language ?? this.language,
      truncated: truncated ?? this.truncated,
    );
  }
}
