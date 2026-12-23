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

/// Something LanguageTool found in a text it checked (ADR 0024): where, what
/// is wrong, and what could stand there instead.
abstract class GrammarMatch
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GrammarMatch._({
    required this.offset,
    required this.length,
    required this.message,
    required this.shortMessage,
    required this.replacements,
    required this.rule,
    required this.category,
  });

  factory GrammarMatch({
    required int offset,
    required int length,
    required String message,
    required String shortMessage,
    required List<String> replacements,
    required String rule,
    required String category,
  }) = _GrammarMatchImpl;

  factory GrammarMatch.fromJson(Map<String, dynamic> jsonSerialization) {
    return GrammarMatch(
      offset: jsonSerialization['offset'] as int,
      length: jsonSerialization['length'] as int,
      message: jsonSerialization['message'] as String,
      shortMessage: jsonSerialization['shortMessage'] as String,
      replacements: _it1aqsy8.Protocol().deserialize<List<String>>(
        jsonSerialization['replacements'],
      ),
      rule: jsonSerialization['rule'] as String,
      category: jsonSerialization['category'] as String,
    );
  }

  /// Where it starts in the text checked, in UTF-16 code units, as Dart's
  /// strings and LanguageTool's (Java's) count them.
  int offset;

  /// How long it is, counted so.
  int length;

  /// What is wrong, in a sentence, as the rule of the language checked says
  /// it.
  String message;

  /// The same in a few words; may be empty.
  String shortMessage;

  /// What could stand there instead, the likeliest first; at most 8, none
  /// where the rule only points something out.
  List<String> replacements;

  /// LanguageTool's rule (`MORFOLOGIK_RULE_EN_US`).
  String rule;

  /// Its category (`TYPOS`, `GRAMMAR`, `STYLE`).
  String category;

  /// Returns a shallow copy of this [GrammarMatch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GrammarMatch copyWith({
    int? offset,
    int? length,
    String? message,
    String? shortMessage,
    List<String>? replacements,
    String? rule,
    String? category,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GrammarMatch',
      'offset': offset,
      'length': length,
      'message': message,
      'shortMessage': shortMessage,
      'replacements': replacements.toJson(),
      'rule': rule,
      'category': category,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GrammarMatch',
      'offset': offset,
      'length': length,
      'message': message,
      'shortMessage': shortMessage,
      'replacements': replacements.toJson(),
      'rule': rule,
      'category': category,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _GrammarMatchImpl extends GrammarMatch {
  _GrammarMatchImpl({
    required int offset,
    required int length,
    required String message,
    required String shortMessage,
    required List<String> replacements,
    required String rule,
    required String category,
  }) : super._(
         offset: offset,
         length: length,
         message: message,
         shortMessage: shortMessage,
         replacements: replacements,
         rule: rule,
         category: category,
       );

  /// Returns a shallow copy of this [GrammarMatch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GrammarMatch copyWith({
    int? offset,
    int? length,
    String? message,
    String? shortMessage,
    List<String>? replacements,
    String? rule,
    String? category,
  }) {
    return GrammarMatch(
      offset: offset ?? this.offset,
      length: length ?? this.length,
      message: message ?? this.message,
      shortMessage: shortMessage ?? this.shortMessage,
      replacements: replacements ?? this.replacements.map((e0) => e0).toList(),
      rule: rule ?? this.rule,
      category: category ?? this.category,
    );
  }
}
