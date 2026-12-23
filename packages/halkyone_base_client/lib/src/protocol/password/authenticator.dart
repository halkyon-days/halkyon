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

/// One of the account's authenticators, as its owner sees them: never its
/// secret.
abstract class Authenticator
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Authenticator._({
    required this.id,
    required this.name,
    required this.confirmed,
    required this.createdAt,
  });

  factory Authenticator({
    required _isc.UuidValue id,
    required String name,
    required bool confirmed,
    required DateTime createdAt,
  }) = _AuthenticatorImpl;

  factory Authenticator.fromJson(Map<String, dynamic> jsonSerialization) {
    return Authenticator(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      name: jsonSerialization['name'] as String,
      confirmed: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['confirmed'],
      ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  _isc.UuidValue id;

  String name;

  /// Whether a code from it was accepted; one that wasn't counts for nothing.
  bool confirmed;

  DateTime createdAt;

  /// Returns a shallow copy of this [Authenticator]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Authenticator copyWith({
    _isc.UuidValue? id,
    String? name,
    bool? confirmed,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.Authenticator',
      'id': id.toJson(),
      'name': name,
      'confirmed': confirmed,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.Authenticator',
      'id': id.toJson(),
      'name': name,
      'confirmed': confirmed,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AuthenticatorImpl extends Authenticator {
  _AuthenticatorImpl({
    required _isc.UuidValue id,
    required String name,
    required bool confirmed,
    required DateTime createdAt,
  }) : super._(
         id: id,
         name: name,
         confirmed: confirmed,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [Authenticator]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Authenticator copyWith({
    _isc.UuidValue? id,
    String? name,
    bool? confirmed,
    DateTime? createdAt,
  }) {
    return Authenticator(
      id: id ?? this.id,
      name: name ?? this.name,
      confirmed: confirmed ?? this.confirmed,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
