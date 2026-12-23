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

/// How a route is planned (ADR 0030, D44): running on Taygete's own BRouter
/// profile, hiking (`hiking-mountain`), a road bike (`fastbike`), a trekking
/// bike (`trekking`), gravel (`gravel`) or a mountain bike (`mtb`).
enum RouteProfile implements _isc.SerializableModel {
  run,
  hike,
  roadBike,
  trekkingBike,
  gravel,
  mtb;

  static RouteProfile fromJson(String name) {
    switch (name) {
      case 'run':
        return RouteProfile.run;
      case 'hike':
        return RouteProfile.hike;
      case 'roadBike':
        return RouteProfile.roadBike;
      case 'trekkingBike':
        return RouteProfile.trekkingBike;
      case 'gravel':
        return RouteProfile.gravel;
      case 'mtb':
        return RouteProfile.mtb;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "RouteProfile"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
