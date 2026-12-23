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

/// What one person used of one assistant in one UTC month (Halkyon
/// Halkyon's ADR 0021, D3 and point 8): the operator sees everyone's, a
/// person their own; never what was asked.
abstract class AssistantMonthFigures
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantMonthFigures._({
    required this.account,
    this.handle,
    required this.assistant,
    required this.month,
    required this.requests,
    required this.inputTokens,
    required this.outputTokens,
    required this.costMicros,
  });

  factory AssistantMonthFigures({
    required _isc.UuidValue account,
    String? handle,
    required String assistant,
    required DateTime month,
    required int requests,
    required int inputTokens,
    required int outputTokens,
    required int costMicros,
  }) = _AssistantMonthFiguresImpl;

  factory AssistantMonthFigures.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AssistantMonthFigures(
      account: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['account'],
      ),
      handle: jsonSerialization['handle'] as String?,
      assistant: jsonSerialization['assistant'] as String,
      month: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['month']),
      requests: jsonSerialization['requests'] as int,
      inputTokens: jsonSerialization['inputTokens'] as int,
      outputTokens: jsonSerialization['outputTokens'] as int,
      costMicros: jsonSerialization['costMicros'] as int,
    );
  }

  /// The person's account.
  _isc.UuidValue account;

  /// Their handle; null for an account without one, or in a person's own.
  String? handle;

  /// The assistant's ID.
  String assistant;

  /// The month, at midnight UTC of its first day.
  DateTime month;

  /// The requests forwarded.
  int requests;

  /// The input tokens counted.
  int inputTokens;

  /// The output tokens counted.
  int outputTokens;

  /// What they cost, in millionths of the currency; 0 for an assistant
  /// without prices.
  int costMicros;

  /// Returns a shallow copy of this [AssistantMonthFigures]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantMonthFigures copyWith({
    _isc.UuidValue? account,
    String? handle,
    String? assistant,
    DateTime? month,
    int? requests,
    int? inputTokens,
    int? outputTokens,
    int? costMicros,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantMonthFigures',
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'assistant': assistant,
      'month': month.toJson(),
      'requests': requests,
      'inputTokens': inputTokens,
      'outputTokens': outputTokens,
      'costMicros': costMicros,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantMonthFigures',
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'assistant': assistant,
      'month': month.toJson(),
      'requests': requests,
      'inputTokens': inputTokens,
      'outputTokens': outputTokens,
      'costMicros': costMicros,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantMonthFiguresImpl extends AssistantMonthFigures {
  _AssistantMonthFiguresImpl({
    required _isc.UuidValue account,
    String? handle,
    required String assistant,
    required DateTime month,
    required int requests,
    required int inputTokens,
    required int outputTokens,
    required int costMicros,
  }) : super._(
         account: account,
         handle: handle,
         assistant: assistant,
         month: month,
         requests: requests,
         inputTokens: inputTokens,
         outputTokens: outputTokens,
         costMicros: costMicros,
       );

  /// Returns a shallow copy of this [AssistantMonthFigures]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantMonthFigures copyWith({
    _isc.UuidValue? account,
    Object? handle = _Undefined,
    String? assistant,
    DateTime? month,
    int? requests,
    int? inputTokens,
    int? outputTokens,
    int? costMicros,
  }) {
    return AssistantMonthFigures(
      account: account ?? this.account,
      handle: handle is String? ? handle : this.handle,
      assistant: assistant ?? this.assistant,
      month: month ?? this.month,
      requests: requests ?? this.requests,
      inputTokens: inputTokens ?? this.inputTokens,
      outputTokens: outputTokens ?? this.outputTokens,
      costMicros: costMicros ?? this.costMicros,
    );
  }
}
