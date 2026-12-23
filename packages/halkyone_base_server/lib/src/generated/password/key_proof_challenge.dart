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

/// What a device needs to prove the recovery phrase (ADR 0017): the
/// account's private keys wrapped under the phrase's key and its public
/// keys, which the device opens with the phrase, and a nonce it signs with
/// the phrase's own proof key, within two minutes, once. Alike for an
/// address nobody has.
abstract class KeyProofChallenge
    implements _is.SerializableModel, _is.ProtocolSerialization {
  KeyProofChallenge._({
    required this.challenge,
    required this.nonce,
    required this.encryptionPublicKey,
    required this.signingPublicKey,
    required this.recoveryKeys,
  });

  factory KeyProofChallenge({
    required _is.UuidValue challenge,
    required _idt.ByteData nonce,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys recoveryKeys,
  }) = _KeyProofChallengeImpl;

  factory KeyProofChallenge.fromJson(Map<String, dynamic> jsonSerialization) {
    return KeyProofChallenge(
      challenge: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['challenge'],
      ),
      nonce: _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
      encryptionPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['encryptionPublicKey'],
      ),
      signingPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['signingPublicKey'],
      ),
      recoveryKeys: _i4jw3l1y.Protocol().deserialize<_i2rxumte.WrappedKeys>(
        jsonSerialization['recoveryKeys'],
      ),
    );
  }

  _is.UuidValue challenge;

  _idt.ByteData nonce;

  _idt.ByteData encryptionPublicKey;

  _idt.ByteData signingPublicKey;

  _i2rxumte.WrappedKeys recoveryKeys;

  /// Returns a shallow copy of this [KeyProofChallenge]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  KeyProofChallenge copyWith({
    _is.UuidValue? challenge,
    _idt.ByteData? nonce,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? recoveryKeys,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.KeyProofChallenge',
      'challenge': challenge.toJson(),
      'nonce': nonce.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'recoveryKeys': recoveryKeys.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.KeyProofChallenge',
      'challenge': challenge.toJson(),
      'nonce': nonce.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'recoveryKeys': recoveryKeys.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _KeyProofChallengeImpl extends KeyProofChallenge {
  _KeyProofChallengeImpl({
    required _is.UuidValue challenge,
    required _idt.ByteData nonce,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys recoveryKeys,
  }) : super._(
         challenge: challenge,
         nonce: nonce,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
         recoveryKeys: recoveryKeys,
       );

  /// Returns a shallow copy of this [KeyProofChallenge]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  KeyProofChallenge copyWith({
    _is.UuidValue? challenge,
    _idt.ByteData? nonce,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? recoveryKeys,
  }) {
    return KeyProofChallenge(
      challenge: challenge ?? this.challenge,
      nonce: nonce ?? this.nonce.clone(),
      encryptionPublicKey:
          encryptionPublicKey ?? this.encryptionPublicKey.clone(),
      signingPublicKey: signingPublicKey ?? this.signingPublicKey.clone(),
      recoveryKeys: recoveryKeys ?? this.recoveryKeys.copyWith(),
    );
  }
}
