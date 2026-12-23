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

/// Which way codes reach an account's second factor without a session
/// (ADR 0017; the full reading's M3): after the password proved right, or
/// after the recovery phrase did. Each counts its own refused codes, so
/// whoever knows the password and makes codes wait never holds back the
/// phrase's owner from their reset.
enum SecondFactorPath implements _isc.SerializableModel {
  /// A sign-in, or a reset of the authenticators asked with the password.
  password,

  /// A new password set with the recovery phrase.
  phrase;

  static SecondFactorPath fromJson(String name) {
    switch (name) {
      case 'password':
        return SecondFactorPath.password;
      case 'phrase':
        return SecondFactorPath.phrase;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "SecondFactorPath"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
