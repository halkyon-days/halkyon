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

/// What the register gives a member (or itself) once a password sign-in's
/// proof and second factor checked (ADR 0017): the account, SRP's proof M2
/// for the device, the account's keys as the register keeps them, and
/// whether an authenticator must now be set up (after a reset of the second
/// factor took effect). The member issues its own session for the account.
abstract class PasswordProof
    implements _is.SerializableModel, _is.ProtocolSerialization {
  PasswordProof._({
    required this.account,
    required this.serverProof,
    required this.encryptionPublicKey,
    required this.signingPublicKey,
    required this.passwordKeys,
    required this.needsAuthenticator,
    this.sessionsEndedBefore,
    this.sessionEndedForProofsAt,
  });

  factory PasswordProof({
    required _is.UuidValue account,
    required _idt.ByteData serverProof,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passwordKeys,
    required bool needsAuthenticator,
    DateTime? sessionsEndedBefore,
    DateTime? sessionEndedForProofsAt,
  }) = _PasswordProofImpl;

  factory PasswordProof.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasswordProof(
      account: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['account'],
      ),
      serverProof: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['serverProof'],
      ),
      encryptionPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['encryptionPublicKey'],
      ),
      signingPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['signingPublicKey'],
      ),
      passwordKeys: _i4jw3l1y.Protocol().deserialize<_i2rxumte.WrappedKeys>(
        jsonSerialization['passwordKeys'],
      ),
      needsAuthenticator: _is.BoolJsonExtension.fromJson(
        jsonSerialization['needsAuthenticator'],
      ),
      sessionsEndedBefore: jsonSerialization['sessionsEndedBefore'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['sessionsEndedBefore'],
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

  _idt.ByteData serverProof;

  _idt.ByteData encryptionPublicKey;

  _idt.ByteData signingPublicKey;

  _i2rxumte.WrappedKeys passwordKeys;

  bool needsAuthenticator;

  /// Where the sign-in carried out a reset of the authenticators: the
  /// moment every session of the account made before ended (the fourth
  /// reading), which the session issued for it comes after
  /// (`issueSessionAfter`).
  DateTime? sessionsEndedBefore;

  /// The owner's warning that a session of the account was ended for ten
  /// wrong proofs in a row, as the account's sign-in ways carry it.
  DateTime? sessionEndedForProofsAt;

  /// Returns a shallow copy of this [PasswordProof]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PasswordProof copyWith({
    _is.UuidValue? account,
    _idt.ByteData? serverProof,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passwordKeys,
    bool? needsAuthenticator,
    DateTime? sessionsEndedBefore = const _is.$UndefinedDateTime(),
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasswordProof',
      'account': account.toJson(),
      'serverProof': serverProof.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passwordKeys': passwordKeys.toJson(),
      'needsAuthenticator': needsAuthenticator,
      if (sessionsEndedBefore != null)
        'sessionsEndedBefore': sessionsEndedBefore?.toJson(),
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

class _PasswordProofImpl extends PasswordProof {
  _PasswordProofImpl({
    required _is.UuidValue account,
    required _idt.ByteData serverProof,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passwordKeys,
    required bool needsAuthenticator,
    DateTime? sessionsEndedBefore,
    DateTime? sessionEndedForProofsAt,
  }) : super._(
         account: account,
         serverProof: serverProof,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
         passwordKeys: passwordKeys,
         needsAuthenticator: needsAuthenticator,
         sessionsEndedBefore: sessionsEndedBefore,
         sessionEndedForProofsAt: sessionEndedForProofsAt,
       );

  /// Returns a shallow copy of this [PasswordProof]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PasswordProof copyWith({
    _is.UuidValue? account,
    _idt.ByteData? serverProof,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passwordKeys,
    bool? needsAuthenticator,
    DateTime? sessionsEndedBefore = const _is.$UndefinedDateTime(),
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
  }) {
    return PasswordProof(
      account: account ?? this.account,
      serverProof: serverProof ?? this.serverProof.clone(),
      encryptionPublicKey:
          encryptionPublicKey ?? this.encryptionPublicKey.clone(),
      signingPublicKey: signingPublicKey ?? this.signingPublicKey.clone(),
      passwordKeys: passwordKeys ?? this.passwordKeys.copyWith(),
      needsAuthenticator: needsAuthenticator ?? this.needsAuthenticator,
      sessionsEndedBefore: sessionsEndedBefore is _is.UndefinedSentinel
          ? this.sessionsEndedBefore
          : sessionsEndedBefore,
      sessionEndedForProofsAt: sessionEndedForProofsAt is _is.UndefinedSentinel
          ? this.sessionEndedForProofsAt
          : sessionEndedForProofsAt,
    );
  }
}
