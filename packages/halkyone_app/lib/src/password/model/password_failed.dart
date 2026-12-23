import 'package:equatable/equatable.dart';

/// Why something to do with a password, an authenticator, a code by mail or
/// the account's keys failed (ADR 0017), as the widgets put it into words.
enum PasswordProblem() {
  /// The address, the password or the code isn't right: the instance says
  /// one thing for all, so none tells which.
  wrongCredentials,

  /// Too many attempts in the last hour: wait.
  tooManyAttempts,

  /// The password is right, but the account was never finished: a code by
  /// mail signs in, then an authenticator is set up.
  setupIncomplete,

  /// A reset waits: it takes effect at [PasswordFailed.takesEffectAt].
  notDue,

  /// Too many wrong codes in a row: none is taken until
  /// [PasswordFailed.takesEffectAt].
  codesWait,

  /// Ten wrong codes in a row from this device's session: it ended, and the
  /// device signs in again.
  sessionEnded,

  /// The warning that a session was ended is dismissed only by a session
  /// made since: sign in again on this device, or change the password.
  signedInBefore,

  /// No reset waits for the address.
  noReset,

  /// The account has a password already: sign in with it, or reset it.
  passwordExists,

  /// The address is another account's.
  addressTaken,

  /// The account's address, where a code by mail goes, is missing: type
  /// it.
  addressUnknown,

  /// The account has no password yet.
  noPassword,

  /// The authenticator's code isn't right.
  wrongCode,

  /// The last authenticator can't go: the second factor is mandatory.
  lastAuthenticator,

  /// The account has as many authenticators as it may.
  tooManyAuthenticators,

  /// No such authenticator.
  unknownAuthenticator,

  /// What the device made was refused; an app's or instance's mistake.
  invalidSetup,

  /// The step took too long: begin again.
  challengeExpired,

  /// The instance offers no password sign-in.
  unavailable,

  /// What was typed is no email address.
  notAnAddress,

  /// Too many codes by mail for the address or this network in an hour.
  tooManyCodes,

  /// The code by mail isn't right.
  wrongMailCode,

  /// Too many wrong codes by mail: ask for a new one.
  tooManyMailTries,

  /// The code by mail is no longer valid: ask for a new one.
  mailCodeExpired,

  /// The instance couldn't send the mail.
  mailFailed,

  /// The person has another address already.
  otherAddressLinked,

  /// The handle is none a handle can be (its letters, its length), or
  /// missing (ADR 0020, D26 and D28).
  handleInvalid,

  /// The handle is kept back, as a word of the instance's own.
  handleReserved,

  /// Someone has the handle.
  handleTaken,

  /// Too many handles were tried within an hour.
  tooManyHandleChecks,

  /// The words aren't a recovery phrase (a word unknown, or the wrong
  /// number of them, or its checksum off).
  notAPhrase,

  /// The recovery phrase doesn't open this account's keys.
  phraseDoesNotFit,

  /// The password can't be used: empty, or with control characters.
  passwordUnusable,

  /// A new password is shorter than halkyone_keys' `newPasswordMinLength`.
  passwordTooShort,

  /// The instance couldn't prove it knows the password (SRP's M2), or its
  /// keys don't open: nothing it said is trusted.
  instanceUnproven,

  /// The instance named costs for the password no account may have (below
  /// the floor, which would make guessing it cheaper, or beyond what a
  /// device can spare): nothing was derived or sent.
  unsafeCosts,

  /// The account's keys aren't on this device: sign in again here.
  keysMissing,

  /// The instance takes no new accounts (Halkyon's ADR 0021, D19).
  signUpsClosed,

  /// The most new accounts the instance lets wait for the operator's
  /// approval already wait: try again later (D19).
  tooManyWaiting,

  /// The person closed the passkeys' sheet, or chose none.
  passkeyCancelled,

  /// No passkey for the instance on this device or in its password manager.
  passkeyNone,

  /// The password manager gives no PRF output, without which a passkey can't
  /// open the account's keys.
  passkeyNoPrf,

  /// No passkeys on this device: no password manager set up for them.
  passkeysUnsupported,

  /// The passkey's answer doesn't verify, or the instance keeps no such
  /// passkey.
  passkeyRefused,

  /// The instance keeps this passkey already.
  passkeyExists,

  /// The account has as many passkeys as it may.
  tooManyPasskeys,

  /// No such passkey.
  unknownPasskey,

  /// Anything else, such as no connection.
  failed,
}

/// A step of signing in, signing up, a reset or a change failed, as
/// [problem] says; nothing changed.
final class const PasswordFailed(
  final PasswordProblem problem, {

  /// When the reset waiting takes effect, for [PasswordProblem.notDue].
  final DateTime? takesEffectAt,
}) with Equatable implements Exception {
  @override
  List<Object?> get props => [problem, takesEffectAt];

  @override
  String toString() => 'PasswordFailed($problem)';
}
