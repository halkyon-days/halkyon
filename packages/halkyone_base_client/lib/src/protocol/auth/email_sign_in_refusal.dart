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

/// Why mailing a code, accepting it, or signing in with an email address
/// was refused.
enum EmailSignInRefusal implements _isc.SerializableModel {
  /// This instance has no email sign-in (no emailSignInPepper in its
  /// passwords, or no way to send mail).
  unavailable,

  /// What was typed isn't an email address.
  notAnAddress,

  /// Too many codes asked for, for this address or from this network, in
  /// the last hour.
  tooManyCodes,

  /// The code is wrong.
  wrongCode,

  /// The code was typed wrong too often; a new one is needed.
  tooManyTries,

  /// The code is no longer valid: past its time, used, or replaced by a
  /// newer one.
  codeExpired,

  /// The person already signs in with another address.
  otherAddressLinked,

  /// The mail couldn't be sent; nothing was kept of the request.
  mailFailed,

  /// The account signs in with its password and an authenticator (ADR
  /// 0017): a code by mail no longer signs into it. No longer refused for
  /// since codes sign nobody in; kept, as older apps know it by name.
  usePassword;

  static EmailSignInRefusal fromJson(String name) {
    switch (name) {
      case 'unavailable':
        return EmailSignInRefusal.unavailable;
      case 'notAnAddress':
        return EmailSignInRefusal.notAnAddress;
      case 'tooManyCodes':
        return EmailSignInRefusal.tooManyCodes;
      case 'wrongCode':
        return EmailSignInRefusal.wrongCode;
      case 'tooManyTries':
        return EmailSignInRefusal.tooManyTries;
      case 'codeExpired':
        return EmailSignInRefusal.codeExpired;
      case 'otherAddressLinked':
        return EmailSignInRefusal.otherAddressLinked;
      case 'mailFailed':
        return EmailSignInRefusal.mailFailed;
      case 'usePassword':
        return EmailSignInRefusal.usePassword;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "EmailSignInRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
