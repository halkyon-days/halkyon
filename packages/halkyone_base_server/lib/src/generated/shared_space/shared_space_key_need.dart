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
import 'package:serverpod/serverpod.dart' as _is;

/// A key the caller holds that a member of the space lacks: for the
/// caller's device to seal to them (ADR 0044, D3).
abstract class SharedSpaceKeyNeed
    implements _is.SerializableModel, _is.ProtocolSerialization {
  SharedSpaceKeyNeed._({
    required this.keyId,
    required this.person,
  });

  factory SharedSpaceKeyNeed({
    required String keyId,
    required _is.UuidValue person,
  }) = _SharedSpaceKeyNeedImpl;

  factory SharedSpaceKeyNeed.fromJson(Map<String, dynamic> jsonSerialization) {
    return SharedSpaceKeyNeed(
      keyId: jsonSerialization['keyId'] as String,
      person: _is.UuidValueJsonExtension.fromJson(jsonSerialization['person']),
    );
  }

  String keyId;

  /// The member who lacks it.
  _is.UuidValue person;

  /// Returns a shallow copy of this [SharedSpaceKeyNeed]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SharedSpaceKeyNeed copyWith({
    String? keyId,
    _is.UuidValue? person,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceKeyNeed',
      'keyId': keyId,
      'person': person.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceKeyNeed',
      'keyId': keyId,
      'person': person.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _SharedSpaceKeyNeedImpl extends SharedSpaceKeyNeed {
  _SharedSpaceKeyNeedImpl({
    required String keyId,
    required _is.UuidValue person,
  }) : super._(
         keyId: keyId,
         person: person,
       );

  /// Returns a shallow copy of this [SharedSpaceKeyNeed]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SharedSpaceKeyNeed copyWith({
    String? keyId,
    _is.UuidValue? person,
  }) {
    return SharedSpaceKeyNeed(
      keyId: keyId ?? this.keyId,
      person: person ?? this.person,
    );
  }
}
