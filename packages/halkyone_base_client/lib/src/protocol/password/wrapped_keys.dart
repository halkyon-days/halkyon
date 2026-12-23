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

/// An account's private keys sealed under one key (ADR 0017), as
/// halkyone_keys' `WrappedAccountKeys` has them: only a device opens them.
abstract class WrappedKeys
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  WrappedKeys._({
    required this.nonce,
    required this.cipherText,
  });

  factory WrappedKeys({
    required _idt.ByteData nonce,
    required _idt.ByteData cipherText,
  }) = _WrappedKeysImpl;

  factory WrappedKeys.fromJson(Map<String, dynamic> jsonSerialization) {
    return WrappedKeys(
      nonce: _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
      cipherText: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['cipherText'],
      ),
    );
  }

  /// XChaCha20-Poly1305's nonce (24 bytes).
  _idt.ByteData nonce;

  /// The sealed keys with their tag.
  _idt.ByteData cipherText;

  /// Returns a shallow copy of this [WrappedKeys]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  WrappedKeys copyWith({
    _idt.ByteData? nonce,
    _idt.ByteData? cipherText,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.WrappedKeys',
      'nonce': nonce.toJson(),
      'cipherText': cipherText.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.WrappedKeys',
      'nonce': nonce.toJson(),
      'cipherText': cipherText.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _WrappedKeysImpl extends WrappedKeys {
  _WrappedKeysImpl({
    required _idt.ByteData nonce,
    required _idt.ByteData cipherText,
  }) : super._(
         nonce: nonce,
         cipherText: cipherText,
       );

  /// Returns a shallow copy of this [WrappedKeys]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  WrappedKeys copyWith({
    _idt.ByteData? nonce,
    _idt.ByteData? cipherText,
  }) {
    return WrappedKeys(
      nonce: nonce ?? this.nonce.clone(),
      cipherText: cipherText ?? this.cipherText.clone(),
    );
  }
}
