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

/// Signed in with a passkey (ADR 0077; ADR 0084, D15): the account's public
/// keys and its private keys under the passkey's key, which the device opens
/// with the passkey's PRF output (that they open proves the instance keeps
/// this account's), and the session.
abstract class PasskeySignedIn
    implements _is.SerializableModel, _is.ProtocolSerialization {
  PasskeySignedIn._({
    required this.credentialId,
    required this.encryptionPublicKey,
    required this.signingPublicKey,
    required this.passkeyKeys,
    required this.needsAuthenticator,
    this.sessionEndedForProofsAt,
    required this.authStrategy,
    required this.token,
    this.tokenExpiresAt,
    this.refreshToken,
    required this.authUserId,
    required this.scopeNames,
  });

  factory PasskeySignedIn({
    required String credentialId,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passkeyKeys,
    required bool needsAuthenticator,
    DateTime? sessionEndedForProofsAt,
    required String authStrategy,
    required String token,
    DateTime? tokenExpiresAt,
    String? refreshToken,
    required _is.UuidValue authUserId,
    required Set<String> scopeNames,
  }) = _PasskeySignedInImpl;

  factory PasskeySignedIn.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasskeySignedIn(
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
      authStrategy: jsonSerialization['authStrategy'] as String,
      token: jsonSerialization['token'] as String,
      tokenExpiresAt: jsonSerialization['tokenExpiresAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['tokenExpiresAt'],
            ),
      refreshToken: jsonSerialization['refreshToken'] as String?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      scopeNames: _i4jw3l1y.Protocol().deserialize<Set<String>>(
        jsonSerialization['scopeNames'],
      ),
    );
  }

  /// The credential that answered, in base64url.
  String credentialId;

  _idt.ByteData encryptionPublicKey;

  _idt.ByteData signingPublicKey;

  _i2rxumte.WrappedKeys passkeyKeys;

  bool needsAuthenticator;

  /// As the password sign-in's.
  DateTime? sessionEndedForProofsAt;

  /// The session, as Serverpod's `AuthSuccess` has it.
  String authStrategy;

  String token;

  DateTime? tokenExpiresAt;

  String? refreshToken;

  _is.UuidValue authUserId;

  Set<String> scopeNames;

  /// Returns a shallow copy of this [PasskeySignedIn]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PasskeySignedIn copyWith({
    String? credentialId,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passkeyKeys,
    bool? needsAuthenticator,
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
    String? authStrategy,
    String? token,
    DateTime? tokenExpiresAt = const _is.$UndefinedDateTime(),
    String? refreshToken,
    _is.UuidValue? authUserId,
    Set<String>? scopeNames,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasskeySignedIn',
      'credentialId': credentialId,
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passkeyKeys': passkeyKeys.toJson(),
      'needsAuthenticator': needsAuthenticator,
      if (sessionEndedForProofsAt != null)
        'sessionEndedForProofsAt': sessionEndedForProofsAt?.toJson(),
      'authStrategy': authStrategy,
      'token': token,
      if (tokenExpiresAt != null) 'tokenExpiresAt': tokenExpiresAt?.toJson(),
      if (refreshToken != null) 'refreshToken': refreshToken,
      'authUserId': authUserId.toJson(),
      'scopeNames': scopeNames.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PasskeySignedIn',
      'credentialId': credentialId,
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passkeyKeys': passkeyKeys.toJsonForProtocol(),
      'needsAuthenticator': needsAuthenticator,
      if (sessionEndedForProofsAt != null)
        'sessionEndedForProofsAt': sessionEndedForProofsAt?.toJson(),
      'authStrategy': authStrategy,
      'token': token,
      if (tokenExpiresAt != null) 'tokenExpiresAt': tokenExpiresAt?.toJson(),
      if (refreshToken != null) 'refreshToken': refreshToken,
      'authUserId': authUserId.toJson(),
      'scopeNames': scopeNames.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PasskeySignedInImpl extends PasskeySignedIn {
  _PasskeySignedInImpl({
    required String credentialId,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passkeyKeys,
    required bool needsAuthenticator,
    DateTime? sessionEndedForProofsAt,
    required String authStrategy,
    required String token,
    DateTime? tokenExpiresAt,
    String? refreshToken,
    required _is.UuidValue authUserId,
    required Set<String> scopeNames,
  }) : super._(
         credentialId: credentialId,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
         passkeyKeys: passkeyKeys,
         needsAuthenticator: needsAuthenticator,
         sessionEndedForProofsAt: sessionEndedForProofsAt,
         authStrategy: authStrategy,
         token: token,
         tokenExpiresAt: tokenExpiresAt,
         refreshToken: refreshToken,
         authUserId: authUserId,
         scopeNames: scopeNames,
       );

  /// Returns a shallow copy of this [PasskeySignedIn]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PasskeySignedIn copyWith({
    String? credentialId,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passkeyKeys,
    bool? needsAuthenticator,
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
    String? authStrategy,
    String? token,
    DateTime? tokenExpiresAt = const _is.$UndefinedDateTime(),
    Object? refreshToken = _Undefined,
    _is.UuidValue? authUserId,
    Set<String>? scopeNames,
  }) {
    return PasskeySignedIn(
      credentialId: credentialId ?? this.credentialId,
      encryptionPublicKey:
          encryptionPublicKey ?? this.encryptionPublicKey.clone(),
      signingPublicKey: signingPublicKey ?? this.signingPublicKey.clone(),
      passkeyKeys: passkeyKeys ?? this.passkeyKeys.copyWith(),
      needsAuthenticator: needsAuthenticator ?? this.needsAuthenticator,
      sessionEndedForProofsAt: sessionEndedForProofsAt is _is.UndefinedSentinel
          ? this.sessionEndedForProofsAt
          : sessionEndedForProofsAt,
      authStrategy: authStrategy ?? this.authStrategy,
      token: token ?? this.token,
      tokenExpiresAt: tokenExpiresAt is _is.UndefinedSentinel
          ? this.tokenExpiresAt
          : tokenExpiresAt,
      refreshToken: refreshToken is String? ? refreshToken : this.refreshToken,
      authUserId: authUserId ?? this.authUserId,
      scopeNames: scopeNames ?? this.scopeNames.map((e0) => e0).toSet(),
    );
  }
}
