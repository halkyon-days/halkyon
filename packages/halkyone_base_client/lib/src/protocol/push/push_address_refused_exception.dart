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

import '../push/push_address_refusal.dart' as _ibpzdmpi;

/// A push address was refused; nothing changed.
abstract class PushAddressRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  PushAddressRefusedException._({required this.reason});

  factory PushAddressRefusedException({
    required _ibpzdmpi.PushAddressRefusal reason,
  }) = _PushAddressRefusedExceptionImpl;

  factory PushAddressRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return PushAddressRefusedException(
      reason: _ibpzdmpi.PushAddressRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  _ibpzdmpi.PushAddressRefusal reason;

  /// Returns a shallow copy of this [PushAddressRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PushAddressRefusedException copyWith({_ibpzdmpi.PushAddressRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PushAddressRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PushAddressRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'PushAddressRefusedException(reason: $reason)';
  }
}

class _PushAddressRefusedExceptionImpl extends PushAddressRefusedException {
  _PushAddressRefusedExceptionImpl({
    required _ibpzdmpi.PushAddressRefusal reason,
  }) : super._(reason: reason);

  /// Returns a shallow copy of this [PushAddressRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PushAddressRefusedException copyWith({_ibpzdmpi.PushAddressRefusal? reason}) {
    return PushAddressRefusedException(reason: reason ?? this.reason);
  }
}
