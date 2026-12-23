import 'package:halkyone_halkyon_core/feature/studyset/model/license.dart';

/// Where a licence's text is, for a studyset's licence line: the deed of a
/// Creative Commons licence (`CC-BY-SA-4.0`, `CC-BY-NC-SA-3.0-US`,
/// `CC0-1.0`), SPDX's page of a few other well-known licences; null for one
/// it doesn't know, which then shows without a link.
Uri? licenseUrl(String license) {
  if (license == 'CC0-1.0') {
    return Uri.parse('https://creativecommons.org/publicdomain/zero/1.0/');
  }
  if (creativeCommonsLicense.firstMatch(license) case final match?) {
    final kind = match[1]!.toLowerCase();
    final version = match[2]!;
    final jurisdiction = switch (match[3]) {
      final code? => '${code.toLowerCase()}/',
      null => '',
    };
    return Uri.parse(
      'https://creativecommons.org/licenses/$kind/$version/$jurisdiction',
    );
  }
  if (_spdx.contains(license)) {
    return Uri.parse('https://spdx.org/licenses/$license.html');
  }
  return null;
}

/// Other licences content commonly comes under, by SPDX identifier.
const _spdx = {
  'MIT',
  'Apache-2.0',
  'BSD-3-Clause',
  'GPL-3.0-only',
  'GPL-3.0-or-later',
  'AGPL-3.0-only',
  'AGPL-3.0-or-later',
};
