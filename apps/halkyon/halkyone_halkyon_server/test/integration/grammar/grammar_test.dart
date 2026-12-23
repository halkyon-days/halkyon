import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/grammar/grammar_checking.dart';
import 'package:halkyone_halkyon_server/src/grammar/language_tool.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Checking spelling and grammar', (sessionBuilder, endpoints) {
    late HttpServer languageTool;
    final sent = <String>[];

    TestSessionBuilder signedIn() => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        const Uuid().v7(),
        {},
      ),
    );

    setUp(() async {
      useHalkyonBase(sessionBuilder);
      sent.clear();
      // LanguageTool as it answers, for German and English.
      languageTool = (await HttpServer.bind(InternetAddress.loopbackIPv4, 0))
        ..listen((request) async {
          final body = await utf8.decodeStream(request);
          sent.add(body);
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode(
              request.uri.path == '/v2/languages'
                  ? [
                      {'name': 'German (Germany)', 'longCode': 'de-DE'},
                      {'name': 'English (US)', 'longCode': 'en-US'},
                    ]
                  : {
                      'language': {'code': 'en-US'},
                      'matches': [
                        {
                          'message': 'Possible spelling mistake found.',
                          'shortMessage': 'Spelling mistake',
                          'replacements': [
                            {'value': 'sentence'},
                          ],
                          'offset': 5,
                          'length': 8,
                          'rule': {
                            'id': 'MORFOLOGIK_RULE_EN_US',
                            'category': {'id': 'TYPOS'},
                          },
                        },
                      ],
                    },
            ),
          );
          await request.response.close();
        });
      GrammarChecking.use(
        sessionBuilder.build().serverpod,
        GrammarChecking(
          languageTool: LanguageTool(
            Uri.parse('http://127.0.0.1:${languageTool.port}/'),
          ),
        ),
      );
    });
    tearDown(() => languageTool.close(force: true));

    test('checks what a person sends, in the language asked for', () async {
      final check = await endpoints.grammar.check(
        signedIn(),
        text: 'This sentance.',
        language: 'en',
      );

      expect(check.language, 'en-US');
      expect(check.matches.single.replacements, ['sentence']);
      expect(Uri.splitQueryString(sent.last), {
        'text': 'This sentance.',
        'language': 'en-US',
      });
    });

    test(
      'is for those signed in alone, and sends nothing for others',
      () async {
        await expectLater(
          endpoints.grammar.check(sessionBuilder, text: 'A text.'),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
        expect(sent, isEmpty);
      },
    );

    test('refuses a language its LanguageTool lacks', () async {
      await expectLater(
        endpoints.grammar.check(signedIn(), text: '안녕.', language: 'ko'),
        throwsA(
          isA<GrammarRefusedException>().having(
            (refused) => refused.reason,
            'reason',
            GrammarRefusal.unknownLanguage,
          ),
        ),
      );
    });

    test('names the languages it checks in what the instance offers', () async {
      await GrammarChecking.of(sessionBuilder.build().serverpod).look();

      final info = await endpoints.instance.info(sessionBuilder);

      expect(info.grammarLanguages, ['de', 'en']);
    });

    test('an instance without LanguageTool names none and checks '
        'nothing', () async {
      GrammarChecking.use(sessionBuilder.build().serverpod, GrammarChecking());

      final info = await endpoints.instance.info(sessionBuilder);

      expect(info.grammarLanguages, isNull);
      await expectLater(
        endpoints.grammar.check(signedIn(), text: 'A text.'),
        throwsA(
          isA<GrammarRefusedException>().having(
            (refused) => refused.reason,
            'reason',
            GrammarRefusal.unavailable,
          ),
        ),
      );
    });
  });
}
