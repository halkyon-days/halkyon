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
import 'dart:typed_data' as _idt;

import 'package:halkyone_base_server/src/generated/protocol.dart' as _i4jw3l1y;
import 'package:serverpod/serverpod.dart' as _is;

import '../password/wrapped_keys.dart' as _i2rxumte;

/// What the register gives a member (or itself) once a passkey's answer
/// checked (ADR 0077; ADR 0084, D15): the account, its public keys and its
/// private keys under the passkey's key. The member issues its own session.
abstract class PasskeyProof
    implements _is.SerializableModel, _is.ProtocolSerialization {
  PasskeyProof._({
    required this.account,
    required this.credentialId,
    required this.encryptionPublicKey,
    required this.signingPublicKey,
    required this.passkeyKeys,
    required this.needsAuthenticator,
    this.sessionEndedForProofsAt,
  });

  factory PasskeyProof({
    required _is.UuidValue account,
    required String credentialId,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passkeyKeys,
    required bool needsAuthenticator,
    DateTime? sessionEndedForProofsAt,
  }) = _PasskeyProofImpl;

  factory PasskeyProof.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasskeyProof(
      account: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['account'],
      ),
      credentialId: jsonSerialization['credentialId'] as String,
      encryptionPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['encryptionPublicKey'],
      ),
      signingPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['signingPublicKey'],
      ),
      passkeyKeys: _i4jw3l1y.Protocol().deserialize<_i2rxumte.WrappedKeys>(
        jsonSerialization['passkeyKeys'],
      ),
      needsAuthenticator: _is.BoolJsonExtension.fromJson(
        jsonSerialization['needsAuthenticator'],
      ),
      sessionEndedForProofsAt:
          jsonSerialization['sessionEndedForProofsAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['sessionEndedForProofsAt'],
            ),
    );
  }

  _is.UuidValue account;

  /// The credential that answered, in base64url.
  String credentialId;

  _idt.ByteData encryptionPublicKey;

  _idt.ByteData signingPublicKey;

  _i2rxumte.WrappedKeys passkeyKeys;

  /// Whether the account has no confirmed authenticator any more, after a
  /// reset: the device sets one up.
  bool needsAuthenticator;

  /// As the password sign-in's.
  DateTime? sessionEndedForProofsAt;

  /// Returns a shallow copy of this [PasskeyProof]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PasskeyProof copyWith({
    _is.UuidValue? account,
    String? credentialId,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passkeyKeys,
    bool? needsAuthenticator,
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasskeyProof',
      'account': account.toJson(),
      'credentialId': credentialId,
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passkeyKeys': passkeyKeys.toJson(),
      'needsAuthenticator': needsAuthenticator,
      if (sessionEndedForProofsAt != null)
        'sessionEndedForProofsAt': sessionEndedForProofsAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _PasskeyProofImpl extends PasskeyProof {
  _PasskeyProofImpl({
    required _is.UuidValue account,
    required String credentialId,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passkeyKeys,
    required bool needsAuthenticator,
    DateTime? sessionEndedForProofsAt,
  }) : super._(
         account: account,
         credentialId: credentialId,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
         passkeyKeys: passkeyKeys,
         needsAuthenticator: needsAuthenticator,
         sessionEndedForProofsAt: sessionEndedForProofsAt,
       );

  /// Returns a shallow copy of this [PasskeyProof]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PasskeyProof copyWith({
    _is.UuidValue? account,
    String? credentialId,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passkeyKeys,
    bool? needsAuthenticator,
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
  }) {
    return PasskeyProof(
      account: account ?? this.account,
      credentialId: credentialId ?? this.credentialId,
      encryptionPublicKey:
          encryptionPublicKey ?? this.encryptionPublicKey.clone(),
      signingPublicKey: signingPublicKey ?? this.signingPublicKey.clone(),
      passkeyKeys: passkeyKeys ?? this.passkeyKeys.copyWith(),
      needsAuthenticator: needsAuthenticator ?? this.needsAuthenticator,
      sessionEndedForProofsAt: sessionEndedForProofsAt is _is.UndefinedSentinel
          ? this.sessionEndedForProofsAt
          : sessionEndedForProofsAt,
    );
  }
}
