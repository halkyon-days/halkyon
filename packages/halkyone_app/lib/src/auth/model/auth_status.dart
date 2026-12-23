import 'package:equatable/equatable.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';

/// Who is signed in on this device, or waits to be.
sealed class const AuthStatus() with Equatable;

/// Nobody is signed in.
final class const SignedOut() extends AuthStatus {
  @override
  List<Object?> get props => const [];
}

/// A person is signed in.
final class const SignedIn({
  /// The person, i.e. the server's `AuthUser` id.
  required final String authUserId,

  /// Whether the person has an identity, a way in. Every account has one
  /// (ADR 0020, D4): a session without it is an anonymous account's, left
  /// from before they went, which the app ends at its start (D25).
  required final bool isIdentified,
}) extends AuthStatus {
  @override
  List<Object?> get props => [authUserId, isIdentified];
}

/// Nobody is signed in: an account signed in or up to here waits for the
/// instance's operator (Halkyon's ADR 0021, D31), with a pass in
/// place of a session.
final class const Waiting(final AccountWait wait) extends AuthStatus {
  @override
  List<Object?> get props => [wait];
}
