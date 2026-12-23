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

/// What a person used of all their assistants together in a UTC day or
/// month (Halkyon's ADR 0021, D58), as their budget counts it.
abstract class AssistantUse
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantUse._({
    required this.costMicros,
    required this.tokens,
  });

  factory AssistantUse({
    required int costMicros,
    required int tokens,
  }) = _AssistantUseImpl;

  factory AssistantUse.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantUse(
      costMicros: jsonSerialization['costMicros'] as int,
      tokens: jsonSerialization['tokens'] as int,
    );
  }

  /// What it cost, in millionths of the instance's currency; nothing for
  /// the assistants without prices.
  int costMicros;

  /// The tokens, input and output together, of every assistant.
  int tokens;

  /// Returns a shallow copy of this [AssistantUse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantUse copyWith({
    int? costMicros,
    int? tokens,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantUse',
      'costMicros': costMicros,
      'tokens': tokens,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantUse',
      'costMicros': costMicros,
      'tokens': tokens,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AssistantUseImpl extends AssistantUse {
  _AssistantUseImpl({
    required int costMicros,
    required int tokens,
  }) : super._(
         costMicros: costMicros,
         tokens: tokens,
       );

  /// Returns a shallow copy of this [AssistantUse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantUse copyWith({
    int? costMicros,
    int? tokens,
  }) {
    return AssistantUse(
      costMicros: costMicros ?? this.costMicros,
      tokens: tokens ?? this.tokens,
    );
  }
}
