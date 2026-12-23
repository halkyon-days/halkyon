import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  group('webAppOriginFrom', () {
    test('takes the one origin the operator allowed, as browsers send it', () {
      expect(
        webAppOriginFrom('https://app.halkyon.li'),
        'https://app.halkyon.li',
      );
      expect(
        webAppOriginFrom(' https://App.Halkyon.li/ '),
        'https://app.halkyon.li',
      );
    });

    test('is null where none is set (Compose passes unset as empty)', () {
      expect(webAppOriginFrom(null), isNull);
      expect(webAppOriginFrom(''), isNull);
      expect(webAppOriginFrom('  '), isNull);
    });

    test('refuses several origins, which one header cannot name', () {
      expect(
        () => webAppOriginFrom('https://app.halkyon.li,https://other.example'),
        throwsStateError,
      );
    });

    test('refuses what is no origin', () {
      expect(() => webAppOriginFrom('app.halkyon.li'), throwsStateError);
      expect(
        () => webAppOriginFrom('https://app.halkyon.li/path'),
        throwsStateError,
      );
    });
  });

  group('apiResponseHeaders', () {
    test("allows the web app's origin alone where one is set", () {
      final allowed = apiResponseHeadersFor(
        'https://app.halkyon.li',
      )!.accessControlAllowOrigin;
      expect(allowed?.isWildcard, isFalse);
      expect(allowed?.origin, Origin.parse('https://app.halkyon.li'));
    });

    test('allows no other origin, nor any, where one is set', () {
      final allowed = apiResponseHeadersFor(
        'https://app.halkyon.li',
      )!.accessControlAllowOrigin;
      expect(allowed?.origin, isNot(Origin.parse('https://evil.example')));
      expect(allowed?.isWildcard, isNot(isTrue));
    });

    test("keeps Serverpod's methods", () {
      expect(
        apiResponseHeadersFor('https://app.halkyon.li')!
            .accessControlAllowMethods,
        isNotNull,
      );
    });

    test("keeps Serverpod's default without one: development", () {
      expect(apiResponseHeadersFor(null), isNull);
    });
  });

  group('webAppOriginOf', () {
    test("takes the web app's origin from WEB_APP_ORIGIN", () {
      expect(
        webAppOriginOf({'WEB_APP_ORIGIN': 'https://app.halkyon.li'}),
        'https://app.halkyon.li',
      );
    });

    test('takes it from SERVERPOD_ALLOWED_ORIGINS while a compose file '
        'before the change sets it alone, and prefers WEB_APP_ORIGIN', () {
      expect(
        webAppOriginOf({'SERVERPOD_ALLOWED_ORIGINS': 'https://old.example'}),
        'https://old.example',
      );
      expect(
        webAppOriginOf({
          'WEB_APP_ORIGIN': 'https://app.halkyon.li',
          'SERVERPOD_ALLOWED_ORIGINS': 'https://old.example',
        }),
        'https://app.halkyon.li',
      );
    });

    test('is null where neither is set, or set empty', () {
      expect(webAppOriginOf({}), isNull);
      expect(webAppOriginOf({'WEB_APP_ORIGIN': ''}), isNull);
    });
  });
}
