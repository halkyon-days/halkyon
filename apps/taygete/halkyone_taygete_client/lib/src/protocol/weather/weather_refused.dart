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

/// Why the instance answers no weather (ADR 0036): `off` where the operator
/// switched it off, `invalid` for a place off the earth or a span it doesn't
/// take (empty, longer than `WorkoutWeather.maxSpan`, before 1940 or more
/// than a day ahead), `tooOften` beyond `WorkoutWeather.perMinute` requests
/// a minute, `unreachable` where Open-Meteo didn't answer.
abstract class WeatherRefused
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  WeatherRefused._({required this.reason});

  factory WeatherRefused({required String reason}) = _WeatherRefusedImpl;

  factory WeatherRefused.fromJson(Map<String, dynamic> jsonSerialization) {
    return WeatherRefused(reason: jsonSerialization['reason'] as String);
  }

  String reason;

  /// Returns a shallow copy of this [WeatherRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  WeatherRefused copyWith({String? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'WeatherRefused',
      'reason': reason,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'WeatherRefused',
      'reason': reason,
    };
  }

  @override
  String toString() {
    return 'WeatherRefused(reason: $reason)';
  }
}

class _WeatherRefusedImpl extends WeatherRefused {
  _WeatherRefusedImpl({required String reason}) : super._(reason: reason);

  /// Returns a shallow copy of this [WeatherRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  WeatherRefused copyWith({String? reason}) {
    return WeatherRefused(reason: reason ?? this.reason);
  }
}
