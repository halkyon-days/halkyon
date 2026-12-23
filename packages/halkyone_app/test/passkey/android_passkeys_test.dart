import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/src/passkey/android_passkeys.dart';
import 'package:halkyone_app/src/passkey/passkeys.dart';

/// Passkeys through halkyone_app's Android plugin (`PasskeyChannel.java`,
/// ADR 0077, D3), its channel answering as Credential Manager's JSON comes:
/// the PRF's output read out of the response and taken out of what goes on
/// to the instance, which must never hold it (D7).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('one.halky/passkeys');
  late List<MethodCall> calls;

  void answer(Object? Function(MethodCall call) answers) {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return answers(call);
        });
  }

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  final id = Uint8List.fromList([1, 2, 3, 250]);
  final prf = Uint8List.fromList(List.generate(32, (i) => i));
  String b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

  String response({Map<String, Object?>? prfResults}) => jsonEncode({
    'id': b64(id),
    'rawId': b64(id),
    'type': 'public-key',
    'response': {'clientDataJSON': 'e30'},
    'clientExtensionResults': {
      'prf': {'enabled': true, 'results': ?prfResults},
      'credProps': {'rk': true},
    },
  });

  test("a sign-in's answer holds the passkey's ID and PRF output, and the "
      'response sent on holds no PRF output', () async {
    answer((call) => response(prfResults: {'first': b64(prf)}));
    final got = await const AndroidPasskeys().get('{"challenge":"abc"}');
    expect(calls.single.method, 'get');
    expect(calls.single.arguments, {'optionsJson': '{"challenge":"abc"}'});
    expect(got.id, id);
    expect(got.prf, prf);
    expect(got.responseJson, isNot(contains(b64(prf))));
    final sent = jsonDecode(got.responseJson) as Map<String, Object?>;
    expect(sent['clientExtensionResults'], {
      'prf': {'enabled': true},
      'credProps': {'rk': true},
    });
    expect(sent['id'], b64(id));
  });

  test('a passkey made answers without PRF output where its manager gives '
      'none at creation', () async {
    answer((call) => response());
    final got = await const AndroidPasskeys().create('{}');
    expect(calls.single.method, 'create');
    expect(got.prf, isNull);
    expect(got.id, id);
  });

  test("PRF output that isn't 32 bytes counts as none", () async {
    answer(
      (call) => response(
        prfResults: {
          'first': b64([1, 2, 3]),
        },
      ),
    );
    expect((await const AndroidPasskeys().get('{}')).prf, isNull);
  });

  test("the plugin's refusals come as the app's", () async {
    for (final (code, reason) in [
      ('cancelled', PasskeyRefusal.cancelled),
      ('none', PasskeyRefusal.none),
      ('unsupported', PasskeyRefusal.unsupported),
      ('unavailable', PasskeyRefusal.failed),
      ('failed', PasskeyRefusal.failed),
    ]) {
      answer((call) => throw PlatformException(code: code, message: 'why'));
      await expectLater(
        const AndroidPasskeys().get('{}'),
        throwsA(
          isA<PasskeyRefused>().having((r) => r.reason, 'reason', reason),
        ),
      );
    }
  });

  test("a response that is no passkey's is refused, not passed on", () async {
    answer((call) => '{"type":"public-key"}');
    await expectLater(
      const AndroidPasskeys().get('{}'),
      throwsA(
        isA<PasskeyRefused>().having(
          (r) => r.reason,
          'reason',
          PasskeyRefusal.failed,
        ),
      ),
    );
  });

  test('supported is what the plugin says', () async {
    answer((call) => true);
    expect(await const AndroidPasskeys().supported(), isTrue);
    answer((call) => false);
    expect(await const AndroidPasskeys().supported(), isFalse);
  });
}
