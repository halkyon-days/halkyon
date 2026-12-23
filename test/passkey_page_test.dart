import 'dart:io';

import 'package:test/test.dart';

import '../tool/src/passkey_page.dart';

/// The passkey page's script (Halkyon's ADR 0077, D6) is never committed.
void main() {
  test('the script is never committed', () {
    for (final path in [passkeyPageScript, ...passkeyPageHostScripts]) {
      final ignored = Process.runSync('git', ['check-ignore', '-q', path]);
      expect(ignored.exitCode, 0, reason: path);
    }
  });
}
