import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

void main() {
  test('a licence allows adapting unless it says NoDerivatives, and using '
      'commercially unless it says NonCommercial, any version or port', () {
    for (final (license, adapt, commercial) in [
      ('CC-BY-4.0', true, true),
      ('cc-by-sa-4.0', true, true),
      ('CC-BY-ND-4.0', false, true),
      ('CC-BY-NC-SA-3.0-DE', true, false),
      ('CC-BY-NC-ND-4.0', false, false),
      ('CC0-1.0', true, true),
      ('Public domain', true, true),
    ]) {
      expect(LicenseUse.adapt.allowedBy(license), adapt, reason: license);
      expect(
        LicenseUse.commercial.allowedBy(license),
        commercial,
        reason: license,
      );
    }
  });
}
