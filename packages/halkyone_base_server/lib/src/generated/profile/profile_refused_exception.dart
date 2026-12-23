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
import 'package:serverpod/serverpod.dart' as _is;

import '../profile/profile_refusal.dart' as _i5pl5k19;

/// Saving or removing a public profile was refused; nothing changed.
abstract class ProfileRefusedException
    implements
        _is.SerializableException,
        _is.SerializableModel,
        _is.ProtocolSerialization {
  ProfileRefusedException._({required this.reason});

  factory ProfileRefusedException({required _i5pl5k19.ProfileRefusal reason}) =
      _ProfileRefusedExceptionImpl;

  factory ProfileRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ProfileRefusedException(
      reason: _i5pl5k19.ProfileRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why it was refused.
  _i5pl5k19.ProfileRefusal reason;

  /// Returns a shallow copy of this [ProfileRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ProfileRefusedException copyWith({_i5pl5k19.ProfileRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.ProfileRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.ProfileRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'ProfileRefusedException(reason: $reason)';
  }
}

class _ProfileRefusedExceptionImpl extends ProfileRefusedException {
  _ProfileRefusedExceptionImpl({required _i5pl5k19.ProfileRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [ProfileRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ProfileRefusedException copyWith({_i5pl5k19.ProfileRefusal? reason}) {
    return ProfileRefusedException(reason: reason ?? this.reason);
  }
}
