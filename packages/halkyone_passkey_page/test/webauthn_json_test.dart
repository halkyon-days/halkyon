import 'dart:typed_data';

import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:halkyone_passkey_page/webauthn_json.dart';
import 'package:test/test.dart';

/// The server's WebAuthn JSON turned into what the browser takes, and the
/// browser's answers into JSON it reads (Halkyon's ADR 0077, D11).
void main() {
  final salt = Uint8List.fromList(List.generate(32, (i) => 200 - i));
  final creation = <String, Object?>{
    'rp': {'name': 'Myrmex', 'id': 'myrmex.li'},
    'user': {
      'name': 'ada',
      'displayName': 'ada',
      'id': toBase64Url([1, 2]),
    },
    'challenge': toBase64Url([9, 9, 9]),
    'pubKeyCredParams': [
      {'type': 'public-key', 'alg': -7},
    ],
    'timeout': 300000,
    'excludeCredentials': [
      {
        'type': 'public-key',
        'id': toBase64Url([7]),
      },
    ],
    'authenticatorSelection': {'userVerification': 'required'},
    'extensions': {
      'prf': {
        'eval': {'first': toBase64Url(salt)},
      },
    },
  };

  test("creation's bytes decoded, the rest as it was, the server's JSON "
      'untouched', () {
    final options = creationOptions(creation);
    expect(options['challenge'], [9, 9, 9]);
    expect((options['user']! as Map)['id'], [1, 2]);
    expect((options['user']! as Map)['name'], 'ada');
    expect(((options['excludeCredentials']! as List).single as Map)['id'], [7]);
    expect(
      (((options['extensions']! as Map)['prf'] as Map)['eval'] as Map)['first'],
      salt,
    );
    expect(options['pubKeyCredParams'], creation['pubKeyCredParams']);
    expect(creation['challenge'], isA<String>());
  });

  test("a sign-in's bytes decoded, a PRF asked per passkey left out", () {
    final options = requestOptions({
      'challenge': toBase64Url([5]),
      'rpId': 'myrmex.li',
      'allowCredentials': [
        {
          'type': 'public-key',
          'id': toBase64Url([3]),
        },
      ],
      'userVerification': 'required',
      'extensions': {
        'prf': {
          'eval': {'first': toBase64Url(salt)},
          'evalByCredential': {
            'x': {'first': 'AA'},
          },
        },
      },
    });
    expect(options['challenge'], [5]);
    expect(((options['allowCredentials']! as List).single as Map)['id'], [3]);
    final prf = (options['extensions']! as Map)['prf'] as Map;
    expect((prf['eval'] as Map)['first'], salt);
    expect(prf.containsKey('evalByCredential'), isFalse);
  });

  test("a passkey just made asked for its PRF: it alone, the creation's "
      "salt and domain, the page's challenge", () {
    final options = prfRequestOptions(
      creation,
      Uint8List.fromList([4, 4]),
      Uint8List.fromList([8]),
    );
    expect(options['challenge'], [8]);
    expect(options['rpId'], 'myrmex.li');
    expect(options['userVerification'], 'required');
    expect(((options['allowCredentials']! as List).single as Map)['id'], [
      4,
      4,
    ]);
    expect(
      (((options['extensions']! as Map)['prf'] as Map)['eval'] as Map)['first'],
      salt,
    );
  });

  test(
    'answers as JSON, the bytes base64url, the PRF output where it came',
    () {
      final prf = Uint8List.fromList(List.filled(32, 3));
      final made = registrationJson(
        rawId: Uint8List.fromList([1, 255]),
        clientDataJson: Uint8List.fromList([2]),
        attestationObject: Uint8List.fromList([3]),
        transports: ['internal', 'hybrid'],
        attachment: 'platform',
        prf: prf,
      );
      expect(made['id'], 'Af8');
      expect(made['rawId'], 'Af8');
      expect(made['type'], 'public-key');
      expect(made['authenticatorAttachment'], 'platform');
      expect(made['response'], {
        'clientDataJSON': 'Ag',
        'attestationObject': 'Aw',
        'transports': ['internal', 'hybrid'],
      });
      expect(made['clientExtensionResults'], {
        'prf': {
          'results': {'first': toBase64Url(prf)},
        },
      });

      final signedIn = authenticationJson(
        rawId: Uint8List.fromList([1]),
        clientDataJson: Uint8List.fromList([2]),
        authenticatorData: Uint8List.fromList([3]),
        signature: Uint8List.fromList([4]),
      );
      expect(signedIn['response'], {
        'clientDataJSON': 'Ag',
        'authenticatorData': 'Aw',
        'signature': 'BA',
      });
      expect(signedIn.containsKey('authenticatorAttachment'), isFalse);
      expect(signedIn['clientExtensionResults'], isEmpty);
    },
  );
}
