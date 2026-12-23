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

/// A member's public keys, as the register keeps them, which a device pins
/// the first time it sees them and seals keys to (ADR 0044, D3 and D18).
/// Named by the member's account ID, as the space's synced rows name their
/// authors: a device pins keys per person, across every space it shares
/// with them.
abstract class SharedSpaceMemberKeys
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SharedSpaceMemberKeys._({
    required this.person,
    this.member,
    this.handle,
    required this.encryption,
    required this.signing,
  });

  factory SharedSpaceMemberKeys({
    required _isc.UuidValue person,
    _isc.UuidValue? member,
    String? handle,
    required _idt.ByteData encryption,
    required _idt.ByteData signing,
  }) = _SharedSpaceMemberKeysImpl;

  factory SharedSpaceMemberKeys.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceMemberKeys(
      person: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['person']),
      member: jsonSerialization['member'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['member']),
      handle: jsonSerialization['handle'] as String?,
      encryption: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['encryption'],
      ),
      signing: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['signing'],
      ),
    );
  }

  _isc.UuidValue person;

  /// Their membership, as the members list names them (Myrmex's ADR 0052,
  /// D8: a comment's writer's face); null from an instance before it.
  _isc.UuidValue? member;

  /// Their handle; null without a public profile.
  String? handle;

  /// X25519's, which keys are sealed to.
  _idt.ByteData encryption;

  /// Ed25519's, which their signatures check against.
  _idt.ByteData signing;

  /// Returns a shallow copy of this [SharedSpaceMemberKeys]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceMemberKeys copyWith({
    _isc.UuidValue? person,
    _isc.UuidValue? member = const _isc.$UndefinedUuidValue(),
    String? handle,
    _idt.ByteData? encryption,
    _idt.ByteData? signing,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceMemberKeys',
      'person': person.toJson(),
      if (member != null) 'member': member?.toJson(),
      if (handle != null) 'handle': handle,
      'encryption': encryption.toJson(),
      'signing': signing.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceMemberKeys',
      'person': person.toJson(),
      if (member != null) 'member': member?.toJson(),
      if (handle != null) 'handle': handle,
      'encryption': encryption.toJson(),
      'signing': signing.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SharedSpaceMemberKeysImpl extends SharedSpaceMemberKeys {
  _SharedSpaceMemberKeysImpl({
    required _isc.UuidValue person,
    _isc.UuidValue? member,
    String? handle,
    required _idt.ByteData encryption,
    required _idt.ByteData signing,
  }) : super._(
         person: person,
         member: member,
         handle: handle,
         encryption: encryption,
         signing: signing,
       );

  /// Returns a shallow copy of this [SharedSpaceMemberKeys]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceMemberKeys copyWith({
    _isc.UuidValue? person,
    _isc.UuidValue? member = const _isc.$UndefinedUuidValue(),
    Object? handle = _Undefined,
    _idt.ByteData? encryption,
    _idt.ByteData? signing,
  }) {
    return SharedSpaceMemberKeys(
      person: person ?? this.person,
      member: member is _isc.UndefinedSentinel ? this.member : member,
      handle: handle is String? ? handle : this.handle,
      encryption: encryption ?? this.encryption.clone(),
      signing: signing ?? this.signing.clone(),
    );
  }
}
