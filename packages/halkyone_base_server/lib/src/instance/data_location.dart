import 'dart:io';

/// What [backupLocation] says of an instance keeping no backups.
const noBackups = 'none';

/// Where this instance keeps people's data, as its operator says
/// (`DATA_LOCATION`, decided 2026-10-18): `EU`, a country's code (ISO 3166-1
/// alpha-2, `DE`) or, more precisely, a subdivision's (ISO 3166-2, `US-CA`,
/// `DE-BY`; decided 2026-10-19). Where the disks are, not which law governs:
/// an operator living elsewhere is bound by their own country's courts too.
/// Null where the operator says nothing.
String? dataLocation() =>
    dataLocationFrom(Platform.environment['DATA_LOCATION']);

/// Where this instance keeps its backups, as its operator says
/// (`BACKUP_LOCATION`): as [dataLocation], or [noBackups].
String? backupLocation() =>
    backupLocationFrom(Platform.environment['BACKUP_LOCATION']);

/// [value] as a location, in capitals: a country's two letters, or a
/// subdivision's code, the country's two letters, a hyphen and one to three
/// letters or digits (`US-CA`, `FR-75`); null for anything else. The
/// European Union has no subdivisions.
String? dataLocationFrom(String? value) {
  final code = value?.trim().toUpperCase();
  return code != null && _location.hasMatch(code) && !code.startsWith('EU-')
      ? code
      : null;
}

final _location = RegExp(r'^[A-Z]{2}(-[A-Z0-9]{1,3})?$');

/// [value] as the backups' location: as [dataLocationFrom], or [noBackups].
String? backupLocationFrom(String? value) =>
    value?.trim().toLowerCase() == noBackups
    ? noBackups
    : dataLocationFrom(value);
