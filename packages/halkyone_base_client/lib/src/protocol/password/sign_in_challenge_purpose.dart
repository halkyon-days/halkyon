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

/// What a sign-in challenge is for.
enum SignInChallengePurpose implements _isc.SerializableModel {
  /// Signing in with the password (SRP).
  password,

  /// Proving the recovery phrase by signing a nonce with the account's key.
  keyProof,

  /// Proving the password while signed in, to change it, set a new phrase
  /// or delete the account: counted per account, never toward the
  /// address's proofs, so strangers' guesses hold no signed-in owner back.
  change;

  static SignInChallengePurpose fromJson(String name) {
    switch (name) {
      case 'password':
        return SignInChallengePurpose.password;
      case 'keyProof':
        return SignInChallengePurpose.keyProof;
      case 'change':
        return SignInChallengePurpose.change;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "SignInChallengePurpose"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
