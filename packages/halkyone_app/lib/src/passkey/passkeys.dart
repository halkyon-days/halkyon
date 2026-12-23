import 'dart:convert';
import 'dart:typed_data';

/// The device's passkeys (ADR 0077): WebAuthn's options in, as the server
/// gives them, a passkey's answer out. On Android 14 on through Credential Manager
/// (`AndroidPasskeys`); elsewhere none yet (Linux signs in through the
/// browser, D11).
abstract interface class Passkeys() {
  /// Whether passkeys can be made and used here.
  Future<bool> supported();

  /// A passkey made for [optionsJson] (PublicKeyCredentialCreationOptionsJSON).
  Future<PasskeyAnswer> create(String optionsJson);

  /// A sign-in by a passkey the person picks for [optionsJson]
  /// (PublicKeyCredentialRequestOptionsJSON).
  Future<PasskeyAnswer> get(String optionsJson);
}

/// Why passkeys didn't answer.
enum PasskeyRefusal() {
  /// The person closed the sheet.
  cancelled,

  /// No passkey of the instance's on this device or in its password manager.
  none,

  /// Not here: Android before 14, or no password manager set up for passkeys.
  unsupported,

  /// The password manager gives no PRF output, without which a passkey can't
  /// unlock the account (D9): another manager is needed.
  noPrf,

  /// The instance keeps no such passkey: removed, dropped by a move (D5), or
  /// another instance's.
  notKept,

  /// The account keeps as many passkeys as an instance allows (20).
  tooMany,

  /// Anything else; the message says what.
  failed,
}

class const PasskeyRefused(
  final PasskeyRefusal reason, [
  final String? message,
]) implements Exception {
  @override
  String toString() => 'PasskeyRefused($reason, $message)';
}

/// A passkey's answer: its ID, its PRF output where its password manager gave
/// one, and the response to send on without it (D7: the PRF output opens the
/// seal and stays on the device; the server refuses a response carrying it).
class const PasskeyAnswer({
  /// The passkey's credential ID (WebAuthn's rawId).
  required final Uint8List id,

  /// The response without its PRF output, to send on to the server.
  required final String responseJson,

  /// The PRF output for the options' salt, 32 bytes; null where none came.
  final Uint8List? prf,
}) {
  /// What [responseJson], a RegistrationResponseJSON or
  /// AuthenticationResponseJSON as a password manager gives it, holds:
  /// refused as [PasskeyRefusal.failed] for what is no passkey's.
  factory of(String responseJson) {
    final Map<String, Object?> response;
    final Uint8List id;
    try {
      response = (jsonDecode(responseJson) as Map).cast<String, Object?>();
      id = _bytes(response['rawId'] ?? response['id'])!;
    } on Object catch (error) {
      throw PasskeyRefused(PasskeyRefusal.failed, 'not a passkey: $error');
    }
    Uint8List? prf;
    final extensions = response['clientExtensionResults'];
    if (extensions is Map && extensions['prf'] is Map) {
      final prfResults = Map<String, Object?>.of(
        (extensions['prf'] as Map).cast<String, Object?>(),
      );
      final results = prfResults.remove('results');
      if (results is Map) {
        final first = _bytes(results['first']);
        prf = first != null && first.length == 32 ? first : null;
      }
      response['clientExtensionResults'] = {
        ...extensions.cast<String, Object?>(),
        'prf': prfResults,
      };
    }
    return PasskeyAnswer(
      id: id,
      responseJson: jsonEncode(response),
      prf: prf,
    );
  }

  /// Unpadded base64url, as WebAuthn's JSON writes bytes; null for what isn't.
  static Uint8List? _bytes(Object? encoded) {
    if (encoded is! String || encoded.isEmpty) {
      return null;
    }
    try {
      return base64Url.decode(base64Url.normalize(encoded));
    } on FormatException {
      return null;
    }
  }
}
