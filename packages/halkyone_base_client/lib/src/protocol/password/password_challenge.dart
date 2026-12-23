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

/// The register's answer to the first step of signing in with a password
/// (ADR 0017, SRP-6a): what the device needs to derive the password's keys
/// and its proof. Alike for an address nobody has.
abstract class PasswordChallenge
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PasswordChallenge._({
    required this.challenge,
    required this.salt,
    required this.costs,
    required this.serverValue,
  });

  factory PasswordChallenge({
    required _isc.UuidValue challenge,
    required _idt.ByteData salt,
    required _ioe6tior.PasswordCosts costs,
    required _idt.ByteData serverValue,
  }) = _PasswordChallengeImpl;

  factory PasswordChallenge.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasswordChallenge(
      challenge: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['challenge'],
      ),
      salt: _isc.ByteDataJsonExtension.fromJson(jsonSerialization['salt']),
      costs: _ic344pde.Protocol().deserialize<_ioe6tior.PasswordCosts>(
        jsonSerialization['costs'],
      ),
      serverValue: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['serverValue'],
      ),
    );
  }

  /// Names this sign-in in the second step; SRP's identity too.
  _isc.UuidValue challenge;

  _idt.ByteData salt;

  _ioe6tior.PasswordCosts costs;

  /// SRP's B, big-endian.
  _idt.ByteData serverValue;

  /// Returns a shallow copy of this [PasswordChallenge]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PasswordChallenge copyWith({
    _isc.UuidValue? challenge,
    _idt.ByteData? salt,
    _ioe6tior.PasswordCosts? costs,
    _idt.ByteData? serverValue,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasswordChallenge',
      'challenge': challenge.toJson(),
      'salt': salt.toJson(),
      'costs': costs.toJson(),
      'serverValue': serverValue.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PasswordChallenge',
      'challenge': challenge.toJson(),
      'salt': salt.toJson(),
      'costs': costs.toJsonForProtocol(),
      'serverValue': serverValue.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PasswordChallengeImpl extends PasswordChallenge {
  _PasswordChallengeImpl({
    required _isc.UuidValue challenge,
    required _idt.ByteData salt,
    required _ioe6tior.PasswordCosts costs,
    required _idt.ByteData serverValue,
  }) : super._(
         challenge: challenge,
         salt: salt,
         costs: costs,
         serverValue: serverValue,
       );

  /// Returns a shallow copy of this [PasswordChallenge]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PasswordChallenge copyWith({
    _isc.UuidValue? challenge,
    _idt.ByteData? salt,
    _ioe6tior.PasswordCosts? costs,
    _idt.ByteData? serverValue,
  }) {
    return PasswordChallenge(
      challenge: challenge ?? this.challenge,
      salt: salt ?? this.salt.clone(),
      costs: costs ?? this.costs.copyWith(),
      serverValue: serverValue ?? this.serverValue.clone(),
    );
  }
}
