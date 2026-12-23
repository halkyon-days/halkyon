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

import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// What a signed-in owner proves to change how their account is secured
/// (ADR 0017; the third reading, as Proton has it): the password's SRP
/// proof for a challenge `password.beginChange` gave, bound to the base URL
/// the device addressed and to what it approves (SRP's identity carries a
/// purpose and the digest of what is set, which the register works out from
/// the call that brings the proof, so a proof made for one change counts for
/// no other), and a TOTP code from one of the account's confirmed
/// authenticators or one of its recovery codes. Adding an authenticator once
/// one is confirmed, removing a confirmed one, new recovery codes, a new
/// recovery phrase and a new password take it: a session alone never gets a
/// code checked.
abstract class OwnerProof
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  OwnerProof._({
    required this.challenge,
    required this.clientValue,
    required this.clientProof,
    required this.instanceUrl,
    this.totpCode,
    this.recoveryCode,
  });

  factory OwnerProof({
    required _isc.UuidValue challenge,
    required _idt.ByteData clientValue,
    required _idt.ByteData clientProof,
    required String instanceUrl,
    String? totpCode,
    String? recoveryCode,
  }) = _OwnerProofImpl;

  factory OwnerProof.fromJson(Map<String, dynamic> jsonSerialization) {
    return OwnerProof(
      challenge: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['challenge'],
      ),
      clientValue: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['clientValue'],
      ),
      clientProof: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['clientProof'],
      ),
      instanceUrl: jsonSerialization['instanceUrl'] as String,
      totpCode: jsonSerialization['totpCode'] as String?,
      recoveryCode: jsonSerialization['recoveryCode'] as String?,
    );
  }

  _isc.UuidValue challenge;

  _idt.ByteData clientValue;

  _idt.ByteData clientProof;

  /// The instance's base URL the device addressed (scheme, host, port,
  /// path): the server it reached checks it is its own before the
  /// register binds the proof to it.
  String instanceUrl;

  String? totpCode;

  String? recoveryCode;

  /// Returns a shallow copy of this [OwnerProof]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  OwnerProof copyWith({
    _isc.UuidValue? challenge,
    _idt.ByteData? clientValue,
    _idt.ByteData? clientProof,
    String? instanceUrl,
    String? totpCode,
    String? recoveryCode,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.OwnerProof',
      'challenge': challenge.toJson(),
      'clientValue': clientValue.toJson(),
      'clientProof': clientProof.toJson(),
      'instanceUrl': instanceUrl,
      if (totpCode != null) 'totpCode': totpCode,
      if (recoveryCode != null) 'recoveryCode': recoveryCode,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.OwnerProof',
      'challenge': challenge.toJson(),
      'clientValue': clientValue.toJson(),
      'clientProof': clientProof.toJson(),
      'instanceUrl': instanceUrl,
      if (totpCode != null) 'totpCode': totpCode,
      if (recoveryCode != null) 'recoveryCode': recoveryCode,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _OwnerProofImpl extends OwnerProof {
  _OwnerProofImpl({
    required _isc.UuidValue challenge,
    required _idt.ByteData clientValue,
    required _idt.ByteData clientProof,
    required String instanceUrl,
    String? totpCode,
    String? recoveryCode,
  }) : super._(
         challenge: challenge,
         clientValue: clientValue,
         clientProof: clientProof,
         instanceUrl: instanceUrl,
         totpCode: totpCode,
         recoveryCode: recoveryCode,
       );

  /// Returns a shallow copy of this [OwnerProof]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  OwnerProof copyWith({
    _isc.UuidValue? challenge,
    _idt.ByteData? clientValue,
    _idt.ByteData? clientProof,
    String? instanceUrl,
    Object? totpCode = _Undefined,
    Object? recoveryCode = _Undefined,
  }) {
    return OwnerProof(
      challenge: challenge ?? this.challenge,
      clientValue: clientValue ?? this.clientValue.clone(),
      clientProof: clientProof ?? this.clientProof.clone(),
      instanceUrl: instanceUrl ?? this.instanceUrl,
      totpCode: totpCode is String? ? totpCode : this.totpCode,
      recoveryCode: recoveryCode is String? ? recoveryCode : this.recoveryCode,
    );
  }
}
