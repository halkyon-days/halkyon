import 'dart:convert';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/passkey/passkeys.dart';
import 'package:test/test.dart';

const AndroidApp _app = (
  package: 'one.halky.halkyon',
  certificateSha256:
      '27:E2:43:FC:BD:C8:26:FF:98:AB:7D:BB:10:43:6C:98:'
      'C3:BE:A2:4B:2A:01:5E:94:E4:CF:C7:D1:FC:2A:00:6C',
  opensLinks: true,
);

void main() {
  test('passkeys answer the host, from its origin, its web app and its '
      'Android app', () {
    final party = relyingPartyFor(
      'https://learn.example.org/',
      name: 'Halkyon',
      androidApp: _app,
      webApp: 'https://app.learn.example.org',
    );
    expect(party.id, 'learn.example.org');
    expect(party.origins, [
      'https://learn.example.org',
      'https://app.learn.example.org',
      'android:apk-key-hash:J-JD_L3IJv-Yq327EENsmMO-oksqAV6U5M_H0fwqAGw',
    ]);
  });

  test('a web app on another host is none of its origins, one that only '
      'ends alike neither', () {
    for (final webApp in [
      'https://example.org',
      'https://evillearn.example.org',
    ]) {
      expect(
        relyingPartyFor(
          'https://learn.example.org/',
          name: 'Halkyon',
          webApp: webApp,
        ).origins,
        ['https://learn.example.org'],
      );
    }
  });

  test("assetlinks.json names the app's releases, and its links where it "
      'opens them', () {
    final links = jsonDecode(assetLinks(_app)) as List<Object?>;
    expect(links.single, {
      'relation': [
        'delegate_permission/common.get_login_creds',
        'delegate_permission/common.handle_all_urls',
      ],
      'target': {
        'namespace': 'android_app',
        'package_name': 'one.halky.halkyon',
        'sha256_cert_fingerprints': [_app.certificateSha256],
      },
    });
    expect(
      assetLinks((
        package: _app.package,
        certificateSha256: _app.certificateSha256,
        opensLinks: false,
      )),
      isNot(contains('handle_all_urls')),
    );
  });
}
