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

import '../admission/sign_up_refusal.dart' as _ib0mzqlk;

/// A sign-up was refused before anything was made; the identity or the
/// code it came with stays as it was.
abstract class SignUpRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  SignUpRefusedException._({required this.reason});

  factory SignUpRefusedException({required _ib0mzqlk.SignUpRefusal reason}) =
      _SignUpRefusedExceptionImpl;

  factory SignUpRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SignUpRefusedException(
      reason: _ib0mzqlk.SignUpRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why it was refused.
  _ib0mzqlk.SignUpRefusal reason;

  /// Returns a shallow copy of this [SignUpRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SignUpRefusedException copyWith({_ib0mzqlk.SignUpRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SignUpRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SignUpRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'SignUpRefusedException(reason: $reason)';
  }
}

class _SignUpRefusedExceptionImpl extends SignUpRefusedException {
  _SignUpRefusedExceptionImpl({required _ib0mzqlk.SignUpRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [SignUpRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SignUpRefusedException copyWith({_ib0mzqlk.SignUpRefusal? reason}) {
    return SignUpRefusedException(reason: reason ?? this.reason);
  }
}
