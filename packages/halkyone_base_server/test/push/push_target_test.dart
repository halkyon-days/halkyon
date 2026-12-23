import 'dart:io';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/push/push_target.dart';
import 'package:test/test.dart';

/// Where the server may push (Halkyon's ADR 0054, D10): public https
/// addresses alone, and the operator's distributors where named.
void main() {
  /// A resolver answering [addresses] for every name.
  Resolve answering(List<String> addresses) =>
      (host) async => [for (final a in addresses) InternetAddress(a)];

  Future<InternetAddress> check(
    String url, {
    List<String> answers = const ['159.69.1.1'],
    Set<String> allowed = const {},
  }) => checkedPushTarget(
    Uri.parse(url),
    allowedHosts: allowed,
    resolve: answering(answers),
  );

  Matcher refused(PushAddressRefusal reason) => throwsA(
    isA<PushAddressRefusedException>().having(
      (e) => e.reason,
      'reason',
      reason,
    ),
  );

  test('a public https address is pushed to, at the address checked', () async {
    expect(
      await check('https://ntfy.sh/upAbC?up=1'),
      InternetAddress('159.69.1.1'),
    );
    expect(
      await check('https://ntfy.sh:443/upAbC', answers: ['2a01:4f8::1']),
      InternetAddress('2a01:4f8::1'),
    );
  });

  test('http, another port, or a user in the URL is refused', () async {
    for (final url in [
      'http://ntfy.sh/up',
      'https://ntfy.sh:8443/up',
      'https://me:secret@ntfy.sh/up',
      'ftp://ntfy.sh/up',
      'https:///up',
      'not a url',
    ]) {
      await expectLater(check(url), refused(PushAddressRefusal.notHttps));
    }
  });

  test('a name with no address, or any one not public, is refused', () async {
    for (final answers in [
      <String>[],
      ['127.0.0.1'],
      ['10.0.0.5'],
      ['172.16.0.1'],
      ['192.168.1.1'],
      ['169.254.169.254'],
      ['100.64.0.1'],
      ['0.0.0.0'],
      ['224.0.0.1'],
      ['255.255.255.255'],
      ['192.0.2.1'],
      ['::1'],
      ['::'],
      ['::ffff:192.168.1.1'],
      ['64:ff9b::a00:1'],
      ['fe80::1'],
      ['fd00::1'],
      ['ff02::1'],
      ['2001:db8::1'],
      ['2002:c0a8:101::1'],
      // One public among them doesn't make the others so.
      ['159.69.1.1', '192.168.1.1'],
    ]) {
      await expectLater(
        check('https://ntfy.sh/up', answers: answers),
        refused(PushAddressRefusal.notPublic),
        reason: '$answers',
      );
    }
  });

  test('an address literal is checked as itself', () async {
    await expectLater(
      check('https://192.168.1.1/up'),
      refused(PushAddressRefusal.notPublic),
    );
    await expectLater(
      check('https://[::1]/up'),
      refused(PushAddressRefusal.notPublic),
    );
    expect(await check('https://159.69.1.1/up'), InternetAddress('159.69.1.1'));
  });

  test(
    "the operator's distributors alone, where named, whatever the case",
    () async {
      final allowed = {'ntfy.sh', 'push.example.org'};
      expect(
        await check('https://NTFY.sh/up', allowed: allowed),
        InternetAddress('159.69.1.1'),
      );
      await expectLater(
        check('https://ntfy.example.net/up', allowed: allowed),
        refused(PushAddressRefusal.distributorNotAllowed),
      );
      // A subdomain is another host.
      await expectLater(
        check('https://evil.ntfy.sh/up', allowed: allowed),
        refused(PushAddressRefusal.distributorNotAllowed),
      );
      // Named, yet private: still refused.
      await expectLater(
        check('https://ntfy.sh/up', allowed: allowed, answers: ['10.0.0.1']),
        refused(PushAddressRefusal.notPublic),
      );
    },
  );

  test('PUSH_DISTRIBUTORS lists hosts by commas or spaces', () {
    expect(pushDistributorsFrom(null), isEmpty);
    expect(pushDistributorsFrom('  '), isEmpty);
    expect(
      pushDistributorsFrom('ntfy.sh, Push.Example.org  up.example.net'),
      {'ntfy.sh', 'push.example.org', 'up.example.net'},
    );
  });
}
