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

/// What a part of a turn is.
enum AssistantPartKind implements _isc.SerializableModel {
  /// Text ([AssistantPart.text]; in the model's turn, what the provider
  /// wants back with it in [AssistantPart.extra]).
  text,

  /// An image ([AssistantPart.mediaType], [AssistantPart.bytes]).
  image,

  /// A call of a tool ([AssistantPart.callId], [AssistantPart.name], its
  /// input as JSON in [AssistantPart.json], what the provider wants back
  /// with it in [AssistantPart.extra]).
  toolCall,

  /// A tool's result ([AssistantPart.callId], [AssistantPart.text],
  /// [AssistantPart.isError]).
  toolResult,

  /// A block only the provider reads ([AssistantPart.protocol], the block
  /// as JSON in [AssistantPart.json]), sent back to it unchanged.
  providerBlock;

  static AssistantPartKind fromJson(String name) {
    switch (name) {
      case 'text':
        return AssistantPartKind.text;
      case 'image':
        return AssistantPartKind.image;
      case 'toolCall':
        return AssistantPartKind.toolCall;
      case 'toolResult':
        return AssistantPartKind.toolResult;
      case 'providerBlock':
        return AssistantPartKind.providerBlock;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "AssistantPartKind"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
