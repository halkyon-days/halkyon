import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// An account's key pairs, their private halves unlocked (ADR 0017): what
/// the device keeps in the system's keyring while the person is signed in,
/// and what wraps them anew under a new password or recovery phrase.
final class const UnlockedAccountKeys({
  /// X25519's public key, which data keys are sealed to.
  required final Uint8List encryptionPublicKey,

  /// X25519's secret key (32 bytes).
  required final Uint8List encryptionSecretKey,

  /// Ed25519's public key, which the account's signatures check against.
  required final Uint8List signingPublicKey,

  /// Ed25519's secret key, libsodium's 64 bytes (the seed and the public
  /// key).
  required final Uint8List signingSecretKey,
}) with Equatable {
  /// As [toJson] wrote them; a [FormatException] otherwise.
  factory fromJson(Map<String, Object?> json) => switch (json) {
    {
      'encryptionPublicKey': final String encryptionPublicKey,
      'encryptionSecretKey': final String encryptionSecretKey,
      'signingPublicKey': final String signingPublicKey,
      'signingSecretKey': final String signingSecretKey,
    } =>
      UnlockedAccountKeys(
        encryptionPublicKey: base64Decode(encryptionPublicKey),
        encryptionSecretKey: base64Decode(encryptionSecretKey),
        signingPublicKey: base64Decode(signingPublicKey),
        signingSecretKey: base64Decode(signingSecretKey),
      ),
    _ => throw const FormatException('Not unlocked account keys'),
  };

  /// As the keyring keeps them.
  Map<String, String> toJson() => {
    'encryptionPublicKey': base64Encode(encryptionPublicKey),
    'encryptionSecretKey': base64Encode(encryptionSecretKey),
    'signingPublicKey': base64Encode(signingPublicKey),
    'signingSecretKey': base64Encode(signingSecretKey),
  };

  @override
  List<Object?> get props => [
    encryptionPublicKey,
    encryptionSecretKey,
    signingPublicKey,
    signingSecretKey,
  ];

  /// Never their secret halves.
  @override
  String toString() => 'UnlockedAccountKeys(…)';
}
