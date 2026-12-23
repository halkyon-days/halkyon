import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/src/passkey/browser_passkeys.dart';
import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:halkyone_passkey_page/page_seal.dart';

/// Passkeys through the browser on Linux (ADR 0077, D11, as amended): the
/// instance's page opened with the hand-off in its fragment alone, its answer
/// taken on the loopback port only sealed to this ask's key, for its state,
/// from the instance's page; the browser then sent on to the page's end.
void main() {
  final instance = Uri.parse('https://myrmex.li/');
  final prf = Uint8List.fromList(List.filled(32, 7));
  final response = {
    'id': 'AQI',
    'rawId': 'AQI',
    'type': 'public-key',
    'response': {'clientDataJSON': 'e30'},
    'clientExtensionResults': {
      'prf': {
        'results': {'first': toBase64Url(prf)},
      },
    },
  };

  /// What a browser posting [form] to the hand-off's port from [origin]
  /// gets: the status and where it is sent.
  Future<(int, String?)> post(
    HandOff handOff,
    Map<String, String> form, {
    String? origin = 'https://myrmex.li',
    String path = handBackPath,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(
        handOff.loopback.replace(path: path),
      );
      request.followRedirects = false;
      request.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      if (origin != null) {
        request.headers.set('origin', origin);
      }
      request.write(Uri(queryParameters: form).query);
      final answer = await request.close();
      await answer.drain<void>();
      return (answer.statusCode, answer.headers.value('location'));
    } finally {
      client.close();
    }
  }

  /// A browser in which [page] runs once the hand-off is opened in it.
  ({Future<bool> Function(Uri) open, Future<Uri> opened}) browser(
    Future<void> Function(HandOff handOff) page,
  ) {
    final opened = Completer<Uri>();
    return (
      open: (uri) async {
        opened.complete(uri);
        unawaited(page(HandOff.ofFragment(uri.fragment)));
        return true;
      },
      opened: opened.future,
    );
  }

  test("the page asked to sign in, its answer taken, the PRF's output kept "
      'out of what goes on, the browser sent on to the end', () async {
    final sent = Completer<(int, String?)>();
    final b = browser((handOff) async {
      final sealed = await sealHandBack(
        handOff.publicKey,
        handOff.state,
        HandBackAnswer(jsonEncode(response)).toBytes(),
      );
      sent.complete(
        await post(handOff, {
          'state': handOff.state,
          'box': toBase64Url(sealed),
        }),
      );
    });
    final answer = await BrowserPasskeys(
      instance: instance,
      open: b.open,
    ).get('{"challenge":"AAA","rpId":"myrmex.li"}');
    expect(answer.id, [1, 2]);
    expect(answer.prf, prf);
    expect(answer.responseJson, isNot(contains('results')));

    final opened = await b.opened;
    expect(opened.origin, 'https://myrmex.li');
    expect(opened.path, pagePath);
    expect(opened.query, isEmpty);
    final handOff = HandOff.ofFragment(opened.fragment);
    expect(handOff.kind, HandOffKind.get);
    expect(handOff.options, {'challenge': 'AAA', 'rpId': 'myrmex.li'});
    expect(await sent.future, (303, 'https://myrmex.li/passkey?done'));
  });

  test("what isn't the page's answer is passed over: another path, another "
      "site, another state, no origin; then the page's is taken", () async {
    final passedOver = <(int, String?)>[];
    final b = browser((handOff) async {
      final sealed = toBase64Url(
        await sealHandBack(
          handOff.publicKey,
          handOff.state,
          HandBackAnswer(jsonEncode(response)).toBytes(),
        ),
      );
      final form = {'state': handOff.state, 'box': sealed};
      passedOver
        ..add(await post(handOff, form, path: '/other'))
        ..add(await post(handOff, form, origin: 'https://evil.example'))
        ..add(await post(handOff, form, origin: null))
        ..add(await post(handOff, {...form, 'state': 'guessed'}));
      await post(handOff, form);
    });
    final answer = await BrowserPasskeys(
      instance: instance,
      open: b.open,
    ).create('{"challenge":"AAA"}');
    expect(answer.prf, prf);
    expect(passedOver, [(404, null), (404, null), (404, null), (400, null)]);
    expect(
      HandOff.ofFragment((await b.opened).fragment).kind,
      HandOffKind.create,
    );
  });

  test("the page's refusals are the app's", () async {
    for (final (refusal, expected) in [
      (HandBackRefusal.cancelled, PasskeyRefusal.cancelled),
      (HandBackRefusal.unsupported, PasskeyRefusal.unsupported),
      (HandBackRefusal.noPrf, PasskeyRefusal.noPrf),
      (HandBackRefusal.failed, PasskeyRefusal.failed),
    ]) {
      final sent = Completer<(int, String?)>();
      final b = browser((handOff) async {
        final sealed = await sealHandBack(
          handOff.publicKey,
          handOff.state,
          HandBackRefused(refusal, 'said').toBytes(),
        );
        sent.complete(
          await post(handOff, {
            'state': handOff.state,
            'box': toBase64Url(sealed),
          }),
        );
      });
      await expectLater(
        BrowserPasskeys(instance: instance, open: b.open).get('{}'),
        throwsA(
          isA<PasskeyRefused>()
              .having((r) => r.reason, 'reason', expected)
              .having((r) => r.message, 'message', 'said'),
        ),
      );
      expect(await sent.future, (303, 'https://myrmex.li/passkey?ended'));
    }
  });

  test("an answer sealed to another key doesn't open: refused, said so in "
      'the browser', () async {
    final sent = Completer<(int, String?)>();
    final b = browser((handOff) async {
      final other = Uint8List.fromList(List.generate(32, (i) => i + 9));
      final sealed = await sealHandBack(
        other,
        handOff.state,
        HandBackAnswer(jsonEncode(response)).toBytes(),
      );
      sent.complete(
        await post(handOff, {
          'state': handOff.state,
          'box': toBase64Url(sealed),
        }),
      );
    });
    await expectLater(
      BrowserPasskeys(instance: instance, open: b.open).get('{}'),
      throwsA(
        isA<PasskeyRefused>().having(
          (r) => r.reason,
          'reason',
          PasskeyRefusal.failed,
        ),
      ),
    );
    expect(await sent.future, (303, 'https://myrmex.li/passkey?ended'));
  });

  test('no browser opened, or the page never answering, is said', () async {
    await expectLater(
      BrowserPasskeys(instance: instance, open: (_) async => false).get('{}'),
      throwsA(
        isA<PasskeyRefused>().having(
          (r) => r.reason,
          'reason',
          PasskeyRefusal.unsupported,
        ),
      ),
    );
    await expectLater(
      BrowserPasskeys(
        instance: instance,
        open: (_) async => true,
        patience: const Duration(milliseconds: 50),
      ).get('{}'),
      throwsA(
        isA<PasskeyRefused>().having(
          (r) => r.reason,
          'reason',
          PasskeyRefusal.cancelled,
        ),
      ),
    );
  });
}
