/// Licences known to allow passing content on, as a published studyset's
/// releases are (ADR 0005, rule 3), by their SPDX identifiers in capitals.
/// The instance decides with its own copy of these rules; this only tells
/// the person beforehand.
const _open = {
  'CC0-1.0',
  'CC-PDDC',
  'CC-PDM-1.0',
  'PDDL-1.0',
  'UNLICENSE',
  'PUBLIC DOMAIN',
  'ODC-BY-1.0',
  'ODBL-1.0',
  'MIT',
  'MIT-0',
  'ISC',
  '0BSD',
  'BSD-2-CLAUSE',
  'BSD-3-CLAUSE',
  'APACHE-2.0',
  'MPL-2.0',
  'EUPL-1.2',
  'ZLIB',
};

/// Every Creative Commons licence with attribution, any version or port.
final _creativeCommons = RegExp(
  r'^CC-BY(-NC)?(-SA|-ND)?-\d\.\d(-[A-Z]{2,3})?$',
  caseSensitive: false,
);

/// The GNU licences, any version, only or or later.
final _gnu = RegExp(
  r'^((A|L)?GPL-[23]\.[01]|GFDL-1\.[123](-NO)?(-INVARIANTS)?)-(ONLY|OR-LATER)$',
  caseSensitive: false,
);

/// Whether [license] allows publishing a studyset under it.
bool allowsPublishing(String? license) => switch (license?.trim()) {
  null || '' => false,
  final license =>
    _open.contains(license.toUpperCase()) ||
        _creativeCommons.hasMatch(license) ||
        _gnu.hasMatch(license),
};

/// Whether [license] forbids passing on adaptations (Creative Commons' "no
/// derivatives"): learners may change their own copies, but no suggestion
/// can be taken into the original.
bool forbidsAdaptations(String license) =>
    _creativeCommons.firstMatch(license.trim())?[2]?.toUpperCase() == '-ND';
