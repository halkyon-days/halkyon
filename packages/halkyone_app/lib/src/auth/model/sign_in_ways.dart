import 'package:equatable/equatable.dart';

/// How a person signs in, besides the sessions of their devices: with an
/// email address, or not yet.
final class const SignInWays({required final bool email}) with Equatable {
  /// No way, as long as nothing was read.
  static const none = SignInWays(email: false);

  @override
  List<Object?> get props => [email];
}
