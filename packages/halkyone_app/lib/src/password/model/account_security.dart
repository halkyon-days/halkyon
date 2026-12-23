import 'package:equatable/equatable.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/account_passkey.dart';

/// What keeps the signed-in person's account (ADR 0017), as the account
/// section shows it.
final class const AccountSecurity({
  /// Whether the instance offers password sign-in.
  required final bool offered,

  /// Whether the person has an email address.
  required final bool hasAddress,

  /// Whether the person has a handle (ADR 0020, D5): a first password takes
  /// one where they have none (D28).
  required final bool hasHandle,

  /// Whether the person has a password.
  required final bool hasPassword,

  /// Whether a second factor works: an authenticator confirmed, and no
  /// reset of them taken effect (as the instance tells it). Where none
  /// does, deleting the account takes a code by mail.
  final bool secondFactorWorks = false,

  /// When a session of the account was last ended for ten wrong proofs in
  /// a row: someone with a session tried the password or its codes. The
  /// owner's warning until dismissed or a new password; null for none.
  final DateTime? sessionEndedAt,

  /// When a reset of the authenticators, and of the account, waiting takes
  /// effect (the full reading's H1): the section shows them, with a way to
  /// call them off; null for none.
  final DateTime? authenticatorResetAt,
  final DateTime? accountResetAt,

  /// Their authenticators, the oldest first; empty without a password.
  final List<AccountAuthenticator> authenticators = const [],

  /// Their passkeys, the latest added first (ADR 0084, D15).
  final List<AccountPasskey> passkeys = const [],

  /// Whether passkeys can be made on this device.
  final bool passkeysHere = false,

  /// Whether the account's keys are on this device (unlocked in the
  /// keyring): changing the password or the recovery phrase needs them.
  required final bool keysHere,
}) with Equatable {
  /// Whether an authenticator was confirmed: the password signs in.
  bool get finished => authenticators.any((each) => each.confirmed);

  @override
  List<Object?> get props => [
    offered,
    hasAddress,
    hasHandle,
    hasPassword,
    secondFactorWorks,
    sessionEndedAt,
    authenticatorResetAt,
    accountResetAt,
    authenticators,
    passkeys,
    passkeysHere,
    keysHere,
  ];
}
