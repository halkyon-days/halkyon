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

import '../shared_space/shared_space_refusal.dart' as _i7m30y33;

/// A call about a shared space was refused; nothing changed.
abstract class SharedSpaceRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  SharedSpaceRefusedException._({required this.reason});

  factory SharedSpaceRefusedException({
    required _i7m30y33.SharedSpaceRefusal reason,
  }) = _SharedSpaceRefusedExceptionImpl;

  factory SharedSpaceRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceRefusedException(
      reason: _i7m30y33.SharedSpaceRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  _i7m30y33.SharedSpaceRefusal reason;

  /// Returns a shallow copy of this [SharedSpaceRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceRefusedException copyWith({_i7m30y33.SharedSpaceRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'SharedSpaceRefusedException(reason: $reason)';
  }
}

class _SharedSpaceRefusedExceptionImpl extends SharedSpaceRefusedException {
  _SharedSpaceRefusedExceptionImpl({
    required _i7m30y33.SharedSpaceRefusal reason,
  }) : super._(reason: reason);

  /// Returns a shallow copy of this [SharedSpaceRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceRefusedException copyWith({_i7m30y33.SharedSpaceRefusal? reason}) {
    return SharedSpaceRefusedException(reason: reason ?? this.reason);
  }
}
