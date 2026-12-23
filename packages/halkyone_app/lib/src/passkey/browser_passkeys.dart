import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_app/src/passkey/passkeys.dart';
import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:sodium/sodium_sumo.dart';
import 'package:url_launcher/url_launcher.dart';

/// [Passkeys] through the person's browser, where the device has no passkey
/// API of its own: the Linux desktop (ADR 0077, D3, D11, as amended). Each
/// ask listens on a loopback port of its own, makes a key pair for that ask
/// alone, and opens the instance's passkey page with the options, the port,
/// the public key and a random state in the address's fragment; the page asks
/// the browser's passkeys and posts the answer, sealed to that key, back to
/// the port, which takes it only from the instance's page and for its state,
/// then sends the browser on to the page's end.
class BrowserPasskeys({
  /// The instance, whose page asks.
  required final Uri instance,

  /// Opens [Uri] in the person's browser; false where none opened.
  final Future<bool> Function(Uri page) open = _inBrowser,

  /// How long an ask waits for the page: as long as the server keeps a
  /// ceremony.
  final Duration patience = const Duration(minutes: 5),
}) implements Passkeys {
  @override
  Future<bool> supported() async => true;

  @override
  Future<PasskeyAnswer> create(String optionsJson) =>
      _ask(HandOffKind.create, optionsJson);

  @override
  Future<PasskeyAnswer> get(String optionsJson) =>
      _ask(HandOffKind.get, optionsJson);

  Future<PasskeyAnswer> _ask(HandOffKind kind, String optionsJson) async {
    final sodium = await SodiumSumoInit.init();
    final keys = handBackKeys(sodium);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      final handOff = HandOff(
        kind: kind,
        options: (jsonDecode(optionsJson) as Map).cast<String, Object?>(),
        port: server.port,
        publicKey: keys.publicKey,
        state: toBase64Url(sodium.randombytes.buf(24)),
      );
      final requests = StreamIterator(
        server.timeout(patience, onTimeout: (sink) => sink.close()),
      );
      if (!await open(handOff.pageOn(instance))) {
        throw const PasskeyRefused(
          PasskeyRefusal.unsupported,
          'no browser opened',
        );
      }
      while (await requests.moveNext()) {
        final handBack = await _received(requests.current, handOff, (box) {
          return openHandBack(sodium, keys, handOff.state, box);
        });
        if (handBack != null) {
          return switch (handBack) {
            HandBackAnswer(:final responseJson) => PasskeyAnswer.of(
              responseJson,
            ),
            HandBackRefused(:final reason, :final message) =>
              throw PasskeyRefused(switch (reason) {
                HandBackRefusal.cancelled => PasskeyRefusal.cancelled,
                HandBackRefusal.unsupported => PasskeyRefusal.unsupported,
                HandBackRefusal.noPrf => PasskeyRefusal.noPrf,
                HandBackRefusal.failed => PasskeyRefusal.failed,
              }, message),
          };
        }
      }
      // the page never answered: its tab closed, or the person left it
      throw const PasskeyRefused(PasskeyRefusal.cancelled);
    } finally {
      await server.close(force: true);
      keys.secretKey.dispose();
    }
  }

  /// The hand-back [request] carries, opened by [opened]; null for a request
  /// that is none (another path, another site's, another state), answered
  /// and passed over. A hand-back that doesn't open is [PasskeyRefused].
  Future<HandBack?> _received(
    HttpRequest request,
    HandOff handOff,
    Uint8List Function(Uint8List box) opened,
  ) async {
    final response = request.response;
    final origin = request.headers.value('origin');
    if (request.method != 'POST' ||
        request.uri.path != handBackPath ||
        origin != instance.origin) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return null;
    }
    final body = BytesBuilder(copy: false);
    await for (final chunk in request) {
      body.add(chunk);
      if (body.length > _largest) {
        response.statusCode = HttpStatus.requestEntityTooLarge;
        await response.close();
        return null;
      }
    }
    final Map<String, String> form;
    try {
      form = Uri.splitQueryString(utf8.decode(body.takeBytes()));
    } on FormatException {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return null;
    }
    if (form['state'] != handOff.state) {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return null;
    }
    try {
      final handBack = HandBack.of(opened(unbase64Url(form['box'] ?? '')));
      await response.redirect(
        instance.resolve(
          handBack is HandBackAnswer ? donePath : endedPath,
        ),
        status: HttpStatus.seeOther,
      );
      return handBack;
    } on Object catch (error) {
      if (error is! FormatException && error is! KeyRefused) {
        rethrow;
      }
      await response.redirect(
        instance.resolve(endedPath),
        status: HttpStatus.seeOther,
      );
      throw PasskeyRefused(
        PasskeyRefusal.failed,
        "the page's answer didn't open: $error",
      );
    }
  }

  /// Bytes far more than any passkey's answer, a few kilobytes, holds.
  static const _largest = 64 * 1024;

  static Future<bool> _inBrowser(Uri page) =>
      launchUrl(page, mode: LaunchMode.externalApplication);
}
