import 'package:equatable/equatable.dart';

/// One of an account's authenticators (ADR 0017): an app making TOTP codes,
/// named by the person, counting once a code from it was accepted.
final class const AccountAuthenticator({
  required final String id,
  required final String name,
  required final bool confirmed,
  required final DateTime addedAt,
}) with Equatable {
  @override
  List<Object?> get props => [id, name, confirmed, addedAt];
}

/// A new authenticator to set up: its id, and the `otpauth://` URI the
/// authenticator app reads (as a QR code, or opened on a phone), shown once.
final class const AuthenticatorSetup({
  required final String id,
  required final String uri,
}) with Equatable {
  /// Whether [uri] is what an authenticator app opens (`otpauth:`): only
  /// then is it shown as a QR code or handed to the system to open, as the
  /// instance could send any address (a web page, an intent).
  bool get isAuthenticatorUri =>
      Uri.tryParse(uri)?.isScheme('otpauth') ?? false;

  /// The secret the URI holds, Base32, as copied.
  String get rawSecret => Uri.tryParse(uri)?.queryParameters['secret'] ?? '';

  /// The secret the URI holds, Base32, in groups of four to type by hand.
  String get secret {
    final raw = rawSecret;
    return [
      for (var i = 0; i < raw.length; i += 4)
        raw.substring(i, i + 4 > raw.length ? raw.length : i + 4),
    ].join(' ');
  }

  @override
  List<Object?> get props => [id, uri];

  // Never the URI, which holds the secret (Equatable's own text lists every
  // field, which a debug build's bloc observer logs).
  @override
  String toString() => 'AuthenticatorSetup($id)';
}
