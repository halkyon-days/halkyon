import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// The loopback ports Halkyon listens on, the first that is free; the
/// extension tries them in this order.
const practiceLinkPorts = [47610, 47611, 47612, 47613, 47614];

/// The path the extension posts to.
const practiceLinkPath = '/practice';

/// How old a request may be, and how far ahead: both are on one machine, so
/// this is only for a request overheard and sent again later.
const requestLifetime = Duration(minutes: 1);

const _idLength = 8;
const _nonceLength = 24;
const _macLength = 16;
const _requestLabel = 'halkyon practice link request v1';
const _answerLabel = 'halkyon practice link answer v1';
const _aead = DartXchacha20.poly1305Aead();

/// A request as it is sent: its bytes, and the nonce its answer is sealed for.
typedef SealedRequest = ({Uint8List bytes, Uint8List nonce});

/// A request as it was opened: what it asks, when it was made, and the nonce
/// that tells it from every other.
typedef OpenedRequest = ({
  Map<String, Object?> message,
  DateTime at,
  Uint8List nonce,
});

/// Requests from the extension to Halkyon.
abstract final class RequestSeal() {
  /// [message] sealed with [key] for the pairing [id].
  static Future<SealedRequest> seal(
    Map<String, Object?> message, {
    required Uint8List key,
    required Uint8List id,
  }) async {
    final nonce = _newNonce();
    final sealed = await _seal(
      {'at': clock.now().millisecondsSinceEpoch, 'message': message},
      key: key,
      nonce: nonce,
      aad: [...utf8.encode(_requestLabel), ...id],
    );
    return (
      bytes: Uint8List.fromList([...id, ...nonce, ...sealed]),
      nonce: nonce,
    );
  }

  /// The pairing [bytes] name; null for what is no request.
  static Uint8List? idOf(Uint8List bytes) =>
      bytes.length < _idLength + _nonceLength + _macLength
      ? null
      : bytes.sublist(0, _idLength);

  /// What [bytes] hold, opened with [key]; null for what doesn't open with
  /// it.
  static Future<OpenedRequest?> open(
    Uint8List bytes, {
    required Uint8List key,
  }) async {
    final id = idOf(bytes);
    if (id == null) {
      return null;
    }
    final nonce = bytes.sublist(_idLength, _idLength + _nonceLength);
    final opened = await _open(
      bytes.sublist(_idLength + _nonceLength),
      key: key,
      nonce: nonce,
      aad: [...utf8.encode(_requestLabel), ...id],
    );
    return switch (opened) {
      {
        'at': final int at,
        'message': final Map<String, Object?> message,
      } =>
        (
          message: message,
          at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
          nonce: nonce,
        ),
      _ => null,
    };
  }
}

/// Halkyon's answers, each for one request alone.
abstract final class AnswerSeal() {
  /// [message] sealed with [key], for the request of the nonce [request].
  static Future<Uint8List> seal(
    Map<String, Object?> message, {
    required Uint8List key,
    required Uint8List request,
  }) async {
    final nonce = _newNonce();
    return Uint8List.fromList([
      ...nonce,
      ...await _seal(
        message,
        key: key,
        nonce: nonce,
        aad: [...utf8.encode(_answerLabel), ...request],
      ),
    ]);
  }

  /// What [bytes] answer to the request of the nonce [request]; null for
  /// what isn't its answer, sealed by Halkyon.
  static Future<Map<String, Object?>?> open(
    Uint8List bytes, {
    required Uint8List key,
    required Uint8List request,
  }) async => bytes.length < _nonceLength + _macLength
      ? null
      : await _open(
          bytes.sublist(_nonceLength),
          key: key,
          nonce: bytes.sublist(0, _nonceLength),
          aad: [...utf8.encode(_answerLabel), ...request],
        );
}

/// A nonce from the system's randomness. Not the package's own `newNonce`:
/// compiled to JavaScript it asks the browser's `window`, which an editor's
/// extension doesn't have.
Uint8List _newNonce() {
  final random = Random.secure();
  return Uint8List.fromList([
    for (var i = 0; i < _nonceLength; i++) random.nextInt(256),
  ]);
}

Future<List<int>> _seal(
  Map<String, Object?> message, {
  required Uint8List key,
  required Uint8List nonce,
  required List<int> aad,
}) async {
  final box = await _aead.encrypt(
    utf8.encode(jsonEncode(message)),
    secretKey: SecretKey(key),
    nonce: nonce,
    aad: aad,
  );
  return [...box.cipherText, ...box.mac.bytes];
}

Future<Map<String, Object?>?> _open(
  Uint8List sealed, {
  required Uint8List key,
  required Uint8List nonce,
  required List<int> aad,
}) async {
  final end = sealed.length - _macLength;
  try {
    final clear = await _aead.decrypt(
      SecretBox(
        sealed.sublist(0, end),
        nonce: nonce,
        mac: Mac(sealed.sublist(end)),
      ),
      secretKey: SecretKey(key),
      aad: aad,
    );
    return switch (jsonDecode(utf8.decode(clear))) {
      final Map<String, Object?> message => message,
      _ => null,
    };
  } on SecretBoxAuthenticationError {
    return null;
  } on FormatException {
    return null;
  }
}
