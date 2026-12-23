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

/// An assistant granted to the person who asks (Halkyon's ADR 0021,
/// point 6 and D27): what it is, what goes where, and how much it thinks.
abstract class AssistantOffer
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantOffer._({
    required this.id,
    required this.name,
    required this.protocol,
    required this.host,
    required this.model,
    required this.images,
    this.agreedAt,
    this.effort,
    required this.efforts,
    this.strength,
  });

  factory AssistantOffer({
    required String id,
    required String name,
    required String protocol,
    required String host,
    required String model,
    required bool images,
    DateTime? agreedAt,
    _i1aa3af9.AssistantEffort? effort,
    required List<_i1aa3af9.AssistantEffort> efforts,
    int? strength,
  }) = _AssistantOfferImpl;

  factory AssistantOffer.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantOffer(
      id: jsonSerialization['id'] as String,
      name: jsonSerialization['name'] as String,
      protocol: jsonSerialization['protocol'] as String,
      host: jsonSerialization['host'] as String,
      model: jsonSerialization['model'] as String,
      images: _isc.BoolJsonExtension.fromJson(jsonSerialization['images']),
      agreedAt: jsonSerialization['agreedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['agreedAt']),
      effort: jsonSerialization['effort'] == null
          ? null
          : _i1aa3af9.AssistantEffort.fromJson(
              (jsonSerialization['effort'] as String),
            ),
      efforts: _ic344pde.Protocol()
          .deserialize<List<_i1aa3af9.AssistantEffort>>(
            jsonSerialization['efforts'],
          ),
      strength: jsonSerialization['strength'] as int?,
    );
  }

  /// Its ID, which a question names.
  String id;

  /// The name people see.
  String name;

  /// Its protocol (`anthropic`, `openai`, `openai-responses`).
  String protocol;

  /// The provider's host, where what is asked goes (`api.anthropic.com`).
  String host;

  /// The model.
  String model;

  /// Whether it reads images (D12).
  bool images;

  /// When the person agreed; null until they have, or since it moved to
  /// another provider: then they are asked first (D40).
  DateTime? agreedAt;

  /// The effort a question takes unless it names one (D63); null: the
  /// model's own.
  _i1aa3af9.AssistantEffort? effort;

  /// The efforts a question may name, from the least; empty: none.
  List<_i1aa3af9.AssistantEffort> efforts;

  /// How strong it is beside the others, 1 to 3, shown as bars (D71): the
  /// operator's tier, else its price's place; null: neither tells.
  int? strength;

  /// Returns a shallow copy of this [AssistantOffer]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantOffer copyWith({
    String? id,
    String? name,
    String? protocol,
    String? host,
    String? model,
    bool? images,
    DateTime? agreedAt = const _isc.$UndefinedDateTime(),
    _i1aa3af9.AssistantEffort? effort,
    List<_i1aa3af9.AssistantEffort>? efforts,
    int? strength,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantOffer',
      'id': id,
      'name': name,
      'protocol': protocol,
      'host': host,
      'model': model,
      'images': images,
      if (agreedAt != null) 'agreedAt': agreedAt?.toJson(),
      if (effort != null) 'effort': effort?.toJson(),
      'efforts': efforts.toJson(valueToJson: (v) => v.toJson()),
      if (strength != null) 'strength': strength,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantOffer',
      'id': id,
      'name': name,
      'protocol': protocol,
      'host': host,
      'model': model,
      'images': images,
      if (agreedAt != null) 'agreedAt': agreedAt?.toJson(),
      if (effort != null) 'effort': effort?.toJson(),
      'efforts': efforts.toJson(valueToJson: (v) => v.toJson()),
      if (strength != null) 'strength': strength,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantOfferImpl extends AssistantOffer {
  _AssistantOfferImpl({
    required String id,
    required String name,
    required String protocol,
    required String host,
    required String model,
    required bool images,
    DateTime? agreedAt,
    _i1aa3af9.AssistantEffort? effort,
    required List<_i1aa3af9.AssistantEffort> efforts,
    int? strength,
  }) : super._(
         id: id,
         name: name,
         protocol: protocol,
         host: host,
         model: model,
         images: images,
         agreedAt: agreedAt,
         effort: effort,
         efforts: efforts,
         strength: strength,
       );

  /// Returns a shallow copy of this [AssistantOffer]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantOffer copyWith({
    String? id,
    String? name,
    String? protocol,
    String? host,
    String? model,
    bool? images,
    DateTime? agreedAt = const _isc.$UndefinedDateTime(),
    Object? effort = _Undefined,
    List<_i1aa3af9.AssistantEffort>? efforts,
    Object? strength = _Undefined,
  }) {
    return AssistantOffer(
      id: id ?? this.id,
      name: name ?? this.name,
      protocol: protocol ?? this.protocol,
      host: host ?? this.host,
      model: model ?? this.model,
      images: images ?? this.images,
      agreedAt: agreedAt is _isc.UndefinedSentinel ? this.agreedAt : agreedAt,
      effort: effort is _i1aa3af9.AssistantEffort? ? effort : this.effort,
      efforts: efforts ?? this.efforts.map((e0) => e0).toList(),
      strength: strength is int? ? strength : this.strength,
    );
  }
}
