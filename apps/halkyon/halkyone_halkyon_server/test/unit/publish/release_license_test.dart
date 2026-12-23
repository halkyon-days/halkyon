import 'package:halkyone_halkyon_server/src/publish/release_license.dart';
import 'package:test/test.dart';

void main() {
  test('licences that allow passing content on allow publishing', () {
    for (final license in [
      'CC0-1.0',
      'Public domain',
      'CC-BY-4.0',
      'CC-BY-SA-3.0-US',
      'CC-BY-NC-SA-4.0',
      'CC-BY-ND-4.0',
      'cc-by-nc-nd-4.0',
      'ODbL-1.0',
      'GFDL-1.3-no-invariants-or-later',
      'GPL-3.0-or-later',
      'AGPL-3.0-only',
      'MIT',
      'Apache-2.0',
    ]) {
      expect(allowsPublishing(license), isTrue, reason: license);
    }
  });

  test('no licence, all rights reserved, or one not known to be open '
      "doesn't", () {
    for (final license in [
      null,
      '',
      ' ',
      'All Rights Reserved',
      'GPLv3',
      'Proprietary',
      'CC-BY',
      'CC-SA-1.0',
    ]) {
      expect(allowsPublishing(license), isFalse, reason: license);
    }
  });

  test('ShareAlike and copyleft licences keep adaptations under them', () {
    for (final license in [
      'CC-BY-SA-4.0',
      'CC-BY-NC-SA-3.0-US',
      'GPL-3.0-or-later',
      'GFDL-1.3-only',
      'ODbL-1.0',
    ]) {
      expect(keepsAdaptations(license), isTrue, reason: license);
    }
    for (final license in ['CC-BY-4.0', 'CC0-1.0', 'MIT', 'CC-BY-ND-4.0']) {
      expect(keepsAdaptations(license), isFalse, reason: license);
    }
  });

  test('"no derivatives" forbids passing on adaptations', () {
    expect(forbidsAdaptations('CC-BY-ND-4.0'), isTrue);
    expect(forbidsAdaptations('CC-BY-NC-ND-3.0-DE'), isTrue);
    expect(forbidsAdaptations('CC-BY-SA-4.0'), isFalse);
    expect(forbidsAdaptations('MIT'), isFalse);
  });
}
