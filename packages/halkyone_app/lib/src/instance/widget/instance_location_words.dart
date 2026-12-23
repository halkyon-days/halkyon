import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/instance/european_union.dart';
import 'package:halkyone_app/src/instance/instance_locations.dart';

/// Where [locations] says an instance keeps people's data and its backups,
/// in words, the countries and subdivisions by their [names] (by code; one
/// without goes by its code): "Data and backups: European Union", else a
/// line each, "Data: Bavaria, Germany (EU)" over "Backups: Switzerland" or
/// "No backups"; null where it says nothing. A subdivision is named with
/// its country, and a member of the European Union says so, as the Union's
/// law applies there too (decided 2026-10-19). Labels rather than sentences,
/// since "in" would need the article some countries take (in the
/// Netherlands, in der Schweiz).
String? instanceLocationWords(
  HalkyonAppLocalizations l10n,
  InstanceLocations locations,
  Map<String, String> names,
) {
  String place(String code) {
    if (code == InstanceLocations.europeanUnion) {
      return l10n.instanceEuropeanUnion;
    }
    final country = InstanceLocations.countryOf(code);
    final countryName = names[country] ?? country;
    final inCountry = europeanUnionMembers.contains(country)
        ? l10n.instanceCountryInEu(countryName)
        : countryName;
    return code == country
        ? inCountry
        : l10n.instanceSubdivisionOf(names[code] ?? code, inCountry);
  }

  final InstanceLocations(:data, :backups) = locations;
  if (data != null && data == backups) {
    return l10n.instanceDataAndBackupsIn(place(data));
  }
  final lines = [
    if (data != null) l10n.instanceDataIn(place(data)),
    if (backups == InstanceLocations.noBackups)
      l10n.instanceNoBackups
    else if (backups != null)
      l10n.instanceBackupsIn(place(backups)),
  ];
  return lines.isEmpty ? null : lines.join('\n');
}
