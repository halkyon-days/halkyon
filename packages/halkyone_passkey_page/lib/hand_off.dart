/// What an app on Linux and the instance's passkey page say to each other
/// (Halkyon's ADR 0077, D11): the app opens the page with a [HandOff] in its
/// address's fragment, which reaches no server; the page asks the browser's
/// passkeys and posts a [HandBack], sealed to the app, to the app's loopback
/// port, as a form (a navigation, which no browser asks the person about,
/// where a fetch to a loopback address is asked about); the app sends the
/// browser on to the page's [donePath] or [endedPath].
library;

import 'dart:convert';
import 'dart:typed_data';

/// The page's path on the instance.
const pagePath = '/passkey';

/// The page's script, beside it.
const scriptPath = '/passkey/page.js';

/// Where the app sends the browser once it has the hand-back: the page,
/// saying the app goes on.
const donePath = '/passkey?done';

/// Where the app sends the browser for a hand-back it couldn't use: the
/// page, saying to try again in the app.
const endedPath = '/passkey?ended';

/// The path the page posts to on the app's loopback port.
const handBackPath = '/hand-back';

/// What the page is asked to do.
enum HandOffKind() {
  /// Make a passkey (WebAuthn's create), with its PRF output.
  create,

  /// Sign in by a passkey (WebAuthn's get), with its PRF output.
  get,
}

/// What the app hands the page: WebAuthn's options as the server gave them,
/// the app's loopback port, the public key to seal the answer to, and a
/// random state the answer must carry.
class const HandOff({
  required final HandOffKind kind,

  /// PublicKeyCredentialCreationOptionsJSON or
  /// PublicKeyCredentialRequestOptionsJSON, decoded.
  required final Map<String, Object?> options,
  required final int port,

  /// The app's X25519 public key for this hand-off alone, 32 bytes.
  required final Uint8List publicKey,
  required final String state,
}) {
  /// The hand-off [fragment] (an address's part after `#`) holds: a
  /// [FormatException] for what is none.
  factory ofFragment(String fragment) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(unbase64Url(fragment)));
    } on FormatException {
      throw const FormatException('not a hand-off');
    }
    if (decoded
        case {
          'v': 1,
          'kind': final String kind,
          'options': final Map<String, Object?> options,
          'port': final int port,
          'key': final String key,
          'state': final String state,
        }
        when port > 0 && port < 65536 && state.isNotEmpty) {
      final publicKey = unbase64Url(key);
      final known = HandOffKind.values.where((k) => k.name == kind);
      if (publicKey.length == 32 && known.isNotEmpty) {
        return HandOff(
          kind: known.single,
          options: options,
          port: port,
          publicKey: publicKey,
          state: state,
        );
      }
    }
    throw const FormatException('not a hand-off');
  }

  /// The fragment the page reads this from.
  String toFragment() => toBase64Url(
    utf8.encode(
      jsonEncode({
        'v': 1,
        'kind': kind.name,
        'options': options,
        'port': port,
        'key': toBase64Url(publicKey),
        'state': state,
      }),
    ),
  );

  /// The page's address on the instance [instance], its base, with this.
  Uri pageOn(Uri instance) =>
      instance.resolve(pagePath).replace(fragment: toFragment());

  /// Where the page posts the hand-back.
  Uri get loopback => Uri(
    scheme: 'http',
    host: '127.0.0.1',
    port: port,
    path: handBackPath,
  );
}

/// Why the browser's passkeys didn't answer, as the page says it; the app's
/// `PasskeyRefusal` of the same names.
enum HandBackRefusal() {
  /// The person closed the browser's dialog, or no passkey was there.
  cancelled,

  /// No passkeys in this browser.
  unsupported,

  /// The password manager gave no PRF output, even when asked again.
  noPrf,

  /// Anything else; the message says what.
  failed,
}

/// What the page hands back, before it is sealed: the passkey's response
/// (RegistrationResponseJSON or AuthenticationResponseJSON, its PRF output
/// in `clientExtensionResults` as a password manager gives it, which the app
/// takes out), or why there is none.
sealed class const HandBack() {
  /// The hand-back [bytes] hold, once opened: a [FormatException] for what is
  /// none.
  factory of(List<int> bytes) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('not a hand-back');
    }
    switch (decoded) {
      case {'response': final Map<String, Object?> response}:
        return HandBackAnswer(jsonEncode(response));
      case {'refusal': final String refusal}:
        final known = HandBackRefusal.values.where((r) => r.name == refusal);
        if (known.isNotEmpty) {
          return HandBackRefused(
            known.single,
            switch (decoded) {
              {'message': final String message} => message,
              _ => null,
            },
          );
        }
    }
    throw const FormatException('not a hand-back');
  }

  /// What is sealed.
  List<int> toBytes();
}

/// The passkey's response, as JSON.
final class const HandBackAnswer(final String responseJson) extends HandBack {
  @override
  List<int> toBytes() =>
      utf8.encode(jsonEncode({'response': jsonDecode(responseJson)}));
}

/// Why there is no response.
final class const HandBackRefused(
  final HandBackRefusal reason, [
  final String? message,
]) extends HandBack {
  @override
  List<int> toBytes() => utf8.encode(
    jsonEncode({'refusal': reason.name, 'message': ?message}),
  );
}

/// Unpadded base64url, as WebAuthn's JSON writes bytes.
String toBase64Url(List<int> bytes) =>
    base64UrlEncode(bytes).replaceAll('=', '');

/// What [encoded], base64url padded or not, holds: a [FormatException] for
/// what isn't.
Uint8List unbase64Url(String encoded) =>
    base64Url.decode(base64Url.normalize(encoded));
