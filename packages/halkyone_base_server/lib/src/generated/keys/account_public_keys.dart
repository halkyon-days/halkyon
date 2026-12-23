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

/// An account's public keys as the register keeps them (ADR 0017): X25519's,
/// which data keys are sealed to, and Ed25519's, which its signatures check
/// against. What others seal shared keys to and check them by (Halkyon's ADR
/// 0044, D3 and D18).
abstract class AccountPublicKeys
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AccountPublicKeys._({
    required this.encryption,
    required this.signing,
  });

  factory AccountPublicKeys({
    required _idt.ByteData encryption,
    required _idt.ByteData signing,
  }) = _AccountPublicKeysImpl;

  factory AccountPublicKeys.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountPublicKeys(
      encryption: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['encryption'],
      ),
      signing: _is.ByteDataJsonExtension.fromJson(jsonSerialization['signing']),
    );
  }

  _idt.ByteData encryption;

  _idt.ByteData signing;

  /// Returns a shallow copy of this [AccountPublicKeys]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AccountPublicKeys copyWith({
    _idt.ByteData? encryption,
    _idt.ByteData? signing,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AccountPublicKeys',
      'encryption': encryption.toJson(),
      'signing': signing.toJson(),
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

class _AccountPublicKeysImpl extends AccountPublicKeys {
  _AccountPublicKeysImpl({
    required _idt.ByteData encryption,
    required _idt.ByteData signing,
  }) : super._(
         encryption: encryption,
         signing: signing,
       );

  /// Returns a shallow copy of this [AccountPublicKeys]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AccountPublicKeys copyWith({
    _idt.ByteData? encryption,
    _idt.ByteData? signing,
  }) {
    return AccountPublicKeys(
      encryption: encryption ?? this.encryption.clone(),
      signing: signing ?? this.signing.clone(),
    );
  }
}
