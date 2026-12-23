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
import 'package:halkyone_base_client/src/protocol/protocol.dart' as _ic344pde;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../assistant/assistant_part.dart' as _ijm4wwsu;
import '../assistant/assistant_role.dart' as _i5olt3ik;

/// A turn of a conversation with an assistant.
abstract class AssistantMessage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantMessage._({
    required this.role,
    required this.parts,
  });

  factory AssistantMessage({
    required _i5olt3ik.AssistantRole role,
    required List<_ijm4wwsu.AssistantPart> parts,
  }) = _AssistantMessageImpl;

  factory AssistantMessage.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantMessage(
      role: _i5olt3ik.AssistantRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      parts: _ic344pde.Protocol().deserialize<List<_ijm4wwsu.AssistantPart>>(
        jsonSerialization['parts'],
      ),
    );
  }

  /// Who said it.
  _i5olt3ik.AssistantRole role;

  /// What it holds, in order.
  List<_ijm4wwsu.AssistantPart> parts;

  /// Returns a shallow copy of this [AssistantMessage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantMessage copyWith({
    _i5olt3ik.AssistantRole? role,
    List<_ijm4wwsu.AssistantPart>? parts,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantMessage',
      'role': role.toJson(),
      'parts': parts.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantMessage',
      'role': role.toJson(),
      'parts': parts.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AssistantMessageImpl extends AssistantMessage {
  _AssistantMessageImpl({
    required _i5olt3ik.AssistantRole role,
    required List<_ijm4wwsu.AssistantPart> parts,
  }) : super._(
         role: role,
         parts: parts,
       );

  /// Returns a shallow copy of this [AssistantMessage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantMessage copyWith({
    _i5olt3ik.AssistantRole? role,
    List<_ijm4wwsu.AssistantPart>? parts,
  }) {
    return AssistantMessage(
      role: role ?? this.role,
      parts: parts ?? this.parts.map((e0) => e0.copyWith()).toList(),
    );
  }
}
