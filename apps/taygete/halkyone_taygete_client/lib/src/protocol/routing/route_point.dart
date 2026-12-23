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

/// A point on the earth, in degrees (WGS 84): a waypoint asked for, or a
/// point of a route planned (ADR 0030, D44).
abstract class RoutePoint
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoutePoint._({
    required this.lat,
    required this.lon,
  });

  factory RoutePoint({
    required double lat,
    required double lon,
  }) = _RoutePointImpl;

  factory RoutePoint.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoutePoint(
      lat: (jsonSerialization['lat'] as num).toDouble(),
      lon: (jsonSerialization['lon'] as num).toDouble(),
    );
  }

  double lat;

  double lon;

  /// Returns a shallow copy of this [RoutePoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoutePoint copyWith({
    double? lat,
    double? lon,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoutePoint',
      'lat': lat,
      'lon': lon,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoutePoint',
      'lat': lat,
      'lon': lon,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RoutePointImpl extends RoutePoint {
  _RoutePointImpl({
    required double lat,
    required double lon,
  }) : super._(
         lat: lat,
         lon: lon,
       );

  /// Returns a shallow copy of this [RoutePoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoutePoint copyWith({
    double? lat,
    double? lon,
  }) {
    return RoutePoint(
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
    );
  }
}
