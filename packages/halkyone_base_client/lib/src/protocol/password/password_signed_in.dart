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

import 'package:halkyone_base_client/src/protocol/protocol.dart' as _ic344pde;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../password/wrapped_keys.dart' as _i2rxumte;

/// Signed in with a password (ADR 0017): SRP's proof M2, which the device
/// checks before it trusts anything else here, the account's public keys and
/// its private keys under the password's key, which the device opens, and
/// the session. With [needsAuthenticator], the device sets up an
/// authenticator before anything else (a reset of the second factor took
/// effect).
abstract class PasswordSignedIn
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PasswordSignedIn._({
    required this.serverProof,
    required this.encryptionPublicKey,
    required this.signingPublicKey,
    required this.passwordKeys,
    required this.needsAuthenticator,
    this.sessionEndedForProofsAt,
    required this.authStrategy,
    required this.token,
    this.tokenExpiresAt,
    this.refreshToken,
    required this.authUserId,
    required this.scopeNames,
  });

  factory PasswordSignedIn({
    required _idt.ByteData serverProof,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passwordKeys,
    required bool needsAuthenticator,
    DateTime? sessionEndedForProofsAt,
    required String authStrategy,
    required String token,
    DateTime? tokenExpiresAt,
    String? refreshToken,
    required _isc.UuidValue authUserId,
    required Set<String> scopeNames,
  }) = _PasswordSignedInImpl;

  factory PasswordSignedIn.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasswordSignedIn(
      serverProof: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['serverProof'],
      ),
      encryptionPublicKey: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['encryptionPublicKey'],
      ),
      signingPublicKey: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['signingPublicKey'],
      ),
      passwordKeys: _ic344pde.Protocol().deserialize<_i2rxumte.WrappedKeys>(
        jsonSerialization['passwordKeys'],
      ),
      needsAuthenticator: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['needsAuthenticator'],
      ),
      sessionEndedForProofsAt:
          jsonSerialization['sessionEndedForProofsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['sessionEndedForProofsAt'],
            ),
      authStrategy: jsonSerialization['authStrategy'] as String,
      token: jsonSerialization['token'] as String,
      tokenExpiresAt: jsonSerialization['tokenExpiresAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['tokenExpiresAt'],
            ),
      refreshToken: jsonSerialization['refreshToken'] as String?,
      authUserId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      scopeNames: _ic344pde.Protocol().deserialize<Set<String>>(
        jsonSerialization['scopeNames'],
      ),
    );
  }

  _idt.ByteData serverProof;

  _idt.ByteData encryptionPublicKey;

  _idt.ByteData signingPublicKey;

  _i2rxumte.WrappedKeys passwordKeys;

  bool needsAuthenticator;

  /// When a session of the account was last ended for ten wrong proofs in
  /// a row (someone with a session tried the password or its codes), until
  /// the owner dismisses the warning or sets a new password; null for none.
  DateTime? sessionEndedForProofsAt;

  /// The session, as Serverpod's `AuthSuccess` has it (the device makes one
  /// of these fields for its session manager).
  String authStrategy;

  String token;

  DateTime? tokenExpiresAt;

  String? refreshToken;

  _isc.UuidValue authUserId;

  Set<String> scopeNames;

  /// Returns a shallow copy of this [PasswordSignedIn]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PasswordSignedIn copyWith({
    _idt.ByteData? serverProof,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passwordKeys,
    bool? needsAuthenticator,
    DateTime? sessionEndedForProofsAt = const _isc.$UndefinedDateTime(),
    String? authStrategy,
    String? token,
    DateTime? tokenExpiresAt = const _isc.$UndefinedDateTime(),
    String? refreshToken,
    _isc.UuidValue? authUserId,
    Set<String>? scopeNames,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasswordSignedIn',
      'serverProof': serverProof.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passwordKeys': passwordKeys.toJson(),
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
      '__className__': 'halkyone_base.PasswordSignedIn',
      'serverProof': serverProof.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passwordKeys': passwordKeys.toJsonForProtocol(),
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
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PasswordSignedInImpl extends PasswordSignedIn {
  _PasswordSignedInImpl({
    required _idt.ByteData serverProof,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passwordKeys,
    required bool needsAuthenticator,
    DateTime? sessionEndedForProofsAt,
    required String authStrategy,
    required String token,
    DateTime? tokenExpiresAt,
    String? refreshToken,
    required _isc.UuidValue authUserId,
    required Set<String> scopeNames,
  }) : super._(
         serverProof: serverProof,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
         passwordKeys: passwordKeys,
         needsAuthenticator: needsAuthenticator,
         sessionEndedForProofsAt: sessionEndedForProofsAt,
         authStrategy: authStrategy,
         token: token,
         tokenExpiresAt: tokenExpiresAt,
         refreshToken: refreshToken,
         authUserId: authUserId,
         scopeNames: scopeNames,
       );

  /// Returns a shallow copy of this [PasswordSignedIn]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PasswordSignedIn copyWith({
    _idt.ByteData? serverProof,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passwordKeys,
    bool? needsAuthenticator,
    DateTime? sessionEndedForProofsAt = const _isc.$UndefinedDateTime(),
    String? authStrategy,
    String? token,
    DateTime? tokenExpiresAt = const _isc.$UndefinedDateTime(),
    Object? refreshToken = _Undefined,
    _isc.UuidValue? authUserId,
    Set<String>? scopeNames,
  }) {
    return PasswordSignedIn(
      serverProof: serverProof ?? this.serverProof.clone(),
      encryptionPublicKey:
          encryptionPublicKey ?? this.encryptionPublicKey.clone(),
      signingPublicKey: signingPublicKey ?? this.signingPublicKey.clone(),
      passwordKeys: passwordKeys ?? this.passwordKeys.copyWith(),
      needsAuthenticator: needsAuthenticator ?? this.needsAuthenticator,
      sessionEndedForProofsAt: sessionEndedForProofsAt is _isc.UndefinedSentinel
          ? this.sessionEndedForProofsAt
          : sessionEndedForProofsAt,
      authStrategy: authStrategy ?? this.authStrategy,
      token: token ?? this.token,
      tokenExpiresAt: tokenExpiresAt is _isc.UndefinedSentinel
          ? this.tokenExpiresAt
          : tokenExpiresAt,
      refreshToken: refreshToken is String? ? refreshToken : this.refreshToken,
      authUserId: authUserId ?? this.authUserId,
      scopeNames: scopeNames ?? this.scopeNames.map((e0) => e0).toSet(),
    );
  }
}
