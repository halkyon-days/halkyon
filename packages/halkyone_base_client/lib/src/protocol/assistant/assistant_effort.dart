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

/// How much an assistant thinks before it answers (Halkyon's ADR 0021,
/// D63), from the least to the most: Anthropic's levels, each provider's
/// own field sent in their place.
enum AssistantEffort implements _isc.SerializableModel {
  low,
  medium,
  high,
  xhigh,
  max;

  static AssistantEffort fromJson(String name) {
    switch (name) {
      case 'low':
        return AssistantEffort.low;
      case 'medium':
        return AssistantEffort.medium;
      case 'high':
        return AssistantEffort.high;
      case 'xhigh':
        return AssistantEffort.xhigh;
      case 'max':
        return AssistantEffort.max;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "AssistantEffort"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
