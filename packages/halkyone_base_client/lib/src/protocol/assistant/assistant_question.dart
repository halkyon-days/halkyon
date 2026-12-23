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

import '../assistant/assistant_effort.dart' as _i1aa3af9;
import '../assistant/assistant_message.dart' as _irryv85c;
import '../assistant/assistant_tool.dart' as _ienotap4;

/// What the app asks an operator's assistant (Halkyon's ADR 0021,
/// point 7): the whole conversation each time, as the instance keeps none.
abstract class AssistantQuestion
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantQuestion._({
    required this.assistant,
    required this.system,
    required this.messages,
    required this.tools,
    required this.maxOutputTokens,
    this.effort,
  });

  factory AssistantQuestion({
    required String assistant,
    required String system,
    required List<_irryv85c.AssistantMessage> messages,
    required List<_ienotap4.AssistantTool> tools,
    required int maxOutputTokens,
    _i1aa3af9.AssistantEffort? effort,
  }) = _AssistantQuestionImpl;

  factory AssistantQuestion.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantQuestion(
      assistant: jsonSerialization['assistant'] as String,
      system: jsonSerialization['system'] as String,
      messages: _ic344pde.Protocol()
          .deserialize<List<_irryv85c.AssistantMessage>>(
            jsonSerialization['messages'],
          ),
      tools: _ic344pde.Protocol().deserialize<List<_ienotap4.AssistantTool>>(
        jsonSerialization['tools'],
      ),
      maxOutputTokens: jsonSerialization['maxOutputTokens'] as int,
      effort: jsonSerialization['effort'] == null
          ? null
          : _i1aa3af9.AssistantEffort.fromJson(
              (jsonSerialization['effort'] as String),
            ),
    );
  }

  /// The assistant's ID.
  String assistant;

  /// What the model is told first; empty for nothing.
  String system;

  /// The conversation, ending with the person's turn.
  List<_irryv85c.AssistantMessage> messages;

  /// The tools it may call.
  List<_ienotap4.AssistantTool> tools;

  /// The ceiling on the answer's tokens, the effort's at most
  /// (`LlmEffort.outputCeiling`).
  int maxOutputTokens;

  /// How much the assistant thinks first, among those it offers
  /// (`AssistantOffer.efforts`, D63); null: the operator's default for it.
  _i1aa3af9.AssistantEffort? effort;

  /// Returns a shallow copy of this [AssistantQuestion]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantQuestion copyWith({
    String? assistant,
    String? system,
    List<_irryv85c.AssistantMessage>? messages,
    List<_ienotap4.AssistantTool>? tools,
    int? maxOutputTokens,
    _i1aa3af9.AssistantEffort? effort,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantQuestion',
      'assistant': assistant,
      'system': system,
      'messages': messages.toJson(valueToJson: (v) => v.toJson()),
      'tools': tools.toJson(valueToJson: (v) => v.toJson()),
      'maxOutputTokens': maxOutputTokens,
      if (effort != null) 'effort': effort?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantQuestion',
      'assistant': assistant,
      'system': system,
      'messages': messages.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'tools': tools.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'maxOutputTokens': maxOutputTokens,
      if (effort != null) 'effort': effort?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantQuestionImpl extends AssistantQuestion {
  _AssistantQuestionImpl({
    required String assistant,
    required String system,
    required List<_irryv85c.AssistantMessage> messages,
    required List<_ienotap4.AssistantTool> tools,
    required int maxOutputTokens,
    _i1aa3af9.AssistantEffort? effort,
  }) : super._(
         assistant: assistant,
         system: system,
         messages: messages,
         tools: tools,
         maxOutputTokens: maxOutputTokens,
         effort: effort,
       );

  /// Returns a shallow copy of this [AssistantQuestion]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantQuestion copyWith({
    String? assistant,
    String? system,
    List<_irryv85c.AssistantMessage>? messages,
    List<_ienotap4.AssistantTool>? tools,
    int? maxOutputTokens,
    Object? effort = _Undefined,
  }) {
    return AssistantQuestion(
      assistant: assistant ?? this.assistant,
      system: system ?? this.system,
      messages: messages ?? this.messages.map((e0) => e0.copyWith()).toList(),
      tools: tools ?? this.tools.map((e0) => e0.copyWith()).toList(),
      maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
      effort: effort is _i1aa3af9.AssistantEffort? ? effort : this.effort,
    );
  }
}
