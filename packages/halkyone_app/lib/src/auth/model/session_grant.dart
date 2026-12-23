import 'package:equatable/equatable.dart';

/// A session an instance granted a person, not yet the device's: a sign-in
/// or sign-up kept back while an authenticator is set up with it, then put
/// in place of the device's session (`AuthGateway.useSession`). Opaque to
/// all but the gateway that made it.
final class const SessionGrant(
  /// Whose it is (their `AuthUser` id).
  final String authUserId,

  /// The session itself, as the gateway that made it keeps it.
  final Object session,
) with Equatable {
  @override
  List<Object?> get props => [authUserId, session];

  @override
  String toString() => 'SessionGrant($authUserId)';
}
