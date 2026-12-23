import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The page of the web app and of the reading companion loads sodium.js
/// itself (Halkyon's ADR 0046: sodium "loaded by the page"): the sealed
/// content is opened on the page, and the sodium package waits there for
/// sodium.js to set its global, for ever if it never comes. Only the crypto
/// worker loaded it, so a person with keys never got past the loading
/// screen (the developer's Firefox, 29 Nov 2026).
void main() {
  final page = File('web/index.html').readAsStringSync();

  test('loads sodium.js beside it', () {
    expect(page, contains('<script src="sodium.js"'));
  });

  test('loads it before Flutter starts, so it is there when a person '
      'signs in', () {
    expect(
      page.indexOf('src="sodium.js"'),
      lessThan(page.indexOf('src="flutter_bootstrap.js"')),
    );
  });
}
