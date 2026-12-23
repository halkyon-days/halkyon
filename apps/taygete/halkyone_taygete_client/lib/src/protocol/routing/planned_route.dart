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
import 'package:halkyone_taygete_client/src/protocol/protocol.dart'
    as _ie0iqqum;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../routing/route_hint.dart' as _iocqct4j;
import '../routing/route_point.dart' as _iafawe19;
import '../routing/route_stretch.dart' as _i8kofibb;

/// A route the instance's BRouter planned (ADR 0030, D44): its points in
/// order, their elevations in metres (empty where BRouter knows none; a point
/// without one takes the one before), its length, its climb and descent
/// (climbs above 3 m, as a workout's), its turns, and its stretches in order.
/// Nothing of it is kept on the instance: the app seals what it saves.
abstract class PlannedRoute
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PlannedRoute._({
    required this.points,
    required this.elevations,
    required this.distanceMetres,
    required this.ascentMetres,
    required this.descentMetres,
    required this.hints,
    required this.stretches,
  });

  factory PlannedRoute({
    required List<_iafawe19.RoutePoint> points,
    required List<double> elevations,
    required int distanceMetres,
    required int ascentMetres,
    required int descentMetres,
    required List<_iocqct4j.RouteHint> hints,
    required List<_i8kofibb.RouteStretch> stretches,
  }) = _PlannedRouteImpl;

  factory PlannedRoute.fromJson(Map<String, dynamic> jsonSerialization) {
    return PlannedRoute(
      points: _ie0iqqum.Protocol().deserialize<List<_iafawe19.RoutePoint>>(
        jsonSerialization['points'],
      ),
      elevations: _ie0iqqum.Protocol().deserialize<List<double>>(
        jsonSerialization['elevations'],
      ),
      distanceMetres: jsonSerialization['distanceMetres'] as int,
      ascentMetres: jsonSerialization['ascentMetres'] as int,
      descentMetres: jsonSerialization['descentMetres'] as int,
      hints: _ie0iqqum.Protocol().deserialize<List<_iocqct4j.RouteHint>>(
        jsonSerialization['hints'],
      ),
      stretches: _ie0iqqum.Protocol().deserialize<List<_i8kofibb.RouteStretch>>(
        jsonSerialization['stretches'],
      ),
    );
  }

  List<_iafawe19.RoutePoint> points;

  List<double> elevations;

  int distanceMetres;

  int ascentMetres;

  int descentMetres;

  List<_iocqct4j.RouteHint> hints;

  List<_i8kofibb.RouteStretch> stretches;

  /// Returns a shallow copy of this [PlannedRoute]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PlannedRoute copyWith({
    List<_iafawe19.RoutePoint>? points,
    List<double>? elevations,
    int? distanceMetres,
    int? ascentMetres,
    int? descentMetres,
    List<_iocqct4j.RouteHint>? hints,
    List<_i8kofibb.RouteStretch>? stretches,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PlannedRoute',
      'points': points.toJson(valueToJson: (v) => v.toJson()),
      'elevations': elevations.toJson(),
      'distanceMetres': distanceMetres,
      'ascentMetres': ascentMetres,
      'descentMetres': descentMetres,
      'hints': hints.toJson(valueToJson: (v) => v.toJson()),
      'stretches': stretches.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PlannedRoute',
      'points': points.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'elevations': elevations.toJson(),
      'distanceMetres': distanceMetres,
      'ascentMetres': ascentMetres,
      'descentMetres': descentMetres,
      'hints': hints.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'stretches': stretches.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PlannedRouteImpl extends PlannedRoute {
  _PlannedRouteImpl({
    required List<_iafawe19.RoutePoint> points,
    required List<double> elevations,
    required int distanceMetres,
    required int ascentMetres,
    required int descentMetres,
    required List<_iocqct4j.RouteHint> hints,
    required List<_i8kofibb.RouteStretch> stretches,
  }) : super._(
         points: points,
         elevations: elevations,
         distanceMetres: distanceMetres,
         ascentMetres: ascentMetres,
         descentMetres: descentMetres,
         hints: hints,
         stretches: stretches,
       );

  /// Returns a shallow copy of this [PlannedRoute]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PlannedRoute copyWith({
    List<_iafawe19.RoutePoint>? points,
    List<double>? elevations,
    int? distanceMetres,
    int? ascentMetres,
    int? descentMetres,
    List<_iocqct4j.RouteHint>? hints,
    List<_i8kofibb.RouteStretch>? stretches,
  }) {
    return PlannedRoute(
      points: points ?? this.points.map((e0) => e0.copyWith()).toList(),
      elevations: elevations ?? this.elevations.map((e0) => e0).toList(),
      distanceMetres: distanceMetres ?? this.distanceMetres,
      ascentMetres: ascentMetres ?? this.ascentMetres,
      descentMetres: descentMetres ?? this.descentMetres,
      hints: hints ?? this.hints.map((e0) => e0.copyWith()).toList(),
      stretches:
          stretches ?? this.stretches.map((e0) => e0.copyWith()).toList(),
    );
  }
}
