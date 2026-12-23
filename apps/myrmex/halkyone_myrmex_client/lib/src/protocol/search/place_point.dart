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

/// A point on the earth, in degrees (WGS 84): what a search's places are
/// nearest to first (ADR 0033, D32).
abstract class PlacePoint
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PlacePoint._({
    required this.lat,
    required this.lon,
  });

  factory PlacePoint({
    required double lat,
    required double lon,
  }) = _PlacePointImpl;

  factory PlacePoint.fromJson(Map<String, dynamic> jsonSerialization) {
    return PlacePoint(
      lat: (jsonSerialization['lat'] as num).toDouble(),
      lon: (jsonSerialization['lon'] as num).toDouble(),
    );
  }

  double lat;

  double lon;

  /// Returns a shallow copy of this [PlacePoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PlacePoint copyWith({
    double? lat,
    double? lon,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PlacePoint',
      'lat': lat,
      'lon': lon,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PlacePoint',
      'lat': lat,
      'lon': lon,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PlacePointImpl extends PlacePoint {
  _PlacePointImpl({
    required double lat,
    required double lon,
  }) : super._(
         lat: lat,
         lon: lon,
       );

  /// Returns a shallow copy of this [PlacePoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PlacePoint copyWith({
    double? lat,
    double? lon,
  }) {
    return PlacePoint(
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
    );
  }
}
