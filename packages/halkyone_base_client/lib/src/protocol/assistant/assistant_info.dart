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

import '../assistant/assistant_effort.dart' as _i1aa3af9;

/// An assistant as the operator set it (Halkyon's ADR 0021, point
/// 4), without its key: what their screen of grants shows.
abstract class AssistantInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantInfo._({
    required this.id,
    required this.name,
    required this.protocol,
    required this.host,
    required this.model,
    required this.images,
    this.priceInput,
    this.priceOutput,
    this.effort,
    this.maxEffort,
  });

  factory AssistantInfo({
    required String id,
    required String name,
    required String protocol,
    required String host,
    required String model,
    required bool images,
    double? priceInput,
    double? priceOutput,
    _i1aa3af9.AssistantEffort? effort,
    _i1aa3af9.AssistantEffort? maxEffort,
  }) = _AssistantInfoImpl;

  factory AssistantInfo.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantInfo(
      id: jsonSerialization['id'] as String,
      name: jsonSerialization['name'] as String,
      protocol: jsonSerialization['protocol'] as String,
      host: jsonSerialization['host'] as String,
      model: jsonSerialization['model'] as String,
      images: _isc.BoolJsonExtension.fromJson(jsonSerialization['images']),
      priceInput: (jsonSerialization['priceInput'] as num?)?.toDouble(),
      priceOutput: (jsonSerialization['priceOutput'] as num?)?.toDouble(),
      effort: jsonSerialization['effort'] == null
          ? null
          : _i1aa3af9.AssistantEffort.fromJson(
              (jsonSerialization['effort'] as String),
            ),
      maxEffort: jsonSerialization['maxEffort'] == null
          ? null
          : _i1aa3af9.AssistantEffort.fromJson(
              (jsonSerialization['maxEffort'] as String),
            ),
    );
  }

  /// Its ID.
  String id;

  /// The name people see.
  String name;

  /// Its protocol.
  String protocol;

  /// The provider's host.
  String host;

  /// The model.
  String model;

  /// Whether it reads images.
  bool images;

  /// Its price per million input tokens; null where it has none, so it
  /// counts against budgets' tokens alone.
  double? priceInput;

  /// Its price per million output tokens.
  double? priceOutput;

  /// The effort a question takes unless it names one (D63); null: the
  /// model's own.
  _i1aa3af9.AssistantEffort? effort;

  /// The highest effort a question may name; null: none.
  _i1aa3af9.AssistantEffort? maxEffort;

  /// Returns a shallow copy of this [AssistantInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantInfo copyWith({
    String? id,
    String? name,
    String? protocol,
    String? host,
    String? model,
    bool? images,
    double? priceInput,
    double? priceOutput,
    _i1aa3af9.AssistantEffort? effort,
    _i1aa3af9.AssistantEffort? maxEffort,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantInfo',
      'id': id,
      'name': name,
      'protocol': protocol,
      'host': host,
      'model': model,
      'images': images,
      if (priceInput != null) 'priceInput': priceInput,
      if (priceOutput != null) 'priceOutput': priceOutput,
      if (effort != null) 'effort': effort?.toJson(),
      if (maxEffort != null) 'maxEffort': maxEffort?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantInfo',
      'id': id,
      'name': name,
      'protocol': protocol,
      'host': host,
      'model': model,
      'images': images,
      if (priceInput != null) 'priceInput': priceInput,
      if (priceOutput != null) 'priceOutput': priceOutput,
      if (effort != null) 'effort': effort?.toJson(),
      if (maxEffort != null) 'maxEffort': maxEffort?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantInfoImpl extends AssistantInfo {
  _AssistantInfoImpl({
    required String id,
    required String name,
    required String protocol,
    required String host,
    required String model,
    required bool images,
    double? priceInput,
    double? priceOutput,
    _i1aa3af9.AssistantEffort? effort,
    _i1aa3af9.AssistantEffort? maxEffort,
  }) : super._(
         id: id,
         name: name,
         protocol: protocol,
         host: host,
         model: model,
         images: images,
         priceInput: priceInput,
         priceOutput: priceOutput,
         effort: effort,
         maxEffort: maxEffort,
       );

  /// Returns a shallow copy of this [AssistantInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantInfo copyWith({
    String? id,
    String? name,
    String? protocol,
    String? host,
    String? model,
    bool? images,
    Object? priceInput = _Undefined,
    Object? priceOutput = _Undefined,
    Object? effort = _Undefined,
    Object? maxEffort = _Undefined,
  }) {
    return AssistantInfo(
      id: id ?? this.id,
      name: name ?? this.name,
      protocol: protocol ?? this.protocol,
      host: host ?? this.host,
      model: model ?? this.model,
      images: images ?? this.images,
      priceInput: priceInput is double? ? priceInput : this.priceInput,
      priceOutput: priceOutput is double? ? priceOutput : this.priceOutput,
      effort: effort is _i1aa3af9.AssistantEffort? ? effort : this.effort,
      maxEffort: maxEffort is _i1aa3af9.AssistantEffort?
          ? maxEffort
          : this.maxEffort,
    );
  }
}
