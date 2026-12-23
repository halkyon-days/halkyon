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

/// A new authenticator (ADR 0017): the `otpauth://` URI its app reads from a
/// QR code, shown this once, and the ID a code from it confirms.
abstract class AuthenticatorEnrolment
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AuthenticatorEnrolment._({
    required this.authenticator,
    required this.uri,
  });

  factory AuthenticatorEnrolment({
    required _isc.UuidValue authenticator,
    required String uri,
  }) = _AuthenticatorEnrolmentImpl;

  factory AuthenticatorEnrolment.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AuthenticatorEnrolment(
      authenticator: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['authenticator'],
      ),
      uri: jsonSerialization['uri'] as String,
    );
  }

  _isc.UuidValue authenticator;

  String uri;

  /// Returns a shallow copy of this [AuthenticatorEnrolment]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AuthenticatorEnrolment copyWith({
    _isc.UuidValue? authenticator,
    String? uri,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AuthenticatorEnrolment',
      'authenticator': authenticator.toJson(),
      'uri': uri,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AuthenticatorEnrolment',
      'authenticator': authenticator.toJson(),
      'uri': uri,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AuthenticatorEnrolmentImpl extends AuthenticatorEnrolment {
  _AuthenticatorEnrolmentImpl({
    required _isc.UuidValue authenticator,
    required String uri,
  }) : super._(
         authenticator: authenticator,
         uri: uri,
       );

  /// Returns a shallow copy of this [AuthenticatorEnrolment]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AuthenticatorEnrolment copyWith({
    _isc.UuidValue? authenticator,
    String? uri,
  }) {
    return AuthenticatorEnrolment(
      authenticator: authenticator ?? this.authenticator,
      uri: uri ?? this.uri,
    );
  }
}
