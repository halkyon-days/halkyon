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

/// A place found by the instance's search (ADR 0033, D32): what the location
/// sheet lists and a task's location is made of. Never stored by the server:
/// a task's location is in its sealed payload.
abstract class Place
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Place._({
    required this.name,
    this.detail,
    required this.kind,
    this.osmValue,
    this.osmType,
    this.osmId,
    this.street,
    this.housenumber,
    this.district,
    this.city,
    required this.lat,
    required this.lon,
  });

  factory Place({
    required String name,
    String? detail,
    required String kind,
    String? osmValue,
    String? osmType,
    int? osmId,
    String? street,
    String? housenumber,
    String? district,
    String? city,
    required double lat,
    required double lon,
  }) = _PlaceImpl;

  factory Place.fromJson(Map<String, dynamic> jsonSerialization) {
    return Place(
      name: jsonSerialization['name'] as String,
      detail: jsonSerialization['detail'] as String?,
      kind: jsonSerialization['kind'] as String,
      osmValue: jsonSerialization['osmValue'] as String?,
      osmType: jsonSerialization['osmType'] as String?,
      osmId: jsonSerialization['osmId'] as int?,
      street: jsonSerialization['street'] as String?,
      housenumber: jsonSerialization['housenumber'] as String?,
      district: jsonSerialization['district'] as String?,
      city: jsonSerialization['city'] as String?,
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

  /// What it is in OpenStreetMap (`osm_value`: `supermarket`, `restaurant`,
  /// …); null where Photon doesn't say.
  String? osmValue;

  /// Its object in OpenStreetMap, as Photon gives it: `N`, `W` or `R`, and
  /// its ID; what its opening hours are looked up and its page opened by.
  String? osmType;

  int? osmId;

  /// Its address, each part where Photon has it.
  String? street;

  String? housenumber;

  String? district;

  String? city;

  double lat;

  double lon;

  /// Returns a shallow copy of this [Place]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Place copyWith({
    String? name,
    String? detail,
    String? kind,
    String? osmValue,
    String? osmType,
    int? osmId,
    String? street,
    String? housenumber,
    String? district,
    String? city,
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
      if (osmValue != null) 'osmValue': osmValue,
      if (osmType != null) 'osmType': osmType,
      if (osmId != null) 'osmId': osmId,
      if (street != null) 'street': street,
      if (housenumber != null) 'housenumber': housenumber,
      if (district != null) 'district': district,
      if (city != null) 'city': city,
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
      if (osmValue != null) 'osmValue': osmValue,
      if (osmType != null) 'osmType': osmType,
      if (osmId != null) 'osmId': osmId,
      if (street != null) 'street': street,
      if (housenumber != null) 'housenumber': housenumber,
      if (district != null) 'district': district,
      if (city != null) 'city': city,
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
    String? osmValue,
    String? osmType,
    int? osmId,
    String? street,
    String? housenumber,
    String? district,
    String? city,
    required double lat,
    required double lon,
  }) : super._(
         name: name,
         detail: detail,
         kind: kind,
         osmValue: osmValue,
         osmType: osmType,
         osmId: osmId,
         street: street,
         housenumber: housenumber,
         district: district,
         city: city,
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
    Object? osmValue = _Undefined,
    Object? osmType = _Undefined,
    Object? osmId = _Undefined,
    Object? street = _Undefined,
    Object? housenumber = _Undefined,
    Object? district = _Undefined,
    Object? city = _Undefined,
    double? lat,
    double? lon,
  }) {
    return Place(
      name: name ?? this.name,
      detail: detail is String? ? detail : this.detail,
      kind: kind ?? this.kind,
      osmValue: osmValue is String? ? osmValue : this.osmValue,
      osmType: osmType is String? ? osmType : this.osmType,
      osmId: osmId is int? ? osmId : this.osmId,
      street: street is String? ? street : this.street,
      housenumber: housenumber is String? ? housenumber : this.housenumber,
      district: district is String? ? district : this.district,
      city: city is String? ? city : this.city,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
    );
  }
}
