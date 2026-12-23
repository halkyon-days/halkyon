/// Licences content commonly comes under, as a studyset keeps them: SPDX
/// identifiers, and "All Rights Reserved", which has none but marks content
/// not licensed to anyone. They are the licence field's suggestions; any
/// other licence is kept as typed.
const knownLicenses = [
  'CC0-1.0',
  'CC-BY-4.0',
  'CC-BY-SA-4.0',
  'CC-BY-NC-4.0',
  'CC-BY-NC-SA-4.0',
  'CC-BY-ND-4.0',
  'CC-BY-NC-ND-4.0',
  'MIT',
  'Apache-2.0',
  'BSD-3-Clause',
  'GPL-3.0-or-later',
  'AGPL-3.0-or-later',
  'All Rights Reserved',
];

/// Short names and spellings that don't become a known licence by folding
/// alone ([_fold]): a Creative Commons licence without a version means the
/// current one. `GPL-3.0` and `AGPL-3.0` are SPDX's older identifiers for
/// "only" that version, never "or later", which would grant more than the
/// holder chose; `GPLv3` doesn't say which, and "public domain" isn't a
/// licence (CC0 is the holder waiving theirs), so both stay as typed.
const _aliases = {
  'CC0': 'CC0-1.0',
  'CC-BY': 'CC-BY-4.0',
  'CC-BY-SA': 'CC-BY-SA-4.0',
  'CC-BY-NC': 'CC-BY-NC-4.0',
  'CC-BY-NC-SA': 'CC-BY-NC-SA-4.0',
  'CC-BY-ND': 'CC-BY-ND-4.0',
  'CC-BY-NC-ND': 'CC-BY-NC-ND-4.0',
  'APACHE-2': 'Apache-2.0',
  'GPL-3.0': 'GPL-3.0-only',
  'GPL-3.0-ONLY': 'GPL-3.0-only',
  'AGPL-3.0': 'AGPL-3.0-only',
  'AGPL-3.0-ONLY': 'AGPL-3.0-only',
  'ARR': 'All Rights Reserved',
};

final _byFolded = {
  for (final license in knownLicenses) _fold(license): license,
  ..._aliases,
};

/// [raw] in capitals, every run of spaces, underscores and hyphens one
/// hyphen: `cc by_sa 4.0` and `CC-BY-SA-4.0` fold alike.
String _fold(String raw) => raw
    .trim()
    .toUpperCase()
    .replaceAll(RegExp(r'[\s_-]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// A Creative Commons licence by its SPDX identifier: its kind, version
/// and the jurisdiction it was ported to (`US`, `IGO`), which licences
/// before 4.0 may have.
final creativeCommonsLicense = RegExp(
  r'^CC-(BY(?:-NC)?(?:-SA|-ND)?)-(\d\.\d)(?:-([A-Z]{2,3}))?$',
);

/// [folded] with the words people write around a Creative Commons licence
/// as the identifier spells them: `Creative Commons Attribution-ShareAlike
/// 4.0 International` is `CC-BY-SA-4.0`.
String _ccWords(String folded) => folded
    .replaceAll(RegExp('^CREATIVE-COMMONS-'), 'CC-')
    .replaceAll('ATTRIBUTION', 'BY')
    .replaceAll('NONCOMMERCIAL', 'NC')
    .replaceAll('NON-COMMERCIAL', 'NC')
    .replaceAll('SHAREALIKE', 'SA')
    .replaceAll('SHARE-ALIKE', 'SA')
    .replaceAll(RegExp('NODERIVATIVES|NODERIVS|NO-DERIVATIVES'), 'ND')
    .replaceAll(
      RegExp(r'(-(INTERNATIONAL|UNPORTED|GENERIC|DEED|LICEN[CS]E|PUBLIC))+$'),
      '',
    );

/// [raw] as a studyset keeps it: a known licence in its own spelling
/// (`Cc By 4.0` is `CC-BY-4.0`), any Creative Commons licence by its SPDX
/// identifier (`cc by-nc-sa 3.0 us` is `CC-BY-NC-SA-3.0-US`), and anything
/// else as typed, spaces tidied; null for nothing.
String? canonicalLicense(String? raw) {
  final tidy = raw?.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '';
  if (tidy.isEmpty) {
    return null;
  }
  final folded = _fold(tidy);
  final cc = _ccWords(folded);
  return _byFolded[folded] ??
      _byFolded[cc] ??
      (_isCreativeCommons(cc) ? cc : tidy);
}

/// Whether [license] is a Creative Commons licence that exists: 4.0 was
/// never ported to a jurisdiction.
bool _isCreativeCommons(String license) =>
    switch (creativeCommonsLicense.firstMatch(license)) {
      null => false,
      final match => match[2] != '4.0' || match[3] == null,
    };

/// The current version of the Creative Commons licence [license] when it
/// is an older one or one ported to a country (`CC-BY-NC-SA-4.0` for
/// `CC-BY-NC-SA-3.0-US`); null when it is current, or not Creative Commons.
String? newerCreativeCommons(String license) {
  final match = creativeCommonsLicense.firstMatch(license);
  if (match == null || (match[2] == '4.0' && match[3] == null)) {
    return null;
  }
  return 'CC-${match[1]}-4.0';
}

/// The earliest copyright year the licence's year takes.
const earliestLicenseYear = 1000;

/// A studyset's licence as a whole: the licence, who holds the rights, and
/// the copyright year; each null when not given.
typedef StudysetLicense = ({String? license, String? holder, int? year});
