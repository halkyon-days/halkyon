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

import '../auth/email_sign_in_refusal.dart' as _in9x16lz;

/// Mailing a code, accepting it, or signing in with an email address was
/// refused; nothing changed.
abstract class EmailSignInRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  EmailSignInRefusedException._({required this.reason});

  factory EmailSignInRefusedException({
    required _in9x16lz.EmailSignInRefusal reason,
  }) = _EmailSignInRefusedExceptionImpl;

  factory EmailSignInRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return EmailSignInRefusedException(
      reason: _in9x16lz.EmailSignInRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why it was refused.
  _in9x16lz.EmailSignInRefusal reason;

  /// Returns a shallow copy of this [EmailSignInRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EmailSignInRefusedException copyWith({_in9x16lz.EmailSignInRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.EmailSignInRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.EmailSignInRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'EmailSignInRefusedException(reason: $reason)';
  }
}

class _EmailSignInRefusedExceptionImpl extends EmailSignInRefusedException {
  _EmailSignInRefusedExceptionImpl({
    required _in9x16lz.EmailSignInRefusal reason,
  }) : super._(reason: reason);

  /// Returns a shallow copy of this [EmailSignInRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EmailSignInRefusedException copyWith({_in9x16lz.EmailSignInRefusal? reason}) {
    return EmailSignInRefusedException(reason: reason ?? this.reason);
  }
}
