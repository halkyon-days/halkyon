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

/// A person's budget for all their assistants together (Halkyon's ADR
/// 0021, D58 and D59): a limit per UTC day and per UTC month, in money and
/// in tokens, each null for none. Whichever runs out first stops them: the
/// money the assistants with prices, the tokens every assistant.
abstract class AssistantLimits
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantLimits._({
    this.dailyCostMicros,
    this.monthlyCostMicros,
    this.dailyTokens,
    this.monthlyTokens,
  });

  factory AssistantLimits({
    int? dailyCostMicros,
    int? monthlyCostMicros,
    int? dailyTokens,
    int? monthlyTokens,
  }) = _AssistantLimitsImpl;

  factory AssistantLimits.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantLimits(
      dailyCostMicros: jsonSerialization['dailyCostMicros'] as int?,
      monthlyCostMicros: jsonSerialization['monthlyCostMicros'] as int?,
      dailyTokens: jsonSerialization['dailyTokens'] as int?,
      monthlyTokens: jsonSerialization['monthlyTokens'] as int?,
    );
  }

  /// The most a UTC day may cost, in millionths of the instance's currency.
  int? dailyCostMicros;

  /// The most a UTC month may cost, in millionths of the currency.
  int? monthlyCostMicros;

  /// The most tokens a UTC day may use, input and output together.
  int? dailyTokens;

  /// The most tokens a UTC month may use.
  int? monthlyTokens;

  /// Returns a shallow copy of this [AssistantLimits]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantLimits copyWith({
    int? dailyCostMicros,
    int? monthlyCostMicros,
    int? dailyTokens,
    int? monthlyTokens,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantLimits',
      if (dailyCostMicros != null) 'dailyCostMicros': dailyCostMicros,
      if (monthlyCostMicros != null) 'monthlyCostMicros': monthlyCostMicros,
      if (dailyTokens != null) 'dailyTokens': dailyTokens,
      if (monthlyTokens != null) 'monthlyTokens': monthlyTokens,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantLimits',
      if (dailyCostMicros != null) 'dailyCostMicros': dailyCostMicros,
      if (monthlyCostMicros != null) 'monthlyCostMicros': monthlyCostMicros,
      if (dailyTokens != null) 'dailyTokens': dailyTokens,
      if (monthlyTokens != null) 'monthlyTokens': monthlyTokens,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantLimitsImpl extends AssistantLimits {
  _AssistantLimitsImpl({
    int? dailyCostMicros,
    int? monthlyCostMicros,
    int? dailyTokens,
    int? monthlyTokens,
  }) : super._(
         dailyCostMicros: dailyCostMicros,
         monthlyCostMicros: monthlyCostMicros,
         dailyTokens: dailyTokens,
         monthlyTokens: monthlyTokens,
       );

  /// Returns a shallow copy of this [AssistantLimits]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantLimits copyWith({
    Object? dailyCostMicros = _Undefined,
    Object? monthlyCostMicros = _Undefined,
    Object? dailyTokens = _Undefined,
    Object? monthlyTokens = _Undefined,
  }) {
    return AssistantLimits(
      dailyCostMicros: dailyCostMicros is int?
          ? dailyCostMicros
          : this.dailyCostMicros,
      monthlyCostMicros: monthlyCostMicros is int?
          ? monthlyCostMicros
          : this.monthlyCostMicros,
      dailyTokens: dailyTokens is int? ? dailyTokens : this.dailyTokens,
      monthlyTokens: monthlyTokens is int? ? monthlyTokens : this.monthlyTokens,
    );
  }
}
