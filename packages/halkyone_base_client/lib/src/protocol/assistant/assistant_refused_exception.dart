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

import '../assistant/assistant_refusal.dart' as _ilkzkcy6;

/// An assistant refused a question, or failed on it.
abstract class AssistantRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  AssistantRefusedException._({
    required this.refusal,
    this.resetsAt,
    this.retryAfterSeconds,
  });

  factory AssistantRefusedException({
    required _ilkzkcy6.AssistantRefusal refusal,
    DateTime? resetsAt,
    int? retryAfterSeconds,
  }) = _AssistantRefusedExceptionImpl;

  factory AssistantRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AssistantRefusedException(
      refusal: _ilkzkcy6.AssistantRefusal.fromJson(
        (jsonSerialization['refusal'] as String),
      ),
      resetsAt: jsonSerialization['resetsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['resetsAt']),
      retryAfterSeconds: jsonSerialization['retryAfterSeconds'] as int?,
    );
  }

  /// Why.
  _ilkzkcy6.AssistantRefusal refusal;

  /// When the limit reached resets (UTC midnight, or the first of next
  /// month); only for [AssistantRefusal.limitReached].
  DateTime? resetsAt;

  /// How long the provider asks to wait, in seconds, where it says.
  int? retryAfterSeconds;

  /// Returns a shallow copy of this [AssistantRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantRefusedException copyWith({
    _ilkzkcy6.AssistantRefusal? refusal,
    DateTime? resetsAt = const _isc.$UndefinedDateTime(),
    int? retryAfterSeconds,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantRefusedException',
      'refusal': refusal.toJson(),
      if (resetsAt != null) 'resetsAt': resetsAt?.toJson(),
      if (retryAfterSeconds != null) 'retryAfterSeconds': retryAfterSeconds,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantRefusedException',
      'refusal': refusal.toJson(),
      if (resetsAt != null) 'resetsAt': resetsAt?.toJson(),
      if (retryAfterSeconds != null) 'retryAfterSeconds': retryAfterSeconds,
    };
  }

  @override
  String toString() {
    return 'AssistantRefusedException(refusal: $refusal, resetsAt: $resetsAt, retryAfterSeconds: $retryAfterSeconds)';
  }
}

class _Undefined {}

class _AssistantRefusedExceptionImpl extends AssistantRefusedException {
  _AssistantRefusedExceptionImpl({
    required _ilkzkcy6.AssistantRefusal refusal,
    DateTime? resetsAt,
    int? retryAfterSeconds,
  }) : super._(
         refusal: refusal,
         resetsAt: resetsAt,
         retryAfterSeconds: retryAfterSeconds,
       );

  /// Returns a shallow copy of this [AssistantRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantRefusedException copyWith({
    _ilkzkcy6.AssistantRefusal? refusal,
    DateTime? resetsAt = const _isc.$UndefinedDateTime(),
    Object? retryAfterSeconds = _Undefined,
  }) {
    return AssistantRefusedException(
      refusal: refusal ?? this.refusal,
      resetsAt: resetsAt is _isc.UndefinedSentinel ? this.resetsAt : resetsAt,
      retryAfterSeconds: retryAfterSeconds is int?
          ? retryAfterSeconds
          : this.retryAfterSeconds,
    );
  }
}
