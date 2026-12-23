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

/// A place found by the instance's search (ADR 0030, D50): what the planner
/// lists and makes a waypoint of.
abstract class Place
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Place._({
    required this.name,
    this.detail,
    required this.kind,
    required this.lat,
    required this.lon,
  });

  factory Place({
    required String name,
    String? detail,
    required String kind,
    required double lat,
    required double lon,
  }) = _PlaceImpl;

  factory Place.fromJson(Map<String, dynamic> jsonSerialization) {
    return Place(
      name: jsonSerialization['name'] as String,
      detail: jsonSerialization['detail'] as String?,
      kind: jsonSerialization['kind'] as String,
      lat: (jsonSerialization['lat'] as num).toDouble(),
      lon: (jsonSerialization['lon'] as num).toDouble(),
    );
  }

  /// Its name, or its street and number for an address.
  String name;

  /// Where it is, as the list shows under the name: its street, its town and
  /// its country, those the name doesn't say already; null where none.
  String? detail;

  /// What kind of place, as Photon names it (`city`, `street`, `house`,
  /// `locality`, `other`, …).
  String kind;

  double lat;

  double lon;

  /// Returns a shallow copy of this [Place]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Place copyWith({
    String? name,
    String? detail,
    String? kind,
    double? lat,
    double? lon,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Place',
      'name': name,
      if (detail != null) 'detail': detail,
      'kind': kind,
      'lat': lat,
      'lon': lon,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Place',
      'name': name,
      if (detail != null) 'detail': detail,
      'kind': kind,
      'lat': lat,
      'lon': lon,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PlaceImpl extends Place {
  _PlaceImpl({
    required String name,
    String? detail,
    required String kind,
    required double lat,
    required double lon,
  }) : super._(
         name: name,
         detail: detail,
         kind: kind,
         lat: lat,
         lon: lon,
       );

  /// Returns a shallow copy of this [Place]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Place copyWith({
    String? name,
    Object? detail = _Undefined,
    String? kind,
    double? lat,
    double? lon,
  }) {
    return Place(
      name: name ?? this.name,
      detail: detail is String? ? detail : this.detail,
      kind: kind ?? this.kind,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
    );
  }
}
