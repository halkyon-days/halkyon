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
import 'package:halkyone_base_server/src/generated/protocol.dart' as _i4jw3l1y;
import 'package:serverpod/serverpod.dart' as _is;

import '../assistant/assistant_info.dart' as _iuj14wfe;

/// The assistants an instance's operator set (Halkyon's ADR 0021):
/// what they grant from.
abstract class AssistantsSetUp
    implements _is.SerializableModel, _is.ProtocolSerialization {
  AssistantsSetUp._({
    required this.assistants,
    required this.currency,
    required this.ownKeys,
    required this.people,
  });

  factory AssistantsSetUp({
    required List<_iuj14wfe.AssistantInfo> assistants,
    required String currency,
    required bool ownKeys,
    required int people,
  }) = _AssistantsSetUpImpl;

  factory AssistantsSetUp.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantsSetUp(
      assistants: _i4jw3l1y.Protocol()
          .deserialize<List<_iuj14wfe.AssistantInfo>>(
            jsonSerialization['assistants'],
          ),
      currency: jsonSerialization['currency'] as String,
      ownKeys: _is.BoolJsonExtension.fromJson(jsonSerialization['ownKeys']),
      people: jsonSerialization['people'] as int,
    );
  }

  /// Each assistant, in the order set.
  List<_iuj14wfe.AssistantInfo> assistants;

  /// The currency of the prices and costs (ISO 4217).
  String currency;

  /// Whether people may add their own keys.
  bool ownKeys;

  /// How many people have an assistant granted.
  int people;

  /// Returns a shallow copy of this [AssistantsSetUp]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AssistantsSetUp copyWith({
    List<_iuj14wfe.AssistantInfo>? assistants,
    String? currency,
    bool? ownKeys,
    int? people,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantsSetUp',
      'assistants': assistants.toJson(valueToJson: (v) => v.toJson()),
      'currency': currency,
      'ownKeys': ownKeys,
      'people': people,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantsSetUp',
      'assistants': assistants.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
      'currency': currency,
      'ownKeys': ownKeys,
      'people': people,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _AssistantsSetUpImpl extends AssistantsSetUp {
  _AssistantsSetUpImpl({
    required List<_iuj14wfe.AssistantInfo> assistants,
    required String currency,
    required bool ownKeys,
    required int people,
  }) : super._(
         assistants: assistants,
         currency: currency,
         ownKeys: ownKeys,
         people: people,
       );

  /// Returns a shallow copy of this [AssistantsSetUp]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AssistantsSetUp copyWith({
    List<_iuj14wfe.AssistantInfo>? assistants,
    String? currency,
    bool? ownKeys,
    int? people,
  }) {
    return AssistantsSetUp(
      assistants:
          assistants ?? this.assistants.map((e0) => e0.copyWith()).toList(),
      currency: currency ?? this.currency,
      ownKeys: ownKeys ?? this.ownKeys,
      people: people ?? this.people,
    );
  }
}
