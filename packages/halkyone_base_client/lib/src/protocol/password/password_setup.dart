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

import '../password/password_costs.dart' as _ioe6tior;
import '../password/wrapped_keys.dart' as _i2rxumte;

/// What a device sends to give an account a password (ADR 0017), all made on
/// the device: the salt and costs it derived the password's keys with, SRP's
/// verifier, the account's public keys, and its private keys wrapped under
/// the password's key and the recovery phrase's. Nothing of it signs in or
/// decrypts in the password's place.
abstract class PasswordSetup
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PasswordSetup._({
    required this.salt,
    required this.costs,
    required this.verifier,
    required this.encryptionPublicKey,
    required this.signingPublicKey,
    required this.passwordKeys,
    required this.recoveryKeys,
    required this.recoveryProofKey,
  });

  factory PasswordSetup({
    required _idt.ByteData salt,
    required _ioe6tior.PasswordCosts costs,
    required _idt.ByteData verifier,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passwordKeys,
    required _i2rxumte.WrappedKeys recoveryKeys,
    required _idt.ByteData recoveryProofKey,
  }) = _PasswordSetupImpl;

  factory PasswordSetup.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasswordSetup(
      salt: _isc.ByteDataJsonExtension.fromJson(jsonSerialization['salt']),
      costs: _ic344pde.Protocol().deserialize<_ioe6tior.PasswordCosts>(
        jsonSerialization['costs'],
      ),
      verifier: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['verifier'],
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
      recoveryKeys: _ic344pde.Protocol().deserialize<_i2rxumte.WrappedKeys>(
        jsonSerialization['recoveryKeys'],
      ),
      recoveryProofKey: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['recoveryProofKey'],
      ),
    );
  }

  _idt.ByteData salt;

  _ioe6tior.PasswordCosts costs;

  /// v = g^x mod N, big-endian.
  _idt.ByteData verifier;

  _idt.ByteData encryptionPublicKey;

  _idt.ByteData signingPublicKey;

  _i2rxumte.WrappedKeys passwordKeys;

  _i2rxumte.WrappedKeys recoveryKeys;

  /// The public half of the recovery phrase's proof key (Ed25519, from the
  /// phrase alone).
  _idt.ByteData recoveryProofKey;

  /// Returns a shallow copy of this [PasswordSetup]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PasswordSetup copyWith({
    _idt.ByteData? salt,
    _ioe6tior.PasswordCosts? costs,
    _idt.ByteData? verifier,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passwordKeys,
    _i2rxumte.WrappedKeys? recoveryKeys,
    _idt.ByteData? recoveryProofKey,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasswordSetup',
      'salt': salt.toJson(),
      'costs': costs.toJson(),
      'verifier': verifier.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passwordKeys': passwordKeys.toJson(),
      'recoveryKeys': recoveryKeys.toJson(),
      'recoveryProofKey': recoveryProofKey.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PasswordSetup',
      'salt': salt.toJson(),
      'costs': costs.toJsonForProtocol(),
      'verifier': verifier.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passwordKeys': passwordKeys.toJsonForProtocol(),
      'recoveryKeys': recoveryKeys.toJsonForProtocol(),
      'recoveryProofKey': recoveryProofKey.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PasswordSetupImpl extends PasswordSetup {
  _PasswordSetupImpl({
    required _idt.ByteData salt,
    required _ioe6tior.PasswordCosts costs,
    required _idt.ByteData verifier,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _i2rxumte.WrappedKeys passwordKeys,
    required _i2rxumte.WrappedKeys recoveryKeys,
    required _idt.ByteData recoveryProofKey,
  }) : super._(
         salt: salt,
         costs: costs,
         verifier: verifier,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
         passwordKeys: passwordKeys,
         recoveryKeys: recoveryKeys,
         recoveryProofKey: recoveryProofKey,
       );

  /// Returns a shallow copy of this [PasswordSetup]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PasswordSetup copyWith({
    _idt.ByteData? salt,
    _ioe6tior.PasswordCosts? costs,
    _idt.ByteData? verifier,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _i2rxumte.WrappedKeys? passwordKeys,
    _i2rxumte.WrappedKeys? recoveryKeys,
    _idt.ByteData? recoveryProofKey,
  }) {
    return PasswordSetup(
      salt: salt ?? this.salt.clone(),
      costs: costs ?? this.costs.copyWith(),
      verifier: verifier ?? this.verifier.clone(),
      encryptionPublicKey:
          encryptionPublicKey ?? this.encryptionPublicKey.clone(),
      signingPublicKey: signingPublicKey ?? this.signingPublicKey.clone(),
      passwordKeys: passwordKeys ?? this.passwordKeys.copyWith(),
      recoveryKeys: recoveryKeys ?? this.recoveryKeys.copyWith(),
      recoveryProofKey: recoveryProofKey ?? this.recoveryProofKey.clone(),
    );
  }
}
