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

/// Why something to do with a password, an authenticator or a reset was
/// refused (ADR 0017); nothing changed then.
enum PasswordRefusal implements _isc.SerializableModel {
  /// This instance has no password sign-in (its operator set none of the
  /// keys it needs).
  unavailable,

  /// The address, the password, or the code (a TOTP or a recovery code)
  /// isn't right: one answer for all, so none tells which.
  wrongCredentials,

  /// Too many sign-ins begun for this address or from this network in the
  /// last hour, or too many codes tried for this account.
  tooManyAttempts,

  /// The step began too long ago, or was finished already: begin again.
  challengeExpired,

  /// The password is right, but no authenticator was confirmed yet: sign in
  /// with the password and a code mailed to the address, then set one up.
  setupIncomplete,

  /// What the device sent isn't a password's setup: a verifier, a key, a
  /// salt or costs out of range.
  invalidSetup,

  /// The account has a password already.
  passwordExists,

  /// The address the code proved is another account's.
  addressTaken,

  /// The account has no password yet.
  noPassword,

  /// No such authenticator of the account.
  unknownAuthenticator,

  /// The account's last confirmed authenticator can't go: the second factor
  /// is mandatory.
  lastAuthenticator,

  /// The account has as many authenticators as it may: remove one first.
  tooManyAuthenticators,

  /// The code from the authenticator being set up isn't right.
  wrongCode,

  /// The reset's time hasn't come yet.
  notDue,

  /// No such reset is waiting, or the address isn't the account's.
  noReset,

  /// The device addressed this instance by another name than its own
  /// (`apiServer.publicHost`): what it proves is bound to the name it
  /// addressed, so the operator must configure the name devices use.
  otherInstance,

  /// Too many codes were refused in a row: no code is taken until
  /// `takesEffectAt` (the second reading's M4). Only after a right password.
  codesWait,

  /// Ten proofs in a row from this signed-in session (the password with a
  /// code, `OwnerProof`) were wrong: the session ended (the third reading);
  /// sign in again.
  sessionEnded,

  /// The warning that a session of the account was ended for its wrong
  /// proofs is dismissed only by a session made since (the full reading's
  /// L1: another session of a stolen device would dismiss its only use):
  /// sign in again on this device, or change the password.
  signedInBefore,

  /// The passkey's answer doesn't verify: another instance's, another
  /// origin's, without its person verified, or a passkey this instance
  /// doesn't keep; one answer for all.
  passkeyRefused,

  /// No such passkey of the account.
  unknownPasskey,

  /// The instance keeps this passkey already.
  passkeyExists,

  /// The account has as many passkeys as it may: remove one first.
  tooManyPasskeys;

  static PasswordRefusal fromJson(String name) {
    switch (name) {
      case 'unavailable':
        return PasswordRefusal.unavailable;
      case 'wrongCredentials':
        return PasswordRefusal.wrongCredentials;
      case 'tooManyAttempts':
        return PasswordRefusal.tooManyAttempts;
      case 'challengeExpired':
        return PasswordRefusal.challengeExpired;
      case 'setupIncomplete':
        return PasswordRefusal.setupIncomplete;
      case 'invalidSetup':
        return PasswordRefusal.invalidSetup;
      case 'passwordExists':
        return PasswordRefusal.passwordExists;
      case 'addressTaken':
        return PasswordRefusal.addressTaken;
      case 'noPassword':
        return PasswordRefusal.noPassword;
      case 'unknownAuthenticator':
        return PasswordRefusal.unknownAuthenticator;
      case 'lastAuthenticator':
        return PasswordRefusal.lastAuthenticator;
      case 'tooManyAuthenticators':
        return PasswordRefusal.tooManyAuthenticators;
      case 'wrongCode':
        return PasswordRefusal.wrongCode;
      case 'notDue':
        return PasswordRefusal.notDue;
      case 'noReset':
        return PasswordRefusal.noReset;
      case 'otherInstance':
        return PasswordRefusal.otherInstance;
      case 'codesWait':
        return PasswordRefusal.codesWait;
      case 'sessionEnded':
        return PasswordRefusal.sessionEnded;
      case 'signedInBefore':
        return PasswordRefusal.signedInBefore;
      case 'passkeyRefused':
        return PasswordRefusal.passkeyRefused;
      case 'unknownPasskey':
        return PasswordRefusal.unknownPasskey;
      case 'passkeyExists':
        return PasswordRefusal.passkeyExists;
      case 'tooManyPasskeys':
        return PasswordRefusal.tooManyPasskeys;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "PasswordRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
