import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/license.dart';

void main() {
  test('a licence is kept in one spelling: known ones as known, Creative '
      'Commons by its identifier, anything else as typed', () {
    expect(canonicalLicense('Cc By 4.0'), 'CC-BY-4.0');
    expect(canonicalLicense('cc_by_sa'), 'CC-BY-SA-4.0');
    expect(canonicalLicense('mit'), 'MIT');
    expect(canonicalLicense('arr'), 'All Rights Reserved');
    expect(canonicalLicense('cc by-nc-sa 3.0 us'), 'CC-BY-NC-SA-3.0-US');
    expect(canonicalLicense('  My   own terms '), 'My own terms');
    expect(canonicalLicense('  '), isNull);
    expect(canonicalLicense(null), isNull);
  });

  test("words around a Creative Commons licence don't change it, and a "
      'name written out is read', () {
    expect(canonicalLicense('CC BY-SA 4.0 International'), 'CC-BY-SA-4.0');
    expect(canonicalLicense('CC BY 3.0 Unported'), 'CC-BY-3.0');
    expect(
      canonicalLicense(
        'Creative Commons Attribution-NonCommercial-ShareAlike 4.0 '
        'International Public License',
      ),
      'CC-BY-NC-SA-4.0',
    );
    expect(canonicalLicense('CC BY 3.0 IGO'), 'CC-BY-3.0-IGO');
    // 4.0 was never ported to a country.
    expect(canonicalLicense('CC BY 4.0 DE'), 'CC BY 4.0 DE');
  });

  test("a licence's meaning is never widened: GPL-3.0 is \"only\", and "
      'what says neither, or is no licence, stays as typed', () {
    expect(canonicalLicense('GPL-3.0'), 'GPL-3.0-only');
    expect(canonicalLicense('agpl 3.0'), 'AGPL-3.0-only');
    expect(canonicalLicense('GPL-3.0-or-later'), 'GPL-3.0-or-later');
    expect(canonicalLicense('GPLv3'), 'GPLv3');
    expect(canonicalLicense('public domain'), 'public domain');
  });

  test('an older or ported Creative Commons licence has a current version; '
      'a current one, or another licence, none', () {
    expect(newerCreativeCommons('CC-BY-NC-SA-3.0-US'), 'CC-BY-NC-SA-4.0');
    expect(newerCreativeCommons('CC-BY-2.0'), 'CC-BY-4.0');
    expect(newerCreativeCommons('CC-BY-SA-4.0'), isNull);
    expect(newerCreativeCommons('CC0-1.0'), isNull);
    expect(newerCreativeCommons('MIT'), isNull);
  });
}
