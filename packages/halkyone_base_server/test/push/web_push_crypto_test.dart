import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/push/web_push_crypto.dart';
import 'package:test/test.dart';

Uint8List _b64(String text) =>
    base64Url.decode(base64Url.normalize(text.replaceAll(RegExp(r'\s'), '')));

/// Web Push's encryption (RFC 8291) and its signing (RFC 8292), which the
/// server pushes with (Halkyon's ADR 0054, D2, D11).
void main() {
  group('RFC 8291, Appendix A', () {
    final asPrivate = _b64('yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw');
    final asPublic = _b64(
      'BP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIg'
      'Dll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A8',
    );
    final uaPublic = _b64(
      'BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcx'
      'aOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4',
    );
    final salt = _b64('DGv6ra1nlYgDCS1FRnbzlw');
    final auth = _b64('BTBZMqHH6r4Tts7J_aSIgg');
    final plaintext = _b64(
      'V2hlbiBJIGdyb3cgdXAsIEkgd2FudCB0byBiZSBhIHdhdGVybWVsb24',
    );

    test('the message comes out byte for byte as the RFC writes it', () {
      final message = encryptWebPush(
        plaintext,
        uaPublic: uaPublic,
        authSecret: auth,
        senderKeys: (private: asPrivate, public: asPublic),
        salt: salt,
      );

      expect(
        message,
        [
          ..._b64(
            'DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z 9KsN6nGRTbVYI_c7VJSPQTBtkgcy27ml'
            'mlMoZIIgDll6e3vCYLocInmYWAmS6Tlz AC8wEqKK6PBru3jl7A8',
          ),
          ..._b64(
            '8pfeW0KbunFT06SuDKoJH9Ql87S1QUrd irN6GcG7sFz1y1sqLgVi1VhjVkHsUoEs'
            'bI_0LpXMuGvnzQ',
          ),
        ],
      );
    });

    test('each push gets a key pair and salt of its own', () {
      final first = encryptWebPush(
        plaintext,
        uaPublic: uaPublic,
        authSecret: auth,
      );
      final second = encryptWebPush(
        plaintext,
        uaPublic: uaPublic,
        authSecret: auth,
      );
      expect(first.sublist(0, 16), isNot(second.sublist(0, 16)));
      expect(first.sublist(21, 86), isNot(second.sublist(21, 86)));
      expect(first.length, 86 + plaintext.length + 1 + 16);
    });

    test('a device key not on P-256, or a secret not 16 bytes, is refused', () {
      expect(
        () => encryptWebPush(
          plaintext,
          uaPublic: Uint8List(65),
          authSecret: auth,
        ),
        throwsArgumentError,
      );
      expect(
        () => encryptWebPush(
          plaintext,
          uaPublic: uaPublic,
          authSecret: Uint8List(15),
        ),
        throwsArgumentError,
      );
    });
  });

  group('RFC 8292 (VAPID)', () {
    test("a push's Authorization names the audience, the instance as its "
        'subject, a time within a day, and verifies under its public key', () {
      final keys = newVapidKeys();
      final now = DateTime.utc(2026, 11, 19, 12);

      final header = vapidAuthorization(
        endpoint: Uri.parse('https://ntfy.sh/upAbCdEf?up=1'),
        subject: 'https://halkyon.li',
        keys: keys,
        now: now,
      );

      final match = RegExp(r'^vapid t=([^,]+), k=(.+)$').firstMatch(header)!;
      expect(_b64(match[2]!), keys.public);
      final [head, body, signature] = match[1]!.split('.');
      expect(jsonDecode(utf8.decode(_b64(head))), {
        'typ': 'JWT',
        'alg': 'ES256',
      });
      final claims =
          jsonDecode(utf8.decode(_b64(body))) as Map<String, Object?>;
      expect(claims['aud'], 'https://ntfy.sh');
      expect(claims['sub'], 'https://halkyon.li');
      expect(
        claims['exp'],
        now.add(const Duration(hours: 12)).millisecondsSinceEpoch ~/ 1000,
      );
      expect(_b64(signature), hasLength(64));
      expect(
        verifyEs256(
          utf8.encode('$head.$body'),
          _b64(signature),
          publicKey: keys.public,
        ),
        isTrue,
      );
      expect(
        verifyEs256(
          utf8.encode('$head.$body!'),
          _b64(signature),
          publicKey: keys.public,
        ),
        isFalse,
      );
    });

    test('a key pair is read back from its private key alone', () {
      final keys = newVapidKeys();
      expect(vapidKeysOf(keys.private).public, keys.public);
      expect(keys.public, hasLength(65));
      expect(keys.public.first, 4);
    });
  });
}
