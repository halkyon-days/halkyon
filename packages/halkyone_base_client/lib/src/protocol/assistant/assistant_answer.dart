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

import '../assistant/assistant_message.dart' as _irryv85c;
import '../assistant/assistant_stop.dart' as _is7w56fp;

/// A piece of an assistant's answer, as it streams (Halkyon's ADR
/// 0021, D35): text as the model writes it, then the whole turn.
abstract class AssistantAnswer
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantAnswer._({
    this.delta,
    this.message,
    this.stop,
    this.inputTokens,
    this.outputTokens,
  });

  factory AssistantAnswer({
    String? delta,
    _irryv85c.AssistantMessage? message,
    _is7w56fp.AssistantStop? stop,
    int? inputTokens,
    int? outputTokens,
  }) = _AssistantAnswerImpl;

  factory AssistantAnswer.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantAnswer(
      delta: jsonSerialization['delta'] as String?,
      message: jsonSerialization['message'] == null
          ? null
          : _ic344pde.Protocol().deserialize<_irryv85c.AssistantMessage>(
              jsonSerialization['message'],
            ),
      stop: jsonSerialization['stop'] == null
          ? null
          : _is7w56fp.AssistantStop.fromJson(
              (jsonSerialization['stop'] as String),
            ),
      inputTokens: jsonSerialization['inputTokens'] as int?,
      outputTokens: jsonSerialization['outputTokens'] as int?,
    );
  }

  /// More of the text; null in the last piece.
  String? delta;

  /// The model's whole turn, to be sent back with the next question; only
  /// in the last piece.
  _irryv85c.AssistantMessage? message;

  /// Why it stopped; only in the last piece.
  _is7w56fp.AssistantStop? stop;

  /// The input tokens counted; only in the last piece.
  int? inputTokens;

  /// The output tokens counted; only in the last piece.
  int? outputTokens;

  /// Returns a shallow copy of this [AssistantAnswer]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantAnswer copyWith({
    String? delta,
    _irryv85c.AssistantMessage? message =
        const _UndefinedAssistantAnswer$message(),
    _is7w56fp.AssistantStop? stop,
    int? inputTokens,
    int? outputTokens,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantAnswer',
      if (delta != null) 'delta': delta,
      if (message != null) 'message': message?.toJson(),
      if (stop != null) 'stop': stop?.toJson(),
      if (inputTokens != null) 'inputTokens': inputTokens,
      if (outputTokens != null) 'outputTokens': outputTokens,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantAnswer',
      if (delta != null) 'delta': delta,
      if (message != null) 'message': message?.toJsonForProtocol(),
      if (stop != null) 'stop': stop?.toJson(),
      if (inputTokens != null) 'inputTokens': inputTokens,
      if (outputTokens != null) 'outputTokens': outputTokens,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedAssistantAnswer$message extends _isc.UndefinedSentinel
    implements _irryv85c.AssistantMessage {
  const _UndefinedAssistantAnswer$message();
}

class _AssistantAnswerImpl extends AssistantAnswer {
  _AssistantAnswerImpl({
    String? delta,
    _irryv85c.AssistantMessage? message,
    _is7w56fp.AssistantStop? stop,
    int? inputTokens,
    int? outputTokens,
  }) : super._(
         delta: delta,
         message: message,
         stop: stop,
         inputTokens: inputTokens,
         outputTokens: outputTokens,
       );

  /// Returns a shallow copy of this [AssistantAnswer]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantAnswer copyWith({
    Object? delta = _Undefined,
    _irryv85c.AssistantMessage? message =
        const _UndefinedAssistantAnswer$message(),
    Object? stop = _Undefined,
    Object? inputTokens = _Undefined,
    Object? outputTokens = _Undefined,
  }) {
    return AssistantAnswer(
      delta: delta is String? ? delta : this.delta,
      message: message is _isc.UndefinedSentinel
          ? this.message?.copyWith()
          : message,
      stop: stop is _is7w56fp.AssistantStop? ? stop : this.stop,
      inputTokens: inputTokens is int? ? inputTokens : this.inputTokens,
      outputTokens: outputTokens is int? ? outputTokens : this.outputTokens,
    );
  }
}
