/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// The map this instance's workouts are drawn on (ADR 0030, D11, D22, D50),
/// as its operator sets it: a MapLibre style, its source's name and the
/// credit it asks for, and where the source says what it sees. OpenFreeMap
/// where nothing is set; the instance's own tiles where its maps sidecar runs.
abstract class MapSource
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  MapSource._({
    required this.name,
    required this.styleUrl,
    this.darkStyleUrl,
    required this.attribution,
    this.aboutUrl,
    this.tileKey,
  });

  factory MapSource({
    required String name,
    required String styleUrl,
    String? darkStyleUrl,
    required String attribution,
    String? aboutUrl,
    String? tileKey,
  }) = _MapSourceImpl;

  factory MapSource.fromJson(Map<String, dynamic> jsonSerialization) {
    return MapSource(
      name: jsonSerialization['name'] as String,
      styleUrl: jsonSerialization['styleUrl'] as String,
      darkStyleUrl: jsonSerialization['darkStyleUrl'] as String?,
      attribution: jsonSerialization['attribution'] as String,
      aboutUrl: jsonSerialization['aboutUrl'] as String?,
      tileKey: jsonSerialization['tileKey'] as String?,
    );
  }

  /// What the app names as drawing the map, as `OpenFreeMap`.
  String name;

  /// The MapLibre (Mapbox GL) style the vector tiles are drawn by; a
  /// provider's key may be in it, so only people signed in get it.
  String styleUrl;

  /// The style for the app's dark theme; null where the source has one
  /// alone (D50).
  String? darkStyleUrl;

  /// The credit the map shows, as the source's terms ask.
  String attribution;

  /// Where the source says what it keeps of those viewing its maps; null
  /// where the operator names nothing.
  String? aboutUrl;

  /// What each tile asks with, as `Authorization: Bearer`, where the tiles
  /// are the instance's own (D50): valid some 30 days, naming no one; null
  /// for every other source.
  String? tileKey;

  /// Returns a shallow copy of this [MapSource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MapSource copyWith({
    String? name,
    String? styleUrl,
    String? darkStyleUrl,
    String? attribution,
    String? aboutUrl,
    String? tileKey,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MapSource',
      'name': name,
      'styleUrl': styleUrl,
      if (darkStyleUrl != null) 'darkStyleUrl': darkStyleUrl,
      'attribution': attribution,
      if (aboutUrl != null) 'aboutUrl': aboutUrl,
      if (tileKey != null) 'tileKey': tileKey,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'MapSource',
      'name': name,
      'styleUrl': styleUrl,
      if (darkStyleUrl != null) 'darkStyleUrl': darkStyleUrl,
      'attribution': attribution,
      if (aboutUrl != null) 'aboutUrl': aboutUrl,
      if (tileKey != null) 'tileKey': tileKey,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MapSourceImpl extends MapSource {
  _MapSourceImpl({
    required String name,
    required String styleUrl,
    String? darkStyleUrl,
    required String attribution,
    String? aboutUrl,
    String? tileKey,
  }) : super._(
         name: name,
         styleUrl: styleUrl,
         darkStyleUrl: darkStyleUrl,
         attribution: attribution,
         aboutUrl: aboutUrl,
         tileKey: tileKey,
       );

  /// Returns a shallow copy of this [MapSource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MapSource copyWith({
    String? name,
    String? styleUrl,
    Object? darkStyleUrl = _Undefined,
    String? attribution,
    Object? aboutUrl = _Undefined,
    Object? tileKey = _Undefined,
  }) {
    return MapSource(
      name: name ?? this.name,
      styleUrl: styleUrl ?? this.styleUrl,
      darkStyleUrl: darkStyleUrl is String? ? darkStyleUrl : this.darkStyleUrl,
      attribution: attribution ?? this.attribution,
      aboutUrl: aboutUrl is String? ? aboutUrl : this.aboutUrl,
      tileKey: tileKey is String? ? tileKey : this.tileKey,
    );
  }
}
