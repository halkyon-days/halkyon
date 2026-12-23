import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:test/test.dart';

/// The code that pairs an editor with Halkyon (Halkyon's ADR 0082, D7).
void main() {
  test('read back as it is shown, however it was copied: the same key and '
      'id', () {
    for (var i = 0; i < 200; i++) {
      final code = PairingCode.random();
      final shown = '$code';
      expect(shown, matches(RegExp(r'^([0-9A-Z]{5}-){5}[0-9A-Z]$')));
      for (final copied in [
        shown,
        shown.toLowerCase(),
        shown.replaceAll('-', ''),
        ' ${shown.replaceAll('-', ' ')}\n',
        shown.replaceAll('0', 'O').replaceAll('1', 'l'),
      ]) {
        final read = PairingCode.tryParse(copied);
        expect(read?.key, code.key);
        expect(read?.id, code.id);
      }
    }
  });

  test('every code has a key of its own, which its id says nothing of', () {
    final one = PairingCode.random();
    final other = PairingCode.random();
    expect(one.key, hasLength(32));
    expect(one.id, hasLength(8));
    expect(one.key, isNot(other.key));
    expect(one.id, isNot(other.id));
    expect(one.key.sublist(0, 8), isNot(one.id));
  });

  test('what is no code is none: too short, too long, a letter Base32 '
      'leaves out, bits beyond its end', () {
    const zeros = '00000-00000-00000-00000-00000-0';
    expect(PairingCode.tryParse(zeros), isNotNull);
    for (final text in [
      '',
      'hello',
      zeros.substring(1),
      '${zeros}0',
      zeros.replaceFirst('0', 'U'),
      '00000-00000-00000-00000-00000-1',
    ]) {
      expect(PairingCode.tryParse(text), isNull, reason: text);
    }
  });
}
