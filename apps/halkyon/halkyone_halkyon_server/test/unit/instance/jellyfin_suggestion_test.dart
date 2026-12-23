import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_server/src/instance/jellyfin_suggestion.dart';
import 'package:halkyone_halkyon_server/src/instance/public_suffix.dart';
import 'package:test/test.dart';

void main() {
  group('The public suffix list', () {
    // A few rules as the list writes them, of each kind.
    final suffixes = PublicSuffixList.parse('''
// A comment, and an empty line below.

eu
li
uk
co.uk
org
duckdns.org
*.ck
!www.ck
''');

    test('tells the domain registered for a host', () {
      expect(suffixes.registrableDomain('learn.halkyon.eu'), 'halkyon.eu');
      expect(suffixes.registrableDomain('halkyon.li'), 'halkyon.li');
      expect(suffixes.registrableDomain('Learn.Halkyon.EU'), 'halkyon.eu');
    });

    test('knows suffixes of two labels, private ones too: no foreign '
        'jellyfin.co.uk for an instance at example.co.uk', () {
      expect(suffixes.registrableDomain('example.co.uk'), 'example.co.uk');
      expect(
        suffixes.registrableDomain('learn.example.co.uk'),
        'example.co.uk',
      );
      expect(
        suffixes.registrableDomain('halkyon.duckdns.org'),
        'halkyon.duckdns.org',
      );
    });

    test('follows wildcards and their exceptions', () {
      expect(suffixes.registrableDomain('a.b.ck'), 'a.b.ck');
      expect(suffixes.registrableDomain('www.ck'), 'www.ck');
    });

    test('has no registered domain for a suffix, a single name or an '
        'address', () {
      expect(suffixes.registrableDomain('co.uk'), isNull);
      expect(suffixes.registrableDomain('localhost'), isNull);
      expect(suffixes.registrableDomain('192.168.1.10'), isNull);
      expect(suffixes.registrableDomain('::1'), isNull);
      expect(suffixes.registrableDomain(''), isNull);
    });

    test("Mozilla's list as the server holds it reads", () {
      final list = PublicSuffixList.read();
      expect(list.registrableDomain('learn.halkyon.eu'), 'halkyon.eu');
      expect(list.registrableDomain('learn.example.co.uk'), 'example.co.uk');
      expect(list.registrableDomain('me.github.io'), 'me.github.io');
    });
  });

  group("The instance's Jellyfin server", () {
    final suffixes = PublicSuffixList.parse('eu\nli\n');
    final asked = <Uri>[];
    setUp(asked.clear);

    JellyfinSuggestion suggestion({
      String? configured,
      String? host = 'learn.halkyon.eu',
      bool answers = true,
    }) => JellyfinSuggestion(
      configured: configured,
      host: host,
      suffixes: () => suffixes,
      answersAsJellyfin: (address) async {
        asked.add(address);
        return answers;
      },
    );

    test("is the operator's, as set, asking nothing", () async {
      final found = suggestion(configured: 'https://media.example.org/');

      expect(found.url, Uri.parse('https://media.example.org/'));
      await found.look();
      expect(asked, isEmpty);
    });

    test('is none when the operator set it to none', () async {
      final found = suggestion(configured: 'none');

      await found.look();
      expect(found.url, isNull);
      expect(asked, isEmpty);
    });

    test('set empty, as Compose passes an unset one, it is looked for as '
        'unset', () async {
      final found = suggestion(configured: '');

      await found.look();
      expect(found.url, Uri.parse('https://jellyfin.halkyon.eu/'));
    });

    test('else jellyfin. on the domain registered for the instance, once it '
        'answers as a Jellyfin server', () async {
      final found = suggestion();
      expect(found.url, isNull);

      await found.look();

      expect(asked, [Uri.parse('https://jellyfin.halkyon.eu/')]);
      expect(found.url, Uri.parse('https://jellyfin.halkyon.eu/'));
    });

    test('is none where nothing answers so, and none for an instance on '
        'localhost', () async {
      final silent = suggestion(answers: false);
      await silent.look();
      expect(silent.url, isNull);

      asked.clear();
      final local = suggestion(host: 'localhost');
      await local.look();
      expect(local.url, isNull);
      expect(asked, isEmpty);
    });

    test('looks again an hour after, as it is asked for', () async {
      var now = DateTime.utc(2026, 10, 13, 22);
      await withClock(Clock(() => now), () async {
        final found = suggestion();
        await found.look();
        found.url;
        expect(asked, hasLength(1));

        now = now.add(const Duration(minutes: 59));
        found.url;
        expect(asked, hasLength(1));

        now = now.add(const Duration(minutes: 2));
        found.url;
        await Future<void>.delayed(Duration.zero);
        expect(asked, hasLength(2));
      });
    });
  });

  group('Whether an address answers as a Jellyfin server', () {
    late HttpServer server;
    late Uri address;
    var product = 'Jellyfin Server';
    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      address = Uri.parse('http://127.0.0.1:${server.port}/');
      server.listen((request) {
        if (request.uri.path == '/System/Info/Public') {
          request.response
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'ProductName': product, 'Version': '12.2.0'}));
        } else {
          request.response.statusCode = HttpStatus.notFound;
        }
        unawaited(request.response.close());
      });
    });
    tearDown(() => server.close(force: true));

    test('it does when its public information names Jellyfin', () async {
      product = 'Jellyfin Server';
      expect(await answersAsJellyfin(address), isTrue);
    });

    test('anything else does not', () async {
      product = 'Emby Server';
      expect(await answersAsJellyfin(address), isFalse);
      expect(
        await answersAsJellyfin(address.resolve('elsewhere/')),
        isFalse,
      );
      await server.close(force: true);
      expect(await answersAsJellyfin(address), isFalse);
    });
  });
}
