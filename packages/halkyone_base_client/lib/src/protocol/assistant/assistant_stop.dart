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

/// Why the model stopped.
enum AssistantStop implements _isc.SerializableModel {
  /// It finished its answer.
  end,

  /// It reached the ceiling on tokens, or the model's context.
  maxTokens,

  /// It calls tools, whose results the app sends in the next question.
  toolCalls,

  /// It declined, or the provider's filter stopped it.
  refused,

  /// Something else.
  other;

  static AssistantStop fromJson(String name) {
    switch (name) {
      case 'end':
        return AssistantStop.end;
      case 'maxTokens':
        return AssistantStop.maxTokens;
      case 'toolCalls':
        return AssistantStop.toolCalls;
      case 'refused':
        return AssistantStop.refused;
      case 'other':
        return AssistantStop.other;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "AssistantStop"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
