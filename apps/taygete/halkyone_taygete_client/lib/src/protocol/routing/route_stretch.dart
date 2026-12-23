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

/// A stretch of a route planned with what it runs on (ADR 0030, D44): its
/// length, its OpenStreetMap `surface` and `highway` where tagged.
abstract class RouteStretch
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RouteStretch._({
    required this.metres,
    this.surface,
    this.highway,
  });

  factory RouteStretch({
    required int metres,
    String? surface,
    String? highway,
  }) = _RouteStretchImpl;

  factory RouteStretch.fromJson(Map<String, dynamic> jsonSerialization) {
    return RouteStretch(
      metres: jsonSerialization['metres'] as int,
      surface: jsonSerialization['surface'] as String?,
      highway: jsonSerialization['highway'] as String?,
    );
  }

  int metres;

  String? surface;

  String? highway;

  /// Returns a shallow copy of this [RouteStretch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RouteStretch copyWith({
    int? metres,
    String? surface,
    String? highway,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RouteStretch',
      'metres': metres,
      if (surface != null) 'surface': surface,
      if (highway != null) 'highway': highway,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RouteStretch',
      'metres': metres,
      if (surface != null) 'surface': surface,
      if (highway != null) 'highway': highway,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RouteStretchImpl extends RouteStretch {
  _RouteStretchImpl({
    required int metres,
    String? surface,
    String? highway,
  }) : super._(
         metres: metres,
         surface: surface,
         highway: highway,
       );

  /// Returns a shallow copy of this [RouteStretch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RouteStretch copyWith({
    int? metres,
    Object? surface = _Undefined,
    Object? highway = _Undefined,
  }) {
    return RouteStretch(
      metres: metres ?? this.metres,
      surface: surface is String? ? surface : this.surface,
      highway: highway is String? ? highway : this.highway,
    );
  }
}
