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

import '../assistant/assistant_part_kind.dart' as _i3armmew;

/// A part of a turn: one class for every kind, so a turn is a plain list.
abstract class AssistantPart
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantPart._({
    required this.kind,
    this.text,
    this.mediaType,
    this.bytes,
    this.callId,
    this.name,
    this.json,
    this.extra,
    this.isError,
    this.protocol,
  });

  factory AssistantPart({
    required _i3armmew.AssistantPartKind kind,
    String? text,
    String? mediaType,
    _idt.ByteData? bytes,
    String? callId,
    String? name,
    String? json,
    String? extra,
    bool? isError,
    String? protocol,
  }) = _AssistantPartImpl;

  factory AssistantPart.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantPart(
      kind: _i3armmew.AssistantPartKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      text: jsonSerialization['text'] as String?,
      mediaType: jsonSerialization['mediaType'] as String?,
      bytes: jsonSerialization['bytes'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['bytes']),
      callId: jsonSerialization['callId'] as String?,
      name: jsonSerialization['name'] as String?,
      json: jsonSerialization['json'] as String?,
      extra: jsonSerialization['extra'] as String?,
      isError: jsonSerialization['isError'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['isError']),
      protocol: jsonSerialization['protocol'] as String?,
    );
  }

  /// What it is, and so which fields it has.
  _i3armmew.AssistantPartKind kind;

  /// A text's text, or a tool's result.
  String? text;

  /// An image's type (`image/png`).
  String? mediaType;

  /// An image's bytes.
  _idt.ByteData? bytes;

  /// A tool call's ID, or the call a result answers.
  String? callId;

  /// A tool call's tool.
  String? name;

  /// A tool call's input, or a provider's block, as JSON.
  String? json;

  /// What the provider wants back with a text of the model's or a tool
  /// call, as JSON; null for nothing.
  String? extra;

  /// Whether a tool's result says it failed.
  bool? isError;

  /// A provider's block's protocol.
  String? protocol;

  /// Returns a shallow copy of this [AssistantPart]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantPart copyWith({
    _i3armmew.AssistantPartKind? kind,
    String? text,
    String? mediaType,
    _idt.ByteData? bytes,
    String? callId,
    String? name,
    String? json,
    String? extra,
    bool? isError,
    String? protocol,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantPart',
      'kind': kind.toJson(),
      if (text != null) 'text': text,
      if (mediaType != null) 'mediaType': mediaType,
      if (bytes != null) 'bytes': bytes?.toJson(),
      if (callId != null) 'callId': callId,
      if (name != null) 'name': name,
      if (json != null) 'json': json,
      if (extra != null) 'extra': extra,
      if (isError != null) 'isError': isError,
      if (protocol != null) 'protocol': protocol,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantPart',
      'kind': kind.toJson(),
      if (text != null) 'text': text,
      if (mediaType != null) 'mediaType': mediaType,
      if (bytes != null) 'bytes': bytes?.toJson(),
      if (callId != null) 'callId': callId,
      if (name != null) 'name': name,
      if (json != null) 'json': json,
      if (extra != null) 'extra': extra,
      if (isError != null) 'isError': isError,
      if (protocol != null) 'protocol': protocol,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantPartImpl extends AssistantPart {
  _AssistantPartImpl({
    required _i3armmew.AssistantPartKind kind,
    String? text,
    String? mediaType,
    _idt.ByteData? bytes,
    String? callId,
    String? name,
    String? json,
    String? extra,
    bool? isError,
    String? protocol,
  }) : super._(
         kind: kind,
         text: text,
         mediaType: mediaType,
         bytes: bytes,
         callId: callId,
         name: name,
         json: json,
         extra: extra,
         isError: isError,
         protocol: protocol,
       );

  /// Returns a shallow copy of this [AssistantPart]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantPart copyWith({
    _i3armmew.AssistantPartKind? kind,
    Object? text = _Undefined,
    Object? mediaType = _Undefined,
    Object? bytes = _Undefined,
    Object? callId = _Undefined,
    Object? name = _Undefined,
    Object? json = _Undefined,
    Object? extra = _Undefined,
    Object? isError = _Undefined,
    Object? protocol = _Undefined,
  }) {
    return AssistantPart(
      kind: kind ?? this.kind,
      text: text is String? ? text : this.text,
      mediaType: mediaType is String? ? mediaType : this.mediaType,
      bytes: bytes is _idt.ByteData? ? bytes : this.bytes?.clone(),
      callId: callId is String? ? callId : this.callId,
      name: name is String? ? name : this.name,
      json: json is String? ? json : this.json,
      extra: extra is String? ? extra : this.extra,
      isError: isError is bool? ? isError : this.isError,
      protocol: protocol is String? ? protocol : this.protocol,
    );
  }
}
