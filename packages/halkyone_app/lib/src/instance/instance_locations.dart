import 'package:equatable/equatable.dart';

/// Where an instance keeps people's data and its backups, as its operator
/// says (`instance.basics()`): each `EU`, a country's code (ISO 3166-1
/// alpha-2, `DE`) or a subdivision's (ISO 3166-2, `US-CA`), in capitals, the
/// backups also [noBackups]; null where the instance says nothing. Where
/// the disks are, not which law governs.
final class const InstanceLocations({
  /// Where people's data is.
  final String? data,

  /// Where the backups are, or [noBackups].
  final String? backups,
}) with Equatable {
  /// What [backups] says of an instance keeping none.
  static const noBackups = 'none';

  /// The European Union's code, ISO 3166's reserved one.
  static const europeanUnion = 'EU';

  /// The country [place] is in: a subdivision's first two letters (`US` of
  /// `US-CA`), a country itself.
  static String countryOf(String place) => place.substring(0, 2);

  /// Whether [place] is a subdivision's code (ISO 3166-2, `US-CA`) rather
  /// than a country's or the European Union's.
  static bool isSubdivision(String place) => place.contains('-');

  @override
  List<Object?> get props => [data, backups];
}
