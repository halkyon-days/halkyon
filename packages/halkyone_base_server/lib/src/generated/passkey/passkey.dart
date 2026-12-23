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
import 'package:serverpod/serverpod.dart' as _is;

/// One of the account's passkeys, as its owner sees it.
abstract class Passkey
    implements _is.SerializableModel, _is.ProtocolSerialization {
  Passkey._({
    required this.id,
    this.provider,
    required this.host,
    required this.createdAt,
    this.lastUsedAt,
  });

  factory Passkey({
    required _is.UuidValue id,
    String? provider,
    required String host,
    required DateTime createdAt,
    DateTime? lastUsedAt,
  }) = _PasskeyImpl;

  factory Passkey.fromJson(Map<String, dynamic> jsonSerialization) {
    return Passkey(
      id: _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      provider: jsonSerialization['provider'] as String?,
      host: jsonSerialization['host'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      lastUsedAt: jsonSerialization['lastUsedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['lastUsedAt']),
    );
  }

  _is.UuidValue id;

  /// The password manager that keeps it, where it names a known one.
  String? provider;

  /// The host it signs in on.
  String host;

  DateTime createdAt;

  /// When it last signed in; null until then.
  DateTime? lastUsedAt;

  /// Returns a shallow copy of this [Passkey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Passkey copyWith({
    _is.UuidValue? id,
    String? provider,
    String? host,
    DateTime? createdAt,
    DateTime? lastUsedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.Passkey',
      'id': id.toJson(),
      if (provider != null) 'provider': provider,
      'host': host,
      'createdAt': createdAt.toJson(),
      if (lastUsedAt != null) 'lastUsedAt': lastUsedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.Passkey',
      'id': id.toJson(),
      if (provider != null) 'provider': provider,
      'host': host,
      'createdAt': createdAt.toJson(),
      if (lastUsedAt != null) 'lastUsedAt': lastUsedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PasskeyImpl extends Passkey {
  _PasskeyImpl({
    required _is.UuidValue id,
    String? provider,
    required String host,
    required DateTime createdAt,
    DateTime? lastUsedAt,
  }) : super._(
         id: id,
         provider: provider,
         host: host,
         createdAt: createdAt,
         lastUsedAt: lastUsedAt,
       );

  /// Returns a shallow copy of this [Passkey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Passkey copyWith({
    _is.UuidValue? id,
    Object? provider = _Undefined,
    String? host,
    DateTime? createdAt,
    DateTime? lastUsedAt = const _is.$UndefinedDateTime(),
  }) {
    return Passkey(
      id: id ?? this.id,
      provider: provider is String? ? provider : this.provider,
      host: host ?? this.host,
      createdAt: createdAt ?? this.createdAt,
      lastUsedAt: lastUsedAt is _is.UndefinedSentinel
          ? this.lastUsedAt
          : lastUsedAt,
    );
  }
}
