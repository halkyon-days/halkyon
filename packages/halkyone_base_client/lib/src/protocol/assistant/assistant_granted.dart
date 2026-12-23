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

/// An assistant granted to a person, as the operator sees it (Halkyon
/// Halkyon's ADR 0021, point 6).
abstract class AssistantGranted
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantGranted._({
    required this.assistant,
    required this.assistantSet,
    required this.grantedAt,
    this.agreedAt,
  });

  factory AssistantGranted({
    required String assistant,
    required bool assistantSet,
    required DateTime grantedAt,
    DateTime? agreedAt,
  }) = _AssistantGrantedImpl;

  factory AssistantGranted.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantGranted(
      assistant: jsonSerialization['assistant'] as String,
      assistantSet: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['assistantSet'],
      ),
      grantedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['grantedAt'],
      ),
      agreedAt: jsonSerialization['agreedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['agreedAt']),
    );
  }

  /// The assistant's ID.
  String assistant;

  /// Whether the instance still sets that assistant (D44).
  bool assistantSet;

  /// When it was granted.
  DateTime grantedAt;

  /// When the person agreed to the assistant's provider as it is now;
  /// null until they have.
  DateTime? agreedAt;

  /// Returns a shallow copy of this [AssistantGranted]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantGranted copyWith({
    String? assistant,
    bool? assistantSet,
    DateTime? grantedAt,
    DateTime? agreedAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantGranted',
      'assistant': assistant,
      'assistantSet': assistantSet,
      'grantedAt': grantedAt.toJson(),
      if (agreedAt != null) 'agreedAt': agreedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantGranted',
      'assistant': assistant,
      'assistantSet': assistantSet,
      'grantedAt': grantedAt.toJson(),
      if (agreedAt != null) 'agreedAt': agreedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AssistantGrantedImpl extends AssistantGranted {
  _AssistantGrantedImpl({
    required String assistant,
    required bool assistantSet,
    required DateTime grantedAt,
    DateTime? agreedAt,
  }) : super._(
         assistant: assistant,
         assistantSet: assistantSet,
         grantedAt: grantedAt,
         agreedAt: agreedAt,
       );

  /// Returns a shallow copy of this [AssistantGranted]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantGranted copyWith({
    String? assistant,
    bool? assistantSet,
    DateTime? grantedAt,
    DateTime? agreedAt = const _isc.$UndefinedDateTime(),
  }) {
    return AssistantGranted(
      assistant: assistant ?? this.assistant,
      assistantSet: assistantSet ?? this.assistantSet,
      grantedAt: grantedAt ?? this.grantedAt,
      agreedAt: agreedAt is _isc.UndefinedSentinel ? this.agreedAt : agreedAt,
    );
  }
}
