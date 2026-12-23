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

/// An agent as its owner's Profile lists it (Halkyon's ADR 0044, D45).
abstract class AgentInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AgentInfo._({
    required this.id,
    required this.name,
    required this.handle,
    required this.createdAt,
    this.lastUsedAt,
    required this.hasToken,
    required this.hasKeys,
  });

  factory AgentInfo({
    required _isc.UuidValue id,
    required String name,
    required String handle,
    required DateTime createdAt,
    DateTime? lastUsedAt,
    required bool hasToken,
    required bool hasKeys,
  }) = _AgentInfoImpl;

  factory AgentInfo.fromJson(Map<String, dynamic> jsonSerialization) {
    return AgentInfo(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      name: jsonSerialization['name'] as String,
      handle: jsonSerialization['handle'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      lastUsedAt: jsonSerialization['lastUsedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['lastUsedAt'],
            ),
      hasToken: _isc.BoolJsonExtension.fromJson(jsonSerialization['hasToken']),
      hasKeys: _isc.BoolJsonExtension.fromJson(jsonSerialization['hasKeys']),
    );
  }

  /// The agent's account.
  _isc.UuidValue id;

  String name;

  String handle;

  DateTime createdAt;

  /// When it last signed in with its token; null while never.
  DateTime? lastUsedAt;

  /// Whether it has a token: revoked, it has none until a new one is made.
  bool hasToken;

  /// Whether it set its public keys.
  bool hasKeys;

  /// Returns a shallow copy of this [AgentInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AgentInfo copyWith({
    _isc.UuidValue? id,
    String? name,
    String? handle,
    DateTime? createdAt,
    DateTime? lastUsedAt = const _isc.$UndefinedDateTime(),
    bool? hasToken,
    bool? hasKeys,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AgentInfo',
      'id': id.toJson(),
      'name': name,
      'handle': handle,
      'createdAt': createdAt.toJson(),
      if (lastUsedAt != null) 'lastUsedAt': lastUsedAt?.toJson(),
      'hasToken': hasToken,
      'hasKeys': hasKeys,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AgentInfo',
      'id': id.toJson(),
      'name': name,
      'handle': handle,
      'createdAt': createdAt.toJson(),
      if (lastUsedAt != null) 'lastUsedAt': lastUsedAt?.toJson(),
      'hasToken': hasToken,
      'hasKeys': hasKeys,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AgentInfoImpl extends AgentInfo {
  _AgentInfoImpl({
    required _isc.UuidValue id,
    required String name,
    required String handle,
    required DateTime createdAt,
    DateTime? lastUsedAt,
    required bool hasToken,
    required bool hasKeys,
  }) : super._(
         id: id,
         name: name,
         handle: handle,
         createdAt: createdAt,
         lastUsedAt: lastUsedAt,
         hasToken: hasToken,
         hasKeys: hasKeys,
       );

  /// Returns a shallow copy of this [AgentInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AgentInfo copyWith({
    _isc.UuidValue? id,
    String? name,
    String? handle,
    DateTime? createdAt,
    DateTime? lastUsedAt = const _isc.$UndefinedDateTime(),
    bool? hasToken,
    bool? hasKeys,
  }) {
    return AgentInfo(
      id: id ?? this.id,
      name: name ?? this.name,
      handle: handle ?? this.handle,
      createdAt: createdAt ?? this.createdAt,
      lastUsedAt: lastUsedAt is _isc.UndefinedSentinel
          ? this.lastUsedAt
          : lastUsedAt,
      hasToken: hasToken ?? this.hasToken,
      hasKeys: hasKeys ?? this.hasKeys,
    );
  }
}
