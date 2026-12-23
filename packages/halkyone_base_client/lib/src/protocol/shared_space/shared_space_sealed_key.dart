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

/// A key a device sealed to a member, as it sends it (ADR 0044, D3), or as
/// the member gets it back: [person] is whom it is sealed to on the way
/// in, and who sealed it on the way out.
abstract class SharedSpaceSealedKey
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SharedSpaceSealedKey._({
    required this.keyId,
    required this.person,
    required this.sealedKey,
  });

  factory SharedSpaceSealedKey({
    required String keyId,
    required _isc.UuidValue person,
    required _idt.ByteData sealedKey,
  }) = _SharedSpaceSealedKeyImpl;

  factory SharedSpaceSealedKey.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceSealedKey(
      keyId: jsonSerialization['keyId'] as String,
      person: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['person']),
      sealedKey: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['sealedKey'],
      ),
    );
  }

  String keyId;

  _isc.UuidValue person;

  /// The sealer's signature, then the sealed box.
  _idt.ByteData sealedKey;

  /// Returns a shallow copy of this [SharedSpaceSealedKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceSealedKey copyWith({
    String? keyId,
    _isc.UuidValue? person,
    _idt.ByteData? sealedKey,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceSealedKey',
      'keyId': keyId,
      'person': person.toJson(),
      'sealedKey': sealedKey.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceSealedKey',
      'keyId': keyId,
      'person': person.toJson(),
      'sealedKey': sealedKey.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _SharedSpaceSealedKeyImpl extends SharedSpaceSealedKey {
  _SharedSpaceSealedKeyImpl({
    required String keyId,
    required _isc.UuidValue person,
    required _idt.ByteData sealedKey,
  }) : super._(
         keyId: keyId,
         person: person,
         sealedKey: sealedKey,
       );

  /// Returns a shallow copy of this [SharedSpaceSealedKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceSealedKey copyWith({
    String? keyId,
    _isc.UuidValue? person,
    _idt.ByteData? sealedKey,
  }) {
    return SharedSpaceSealedKey(
      keyId: keyId ?? this.keyId,
      person: person ?? this.person,
      sealedKey: sealedKey ?? this.sealedKey.clone(),
    );
  }
}
