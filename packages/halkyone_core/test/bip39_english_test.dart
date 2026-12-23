import 'package:crypto/crypto.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

void main() {
  test("the word list is BIP-39's English list: 2,048 words, sorted, each "
      'once', () {
    expect(bip39English, hasLength(2048));
    expect(bip39English.toSet(), hasLength(2048));
    expect([...bip39English]..sort(), bip39English);
    // The SHA-256 of english.txt, a word a line.
    expect(
      sha256.convert('${bip39English.join('\n')}\n'.codeUnits).toString(),
      '2f5eed53a4727b4bf8880d8f3f199efc90e58503646d9ff8eff3a2ed3b24dbda',
    );
  });

  test('no two words begin with the same four letters', () {
    expect(
      bip39English
          .map((word) => word.substring(0, word.length.clamp(0, 4)))
          .toSet(),
      hasLength(2048),
    );
  });
}
