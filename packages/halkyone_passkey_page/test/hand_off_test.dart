import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:test/test.dart';

/// What the app hands the page in the address's fragment, and what the page
/// hands back sealed (Halkyon's ADR 0077, D11).
void main() {
  final key = Uint8List.fromList(List.generate(32, (i) => i));
  final handOff = HandOff(
    kind: HandOffKind.get,
    options: {
      'challenge': 'AAEC',
      'rpId': 'myrmex.li',
    },
    port: 41234,
    publicKey: key,
    state: 'a-random-state',
  );

  test('the page on the instance, the hand-off in its fragment alone', () {
    final page = handOff.pageOn(Uri.parse('https://myrmex.li/'));
    expect(page.origin, 'https://myrmex.li');
    expect(page.path, pagePath);
    expect(page.query, isEmpty);
    final read = HandOff.ofFragment(page.fragment);
    expect(read.kind, HandOffKind.get);
    expect(read.options, handOff.options);
    expect(read.port, 41234);
    expect(read.publicKey, key);
    expect(read.state, 'a-random-state');
    expect(read.loopback.toString(), 'http://127.0.0.1:41234/hand-back');
  });

  test('what is no hand-off is refused: not base64, not JSON, a field '
      'missing or wrong', () {
    String fragment(Map<String, Object?> json) =>
        toBase64Url(utf8.encode(jsonEncode(json)));
    final good = {
      'v': 1,
      'kind': 'create',
      'options': <String, Object?>{},
      'port': 1,
      'key': toBase64Url(key),
      'state': 's',
    };
    expect(HandOff.ofFragment(fragment(good)).kind, HandOffKind.create);
    for (final bad in [
      '',
      '%%%',
      toBase64Url(utf8.encode('not json')),
      fragment({...good, 'v': 2}),
      fragment({...good, 'kind': 'delete'}),
      fragment({...good, 'port': 0}),
      fragment({...good, 'port': 70000}),
      fragment({...good, 'key': toBase64Url(Uint8List(31))}),
      fragment({...good, 'state': ''}),
      fragment({...good}..remove('options')),
    ]) {
      expect(() => HandOff.ofFragment(bad), throwsFormatException, reason: bad);
    }
  });

  test('a hand-back: an answer, or a refusal with what it says', () {
    final answer = HandBack.of(
      const HandBackAnswer('{"id":"abc","type":"public-key"}').toBytes(),
    );
    expect(
      jsonDecode((answer as HandBackAnswer).responseJson),
      {'id': 'abc', 'type': 'public-key'},
    );
    final refused = HandBack.of(
      const HandBackRefused(HandBackRefusal.failed, 'SecurityError').toBytes(),
    );
    expect((refused as HandBackRefused).reason, HandBackRefusal.failed);
    expect(refused.message, 'SecurityError');
    final plain = HandBack.of(
      const HandBackRefused(HandBackRefusal.noPrf).toBytes(),
    ) as HandBackRefused;
    expect((plain.reason, plain.message), (HandBackRefusal.noPrf, null));
    for (final bad in ['', '[]', '{"refusal":"lost"}', '{"response":1}']) {
      expect(() => HandBack.of(utf8.encode(bad)), throwsFormatException);
    }
  });
}
