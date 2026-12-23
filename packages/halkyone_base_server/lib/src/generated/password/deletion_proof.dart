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

import 'package:serverpod/serverpod.dart' as _is;

/// What deleting an account that has a password takes (ADR 0017; the second
/// reading): the password's SRP proof for a challenge `password.beginChange`
/// gave, a TOTP or recovery code, and the base URL the device addressed, as a
/// change of password does (`OwnerProof`). A session alone deletes only an
/// account without one.
abstract class DeletionProof
    implements _is.SerializableModel, _is.ProtocolSerialization {
  DeletionProof._({
    required this.challenge,
    required this.clientValue,
    required this.clientProof,
    this.totpCode,
    this.recoveryCode,
    this.request,
    this.code,
    required this.instanceUrl,
  });

  factory DeletionProof({
    required _is.UuidValue challenge,
    required _idt.ByteData clientValue,
    required _idt.ByteData clientProof,
    String? totpCode,
    String? recoveryCode,
    _is.UuidValue? request,
    String? code,
    required String instanceUrl,
  }) = _DeletionProofImpl;

  factory DeletionProof.fromJson(Map<String, dynamic> jsonSerialization) {
    return DeletionProof(
      challenge: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['challenge'],
      ),
      clientValue: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['clientValue'],
      ),
      clientProof: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['clientProof'],
      ),
      totpCode: jsonSerialization['totpCode'] as String?,
      recoveryCode: jsonSerialization['recoveryCode'] as String?,
      request: jsonSerialization['request'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['request']),
      code: jsonSerialization['code'] as String?,
      instanceUrl: jsonSerialization['instanceUrl'] as String,
    );
  }

  _is.UuidValue challenge;

  _idt.ByteData clientValue;

  _idt.ByteData clientProof;

  String? totpCode;

  String? recoveryCode;

  /// A code by mail asked for deleting (`EmailCodePurpose.deletion`), in
  /// place of the codes above where no second factor works: a setup never
  /// finished, or the authenticators' reset taken effect (the re-review's
  /// eighth finding).
  _is.UuidValue? request;

  String? code;

  /// The instance's base URL the device addressed (scheme, host, port,
  /// path): the server it reached checks it is its own before the
  /// register binds the proof to it.
  String instanceUrl;

  /// Returns a shallow copy of this [DeletionProof]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DeletionProof copyWith({
    _is.UuidValue? challenge,
    _idt.ByteData? clientValue,
    _idt.ByteData? clientProof,
    String? totpCode,
    String? recoveryCode,
    _is.UuidValue? request = const _is.$UndefinedUuidValue(),
    String? code,
    String? instanceUrl,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.DeletionProof',
      'challenge': challenge.toJson(),
      'clientValue': clientValue.toJson(),
      'clientProof': clientProof.toJson(),
      if (totpCode != null) 'totpCode': totpCode,
      if (recoveryCode != null) 'recoveryCode': recoveryCode,
      if (request != null) 'request': request?.toJson(),
      if (code != null) 'code': code,
      'instanceUrl': instanceUrl,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.DeletionProof',
      'challenge': challenge.toJson(),
      'clientValue': clientValue.toJson(),
      'clientProof': clientProof.toJson(),
      if (totpCode != null) 'totpCode': totpCode,
      if (recoveryCode != null) 'recoveryCode': recoveryCode,
      if (request != null) 'request': request?.toJson(),
      if (code != null) 'code': code,
      'instanceUrl': instanceUrl,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DeletionProofImpl extends DeletionProof {
  _DeletionProofImpl({
    required _is.UuidValue challenge,
    required _idt.ByteData clientValue,
    required _idt.ByteData clientProof,
    String? totpCode,
    String? recoveryCode,
    _is.UuidValue? request,
    String? code,
    required String instanceUrl,
  }) : super._(
         challenge: challenge,
         clientValue: clientValue,
         clientProof: clientProof,
         totpCode: totpCode,
         recoveryCode: recoveryCode,
         request: request,
         code: code,
         instanceUrl: instanceUrl,
       );

  /// Returns a shallow copy of this [DeletionProof]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DeletionProof copyWith({
    _is.UuidValue? challenge,
    _idt.ByteData? clientValue,
    _idt.ByteData? clientProof,
    Object? totpCode = _Undefined,
    Object? recoveryCode = _Undefined,
    _is.UuidValue? request = const _is.$UndefinedUuidValue(),
    Object? code = _Undefined,
    String? instanceUrl,
  }) {
    return DeletionProof(
      challenge: challenge ?? this.challenge,
      clientValue: clientValue ?? this.clientValue.clone(),
      clientProof: clientProof ?? this.clientProof.clone(),
      totpCode: totpCode is String? ? totpCode : this.totpCode,
      recoveryCode: recoveryCode is String? ? recoveryCode : this.recoveryCode,
      request: request is _is.UndefinedSentinel ? this.request : request,
      code: code is String? ? code : this.code,
      instanceUrl: instanceUrl ?? this.instanceUrl,
    );
  }
}
