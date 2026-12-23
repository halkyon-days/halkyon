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

/// Why the instance plans no route (ADR 0030, D44): `off` where it has no
/// BRouter, `invalid` for waypoints it doesn't take (fewer than two, more
/// than `Routing.maxWaypoints`, off the earth), `tooOften` beyond
/// `Routing.perMinute` plans a minute, `noRoute` where BRouter found none
/// (outside the region it holds, or no way between), `unreachable` where it
/// didn't answer.
abstract class RouteRefused
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  RouteRefused._({required this.reason});

  factory RouteRefused({required String reason}) = _RouteRefusedImpl;

  factory RouteRefused.fromJson(Map<String, dynamic> jsonSerialization) {
    return RouteRefused(reason: jsonSerialization['reason'] as String);
  }

  String reason;

  /// Returns a shallow copy of this [RouteRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RouteRefused copyWith({String? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RouteRefused',
      'reason': reason,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RouteRefused',
      'reason': reason,
    };
  }

  @override
  String toString() {
    return 'RouteRefused(reason: $reason)';
  }
}

class _RouteRefusedImpl extends RouteRefused {
  _RouteRefusedImpl({required String reason}) : super._(reason: reason);

  /// Returns a shallow copy of this [RouteRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RouteRefused copyWith({String? reason}) {
    return RouteRefused(reason: reason ?? this.reason);
  }
}
