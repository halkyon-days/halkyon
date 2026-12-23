import 'package:equatable/equatable.dart';

/// One of an account's passkeys (ADR 0077; ADR 0084, D15), as the account
/// section shows it.
final class const AccountPasskey({
  required final String id,

  /// The password manager that keeps it; null where it names none known.
  required final String? provider,

  /// The host of the instance's server it signs in on.
  required final String host,
  required final DateTime addedAt,

  /// When it last signed in; null until then.
  final DateTime? lastUsedAt,
}) with Equatable {
  @override
  List<Object?> get props => [id, provider, host, addedAt, lastUsedAt];
}
