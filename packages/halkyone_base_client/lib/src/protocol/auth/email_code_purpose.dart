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

/// What a code by mail is for (ADR 0017; the re-review's seventh finding):
/// asked for with it, checked wherever the code is used, and named in its
/// mail, so a code asked for one thing does nothing else, and its owner
/// reads what it would do before typing it anywhere.
enum EmailCodePurpose implements _isc.SerializableModel {
  /// Proving an address for a new account, a password set up by someone
  /// signed in, or an account with that address and no password yet.
  signUp,

  /// Signing in, with the password, to an account whose setup never
  /// finished (no authenticator confirmed yet).
  finishSetup,

  /// Asking, with the password, for the reset of a lost authenticator.
  authenticatorReset,

  /// Asking for, or carrying out, the reset of the whole account: new keys.
  accountReset,

  /// Deleting an account whose setup never finished, with the password.
  deletion,

  /// Proving, signed in, the account's own address to give it its first
  /// password (the fourth reading: a session alone sets none).
  firstPassword,

  /// Proving the address a space's invitation was mailed to, to join it
  /// (Halkyon's ADR 0044, D37).
  joinSpace;

  static EmailCodePurpose fromJson(String name) {
    switch (name) {
      case 'signUp':
        return EmailCodePurpose.signUp;
      case 'finishSetup':
        return EmailCodePurpose.finishSetup;
      case 'authenticatorReset':
        return EmailCodePurpose.authenticatorReset;
      case 'accountReset':
        return EmailCodePurpose.accountReset;
      case 'deletion':
        return EmailCodePurpose.deletion;
      case 'firstPassword':
        return EmailCodePurpose.firstPassword;
      case 'joinSpace':
        return EmailCodePurpose.joinSpace;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "EmailCodePurpose"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
