import 'dart:io';

import 'package:test/test.dart';

import '../text.dart';

/// Each app's certificate as its file in `tool/release/` pins it, the
/// release tool's way: the first line that isn't a comment.
String _pinned(String file) =>
    File('tool/release/$file')
        .readAsLinesSync()
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty && !line.startsWith('#'));

/// The apps' servers, each naming in its `HalkyonBase` the Android app its
/// `assetlinks.json` is about (ADR 0077, D10): the file naming it, the app's
/// package, and the file pinning the key its releases are signed with.
const _apps = {
  'halkyon': (
    'halkyone_halkyon_server/lib/src/auth/halkyon_base.dart',
    'one.halky.halkyon',
    'android-certificate.sha256',
  ),
  'myrmex': (
    'halkyone_myrmex_server/lib/src/myrmex_base.dart',
    'one.halky.myrmex',
    'todo-android-certificate.sha256',
  ),
  'taygete': (
    'halkyone_taygete_server/lib/src/taygete_base.dart',
    'one.halky.taygete',
    'taygete-android-certificate.sha256',
  ),
  'enhydra': (
    'halkyone_enhydra_server/lib/src/enhydra_base.dart',
    'one.halky.enhydra',
    'enhydra-android-certificate.sha256',
  ),
};

void main() {
  for (final MapEntry(key: id, value: (base, package, pin)) in _apps.entries) {
    test("$id's assetlinks.json names the app signed with the key its "
        'releases are signed with (ADR 0020, D9; ADR 0077, D10)', () {
      final source = File('apps/$id/$base').readTextSync();
      expect(source, contains("package: '$package'"));
      // The source writes it in two strings, one after the other.
      expect(
        source.replaceAll(RegExp(r"'\s+'"), ''),
        contains("'${_pinned(pin)}'"),
      );
      // Colon-separated upper-case hex, as Android's verifier compares it.
      expect(_pinned(pin), matches(RegExp(r'^([0-9A-F]{2}:){31}[0-9A-F]{2}$')));
    });
  }
}
