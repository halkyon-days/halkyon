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

/// A device's push address as it registers it (Halkyon's ADR 0054, D7).
abstract class PushRegistration
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PushRegistration._({
    required this.address,
    required this.p256dh,
    required this.auth,
  });

  factory PushRegistration({
    required String address,
    required _idt.ByteData p256dh,
    required _idt.ByteData auth,
  }) = _PushRegistrationImpl;

  factory PushRegistration.fromJson(Map<String, dynamic> jsonSerialization) {
    return PushRegistration(
      address: jsonSerialization['address'] as String,
      p256dh: _isc.ByteDataJsonExtension.fromJson(jsonSerialization['p256dh']),
      auth: _isc.ByteDataJsonExtension.fromJson(jsonSerialization['auth']),
    );
  }

  /// The distributor's https URL.
  String address;

  /// The device's P-256 public key, uncompressed (65 bytes).
  _idt.ByteData p256dh;

  /// The device's authentication secret (16 bytes).
  _idt.ByteData auth;

  /// Returns a shallow copy of this [PushRegistration]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PushRegistration copyWith({
    String? address,
    _idt.ByteData? p256dh,
    _idt.ByteData? auth,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PushRegistration',
      'address': address,
      'p256dh': p256dh.toJson(),
      'auth': auth.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PushRegistration',
      'address': address,
      'p256dh': p256dh.toJson(),
      'auth': auth.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PushRegistrationImpl extends PushRegistration {
  _PushRegistrationImpl({
    required String address,
    required _idt.ByteData p256dh,
    required _idt.ByteData auth,
  }) : super._(
         address: address,
         p256dh: p256dh,
         auth: auth,
       );

  /// Returns a shallow copy of this [PushRegistration]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PushRegistration copyWith({
    String? address,
    _idt.ByteData? p256dh,
    _idt.ByteData? auth,
  }) {
    return PushRegistration(
      address: address ?? this.address,
      p256dh: p256dh ?? this.p256dh.clone(),
      auth: auth ?? this.auth.clone(),
    );
  }
}
