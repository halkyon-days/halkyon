import 'package:halkyone_content/halkyone_content.dart';
import 'package:test/test.dart';

void main() {
  test('the token to join is read from a link, or alone; nothing pasted is '
      'none', () {
    for (final pasted in [
      'https://halkyon.li/join/abc123?from=chat',
      'https://halkyon.li/join/abc123/',
      '  abc123 ',
    ]) {
      expect(joinTokenOf(pasted), 'abc123');
    }
    // they hold `_` and `-` (ADR 0044, D39)
    expect(joinTokenOf(' learn.halkyon.eu/join/abc_D-9?utm=1 '), 'abc_D-9');
    expect(joinTokenOf('  '), isNull);
    expect(joinTokenOf('https://halkyon.li/join/'), isNull);
  });
}
