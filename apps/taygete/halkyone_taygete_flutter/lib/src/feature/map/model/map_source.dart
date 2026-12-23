import 'package:equatable/equatable.dart';

/// The map this instance's workouts are drawn on (ADR 0030, D11, D22, D50),
/// as its operator sets it: a MapLibre style, its source's name and the
/// credit it asks for, and where the source says what it sees. OpenFreeMap
/// where nothing is set; the instance's own tiles where its maps sidecar
/// runs.
///
/// The app's own since ADR 0080 (D3), where it had been Serverpod's
/// generated model; its JSON is that model's, so a `map_source.json` a
/// device kept still reads (the `__className__` it wrote ignored).
final class const MapSource({
  /// What the app names as drawing the map, as `OpenFreeMap`.
  required final String name,

  /// The MapLibre (Mapbox GL) style the vector tiles are drawn by; a
  /// provider's key may be in it, so only people signed in get it.
  required final String styleUrl,

  /// The style for the app's dark theme; null where the source has one
  /// alone (D50).
  final String? darkStyleUrl,

  /// The credit the map shows, as the source's terms ask.
  required final String attribution,

  /// Where the source says what it keeps of those viewing its maps; null
  /// where the operator names nothing.
  final String? aboutUrl,

  /// What each tile asks with, as `Authorization: Bearer`, where the tiles
  /// are the instance's own (D50): valid some 30 days, naming no one; null
  /// for every other source.
  final String? tileKey,
}) with Equatable {
  factory fromJson(Map<String, dynamic> json) => MapSource(
    name: json['name'] as String,
    styleUrl: json['styleUrl'] as String,
    darkStyleUrl: json['darkStyleUrl'] as String?,
    attribution: json['attribution'] as String,
    aboutUrl: json['aboutUrl'] as String?,
    tileKey: json['tileKey'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'styleUrl': styleUrl,
    'darkStyleUrl': ?darkStyleUrl,
    'attribution': attribution,
    'aboutUrl': ?aboutUrl,
    'tileKey': ?tileKey,
  };

  @override
  List<Object?> get props => [
    name,
    styleUrl,
    darkStyleUrl,
    attribution,
    aboutUrl,
    tileKey,
  ];
}
