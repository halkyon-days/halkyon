@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:halkyone_browser/web_keeping.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// The browser's key for what *Keep me signed in* keeps (ADR 0046, D14):
/// AES-GCM, not extractable, kept as itself in an IndexedDB database of its
/// own.
void main() {
  var opened = 0;
  // A database of its own for each test, so none sees another's key.
  String freshName() =>
      'sealer-test-${DateTime.now().microsecondsSinceEpoch}-${opened++}';

  test('seals and opens a text under its name', () async {
    final sealer = await WebCryptoSealer.load(freshName());

    final sealed = await sealer.seal('session', 'the token');

    expect(sealed, isNot(contains('the token')));
    expect(await sealer.open('session', sealed), 'the token');
  });

  test("a text sealed under one name doesn't open under another", () async {
    final sealer = await WebCryptoSealer.load(freshName());

    final sealed = await sealer.seal('keys:ana', 'ana');

    expect(await sealer.open('keys:bo', sealed), isNull);
  });

  test('each sealing takes a fresh IV', () async {
    final sealer = await WebCryptoSealer.load(freshName());

    expect(
      await sealer.seal('session', 'same'),
      isNot(await sealer.seal('session', 'same')),
    );
  });

  test("what was altered, or is no sealed text, doesn't open", () async {
    final sealer = await WebCryptoSealer.load(freshName());
    final sealed =
        jsonDecode(await sealer.seal('session', 'x')) as Map<String, Object?>;
    final data = base64Decode(sealed['data']! as String);
    data[0] ^= 1;

    expect(
      await sealer.open(
        'session',
        jsonEncode({...sealed, 'data': base64Encode(data)}),
      ),
      isNull,
    );
    for (final garbage in ['', 'x', '{}', '[1]', '{"v":2}']) {
      expect(await sealer.open('session', garbage), isNull, reason: garbage);
    }
  });

  test(
    'the key outlives the page: opened again, it opens what it sealed',
    () async {
      final name = freshName();
      final sealed = await (await WebCryptoSealer.load(name)).seal('s', 'kept');

      expect(
        await (await WebCryptoSealer.load(name)).open('s', sealed),
        'kept',
      );
    },
  );

  test("the key's bytes can't be had: it isn't extractable", () async {
    final sealer = await WebCryptoSealer.load(freshName());
    await sealer.seal('s', 'x');
    final key = sealer.keyForTests!;

    expect(key.extractable, isFalse);
    expect((key.usages as JSArray<JSString>).toDart.map((u) => u.toDart), {
      'encrypt',
      'decrypt',
    });
    await expectLater(
      web.window.crypto.subtle.exportKey('raw', key).toDart,
      throwsA(anything),
    );
  });

  test('forgotten, the key is gone: nothing sealed before opens, and a new '
      'one seals from then on', () async {
    final name = freshName();
    final sealer = await WebCryptoSealer.load(name);
    final before = await sealer.seal('s', 'x');

    await sealer.forget();

    expect(await sealer.open('s', before), isNull);
    final again = await WebCryptoSealer.load(name);
    expect(await again.open('s', before), isNull);
    expect(await again.open('s', await again.seal('s', 'y')), 'y');
  });
}
