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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// A tool the model may call, which the app runs (Halkyon's ADR
/// 0021, point 7).
abstract class AssistantTool
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantTool._({
    required this.name,
    required this.description,
    required this.inputSchema,
  });

  factory AssistantTool({
    required String name,
    required String description,
    required String inputSchema,
  }) = _AssistantToolImpl;

  factory AssistantTool.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantTool(
      name: jsonSerialization['name'] as String,
      description: jsonSerialization['description'] as String,
      inputSchema: jsonSerialization['inputSchema'] as String,
    );
  }

  /// Its name.
  String name;

  /// What it does, for the model.
  String description;

  /// Its input, as a JSON Schema of an object, as JSON.
  String inputSchema;

  /// Returns a shallow copy of this [AssistantTool]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantTool copyWith({
    String? name,
    String? description,
    String? inputSchema,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantTool',
      'name': name,
      'description': description,
      'inputSchema': inputSchema,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantTool',
      'name': name,
      'description': description,
      'inputSchema': inputSchema,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AssistantToolImpl extends AssistantTool {
  _AssistantToolImpl({
    required String name,
    required String description,
    required String inputSchema,
  }) : super._(
         name: name,
         description: description,
         inputSchema: inputSchema,
       );

  /// Returns a shallow copy of this [AssistantTool]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantTool copyWith({
    String? name,
    String? description,
    String? inputSchema,
  }) {
    return AssistantTool(
      name: name ?? this.name,
      description: description ?? this.description,
      inputSchema: inputSchema ?? this.inputSchema,
    );
  }
}
