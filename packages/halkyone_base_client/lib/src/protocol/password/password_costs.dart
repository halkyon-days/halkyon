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

/// Argon2id's costs for an account's password (ADR 0017), as halkyone_keys'
/// `PasswordKdf` names them: the device refuses costs below its floor.
abstract class PasswordCosts
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PasswordCosts._({
    required this.algorithm,
    required this.opsLimit,
    required this.memLimit,
  });

  factory PasswordCosts({
    required String algorithm,
    required int opsLimit,
    required int memLimit,
  }) = _PasswordCostsImpl;

  factory PasswordCosts.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasswordCosts(
      algorithm: jsonSerialization['algorithm'] as String,
      opsLimit: jsonSerialization['opsLimit'] as int,
      memLimit: jsonSerialization['memLimit'] as int,
    );
  }

  /// libsodium's name for the algorithm: `argon2id13`.
  String algorithm;

  /// Passes.
  int opsLimit;

  /// Memory, in bytes.
  int memLimit;

  /// Returns a shallow copy of this [PasswordCosts]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PasswordCosts copyWith({
    String? algorithm,
    int? opsLimit,
    int? memLimit,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasswordCosts',
      'algorithm': algorithm,
      'opsLimit': opsLimit,
      'memLimit': memLimit,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PasswordCosts',
      'algorithm': algorithm,
      'opsLimit': opsLimit,
      'memLimit': memLimit,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PasswordCostsImpl extends PasswordCosts {
  _PasswordCostsImpl({
    required String algorithm,
    required int opsLimit,
    required int memLimit,
  }) : super._(
         algorithm: algorithm,
         opsLimit: opsLimit,
         memLimit: memLimit,
       );

  /// Returns a shallow copy of this [PasswordCosts]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PasswordCosts copyWith({
    String? algorithm,
    int? opsLimit,
    int? memLimit,
  }) {
    return PasswordCosts(
      algorithm: algorithm ?? this.algorithm,
      opsLimit: opsLimit ?? this.opsLimit,
      memLimit: memLimit ?? this.memLimit,
    );
  }
}
