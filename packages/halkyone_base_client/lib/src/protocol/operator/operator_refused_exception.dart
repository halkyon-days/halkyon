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

import '../operator/operator_refusal.dart' as _i39615vp;

/// An operator's call was refused; nothing changed.
abstract class OperatorRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  OperatorRefusedException._({required this.reason});

  factory OperatorRefusedException({
    required _i39615vp.OperatorRefusal reason,
  }) = _OperatorRefusedExceptionImpl;

  factory OperatorRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return OperatorRefusedException(
      reason: _i39615vp.OperatorRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why it was refused.
  _i39615vp.OperatorRefusal reason;

  /// Returns a shallow copy of this [OperatorRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  OperatorRefusedException copyWith({_i39615vp.OperatorRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.OperatorRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.OperatorRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'OperatorRefusedException(reason: $reason)';
  }
}

class _OperatorRefusedExceptionImpl extends OperatorRefusedException {
  _OperatorRefusedExceptionImpl({required _i39615vp.OperatorRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [OperatorRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  OperatorRefusedException copyWith({_i39615vp.OperatorRefusal? reason}) {
    return OperatorRefusedException(reason: reason ?? this.reason);
  }
}
