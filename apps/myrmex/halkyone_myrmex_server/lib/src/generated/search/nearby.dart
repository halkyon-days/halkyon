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
import 'package:halkyone_myrmex_server/src/generated/protocol.dart'
    as _ik0asjq7;
import 'package:serverpod/serverpod.dart' as _is;

import '../search/place.dart' as _iz6lll64;

/// What is around a point on the map (ADR 0033, D32): never stored by the
/// server, as a found place isn't.
abstract class Nearby
    implements _is.SerializableModel, _is.ProtocolSerialization {
  Nearby._({
    this.spot,
    required this.places,
  });

  factory Nearby({
    _iz6lll64.Place? spot,
    required List<_iz6lll64.Place> places,
  }) = _NearbyImpl;

  factory Nearby.fromJson(Map<String, dynamic> jsonSerialization) {
    return Nearby(
      spot: jsonSerialization['spot'] == null
          ? null
          : _ik0asjq7.Protocol().deserialize<_iz6lll64.Place>(
              jsonSerialization['spot'],
            ),
      places: _ik0asjq7.Protocol().deserialize<List<_iz6lll64.Place>>(
        jsonSerialization['places'],
      ),
    );
  }

  /// The address nearest the point, what names a pin; null where none is.
  _iz6lll64.Place? spot;

  /// The places to go to around it, nearest first: shops, restaurants and
  /// the like, what a person more likely means than a house number.
  List<_iz6lll64.Place> places;

  /// Returns a shallow copy of this [Nearby]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Nearby copyWith({
    _iz6lll64.Place? spot = const _UndefinedNearby$spot(),
    List<_iz6lll64.Place>? places,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Nearby',
      if (spot != null) 'spot': spot?.toJson(),
      'places': places.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Nearby',
      if (spot != null) 'spot': spot?.toJsonForProtocol(),
      'places': places.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedNearby$spot extends _is.UndefinedSentinel
    implements _iz6lll64.Place {
  const _UndefinedNearby$spot();
}

class _NearbyImpl extends Nearby {
  _NearbyImpl({
    _iz6lll64.Place? spot,
    required List<_iz6lll64.Place> places,
  }) : super._(
         spot: spot,
         places: places,
       );

  /// Returns a shallow copy of this [Nearby]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Nearby copyWith({
    _iz6lll64.Place? spot = const _UndefinedNearby$spot(),
    List<_iz6lll64.Place>? places,
  }) {
    return Nearby(
      spot: spot is _is.UndefinedSentinel ? this.spot?.copyWith() : spot,
      places: places ?? this.places.map((e0) => e0.copyWith()).toList(),
    );
  }
}
