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

/// The server of the instance a passkey answers (ADR 0077, D10): the host
/// the device addressed and the origins its app answers from, which that
/// server tells the register with every call.
abstract class PasskeyRelyingParty
    implements _is.SerializableModel, _is.ProtocolSerialization {
  PasskeyRelyingParty._({
    required this.id,
    required this.name,
    required this.origins,
  });

  factory PasskeyRelyingParty({
    required String id,
    required String name,
    required List<String> origins,
  }) = _PasskeyRelyingPartyImpl;

  factory PasskeyRelyingParty.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasskeyRelyingParty(
      id: jsonSerialization['id'] as String,
      name: jsonSerialization['name'] as String,
      origins: _i4jw3l1y.Protocol().deserialize<List<String>>(
        jsonSerialization['origins'],
      ),
    );
  }

  /// The host, which passkeys are bound to.
  String id;

  /// The app's name, which the device shows.
  String name;

  /// The origins taken: the instance's own, its web app's and its Android
  /// app's.
  List<String> origins;

  /// Returns a shallow copy of this [PasskeyRelyingParty]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PasskeyRelyingParty copyWith({
    String? id,
    String? name,
    List<String>? origins,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasskeyRelyingParty',
      'id': id,
      'name': name,
      'origins': origins.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _PasskeyRelyingPartyImpl extends PasskeyRelyingParty {
  _PasskeyRelyingPartyImpl({
    required String id,
    required String name,
    required List<String> origins,
  }) : super._(
         id: id,
         name: name,
         origins: origins,
       );

  /// Returns a shallow copy of this [PasskeyRelyingParty]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PasskeyRelyingParty copyWith({
    String? id,
    String? name,
    List<String>? origins,
  }) {
    return PasskeyRelyingParty(
      id: id ?? this.id,
      name: name ?? this.name,
      origins: origins ?? this.origins.map((e0) => e0).toList(),
    );
  }
}
