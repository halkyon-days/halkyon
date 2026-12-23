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

/// A turn of a route planned, as BRouter hints it (ADR 0030, D45): at the
/// point [index] of the route, BRouter's command (1 straight on, 2 left, 3
/// slightly left, 4 sharply left, 5 right, 6 slightly right, 7 sharply
/// right, 8 keep left, 9 keep right, 10 and 11 U-turns, 13 and 14
/// roundabouts, 15 a 180° turn, 17 and 18 exits, 16 a beeline), the exit of
/// a roundabout, the metres to the next hint and the turn's angle.
abstract class RouteHint
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RouteHint._({
    required this.index,
    required this.command,
    required this.exit,
    required this.metres,
    required this.angle,
  });

  factory RouteHint({
    required int index,
    required int command,
    required int exit,
    required int metres,
    required int angle,
  }) = _RouteHintImpl;

  factory RouteHint.fromJson(Map<String, dynamic> jsonSerialization) {
    return RouteHint(
      index: jsonSerialization['index'] as int,
      command: jsonSerialization['command'] as int,
      exit: jsonSerialization['exit'] as int,
      metres: jsonSerialization['metres'] as int,
      angle: jsonSerialization['angle'] as int,
    );
  }

  int index;

  int command;

  int exit;

  int metres;

  int angle;

  /// Returns a shallow copy of this [RouteHint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RouteHint copyWith({
    int? index,
    int? command,
    int? exit,
    int? metres,
    int? angle,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RouteHint',
      'index': index,
      'command': command,
      'exit': exit,
      'metres': metres,
      'angle': angle,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RouteHint',
      'index': index,
      'command': command,
      'exit': exit,
      'metres': metres,
      'angle': angle,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RouteHintImpl extends RouteHint {
  _RouteHintImpl({
    required int index,
    required int command,
    required int exit,
    required int metres,
    required int angle,
  }) : super._(
         index: index,
         command: command,
         exit: exit,
         metres: metres,
         angle: angle,
       );

  /// Returns a shallow copy of this [RouteHint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RouteHint copyWith({
    int? index,
    int? command,
    int? exit,
    int? metres,
    int? angle,
  }) {
    return RouteHint(
      index: index ?? this.index,
      command: command ?? this.command,
      exit: exit ?? this.exit,
      metres: metres ?? this.metres,
      angle: angle ?? this.angle,
    );
  }
}
