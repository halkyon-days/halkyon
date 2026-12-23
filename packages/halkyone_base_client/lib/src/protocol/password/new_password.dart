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

/// A new password for an account whose keys stay (ADR 0017: a lost password,
/// proven with the recovery phrase): a new salt, costs, verifier, and the
/// same private keys wrapped under the new password's key.
abstract class NewPassword
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NewPassword._({
    required this.salt,
    required this.costs,
    required this.verifier,
    required this.passwordKeys,
  });

  factory NewPassword({
    required _idt.ByteData salt,
    required _ioe6tior.PasswordCosts costs,
    required _idt.ByteData verifier,
    required _i2rxumte.WrappedKeys passwordKeys,
  }) = _NewPasswordImpl;

  factory NewPassword.fromJson(Map<String, dynamic> jsonSerialization) {
    return NewPassword(
      salt: _isc.ByteDataJsonExtension.fromJson(jsonSerialization['salt']),
      costs: _ic344pde.Protocol().deserialize<_ioe6tior.PasswordCosts>(
        jsonSerialization['costs'],
      ),
      verifier: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['verifier'],
      ),
      passwordKeys: _ic344pde.Protocol().deserialize<_i2rxumte.WrappedKeys>(
        jsonSerialization['passwordKeys'],
      ),
    );
  }

  _idt.ByteData salt;

  _ioe6tior.PasswordCosts costs;

  _idt.ByteData verifier;

  _i2rxumte.WrappedKeys passwordKeys;

  /// Returns a shallow copy of this [NewPassword]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NewPassword copyWith({
    _idt.ByteData? salt,
    _ioe6tior.PasswordCosts? costs,
    _idt.ByteData? verifier,
    _i2rxumte.WrappedKeys? passwordKeys,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.NewPassword',
      'salt': salt.toJson(),
      'costs': costs.toJson(),
      'verifier': verifier.toJson(),
      'passwordKeys': passwordKeys.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.NewPassword',
      'salt': salt.toJson(),
      'costs': costs.toJsonForProtocol(),
      'verifier': verifier.toJson(),
      'passwordKeys': passwordKeys.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _NewPasswordImpl extends NewPassword {
  _NewPasswordImpl({
    required _idt.ByteData salt,
    required _ioe6tior.PasswordCosts costs,
    required _idt.ByteData verifier,
    required _i2rxumte.WrappedKeys passwordKeys,
  }) : super._(
         salt: salt,
         costs: costs,
         verifier: verifier,
         passwordKeys: passwordKeys,
       );

  /// Returns a shallow copy of this [NewPassword]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NewPassword copyWith({
    _idt.ByteData? salt,
    _ioe6tior.PasswordCosts? costs,
    _idt.ByteData? verifier,
    _i2rxumte.WrappedKeys? passwordKeys,
  }) {
    return NewPassword(
      salt: salt ?? this.salt.clone(),
      costs: costs ?? this.costs.copyWith(),
      verifier: verifier ?? this.verifier.clone(),
      passwordKeys: passwordKeys ?? this.passwordKeys.copyWith(),
    );
  }
}
