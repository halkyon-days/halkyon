import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// [refusal] as an instance sends it: named by its module.
String sent(SerializableException refusal) => jsonEncode({
  'className': switch (refusal) {
    EmailSignInRefusedException() =>
      'halkyone_base.EmailSignInRefusedException',
    PasswordRefusedException() => 'halkyone_base.PasswordRefusedException',
    _ => throw ArgumentError.value(refusal),
  },
  'data': (refusal as SerializableModel).toJson(),
});

void main() {
  test("reads the refusals an instance sends under halkyone_base's name, as "
      "an app's own generated protocol does", () {
    final protocol = BaseProtocol();

    expect(
      protocol.decodeWithType(
        sent(
          EmailSignInRefusedException(reason: EmailSignInRefusal.wrongCode),
        ),
      ),
      isA<EmailSignInRefusedException>().having(
        (refusal) => refusal.reason,
        'reason',
        EmailSignInRefusal.wrongCode,
      ),
    );
    expect(
      protocol.decodeWithType(
        sent(
          PasswordRefusedException(reason: PasswordRefusal.wrongCredentials),
        ),
      ),
      isA<PasswordRefusedException>().having(
        (refusal) => refusal.reason,
        'reason',
        PasswordRefusal.wrongCredentials,
      ),
    );
  });

  test("calls halkyone_base's endpoints at the instance, and passes its "
      'refusals on as themselves', () async {
    final asked = <String>[];
    final client = BaseClient(
      'https://learn.example.org/',
      httpClientOverride: MockClient((request) async {
        asked.add(request.url.toString());
        return switch (request.url.path) {
          '/halkyone_base.instance/basics' => http.Response(
            jsonEncode(
              InstanceBasics(
                app: 'learn',
                emailSignIn: true,
                sourceCodeUrl: 'https://code.example.org/learn',
                minimumAppBuild: 21,
                dataLocation: 'EU',
              ).toJson(),
            ),
            200,
          ),
          '/halkyone_base.passwordSignIn/begin' => http.Response(
            sent(
              PasswordRefusedException(
                reason: PasswordRefusal.tooManyAttempts,
              ),
            ),
            400,
          ),
          _ => http.Response('', 404),
        };
      }),
    );
    addTearDown(client.close);

    final basics = await client.modules.instance.basics();
    expect(basics.emailSignIn, isTrue);
    expect(basics.minimumAppBuild, 21);
    expect(basics.dataLocation, 'EU');
    await expectLater(
      client.modules.passwordSignIn.begin(address: 'anna@example.org'),
      throwsA(
        isA<PasswordRefusedException>().having(
          (refusal) => refusal.reason,
          'reason',
          PasswordRefusal.tooManyAttempts,
        ),
      ),
    );
    expect(asked, [
      'https://learn.example.org/halkyone_base.instance/basics',
      'https://learn.example.org/halkyone_base.passwordSignIn/begin',
    ]);
  });
}
