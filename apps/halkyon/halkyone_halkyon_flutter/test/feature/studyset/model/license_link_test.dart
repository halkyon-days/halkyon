import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/license_link.dart';

void main() {
  test('links a Creative Commons licence to its deed', () {
    expect(
      licenseUrl('CC-BY-SA-4.0'),
      Uri.parse('https://creativecommons.org/licenses/by-sa/4.0/'),
    );
    expect(
      licenseUrl('CC-BY-NC-SA-3.0-US'),
      Uri.parse('https://creativecommons.org/licenses/by-nc-sa/3.0/us/'),
    );
    expect(
      licenseUrl('CC0-1.0'),
      Uri.parse('https://creativecommons.org/publicdomain/zero/1.0/'),
    );
  });

  test("links other well-known licences to SPDX's page", () {
    expect(
      licenseUrl('MIT'),
      Uri.parse('https://spdx.org/licenses/MIT.html'),
    );
    expect(
      licenseUrl('AGPL-3.0-or-later'),
      Uri.parse('https://spdx.org/licenses/AGPL-3.0-or-later.html'),
    );
  });

  test('links nothing it does not know', () {
    expect(licenseUrl('All Rights Reserved'), isNull);
    expect(licenseUrl('My own licence'), isNull);
  });
}
