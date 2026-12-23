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

/// An hour of a place's forecast (ADR 0033, D40): what Open-Meteo answers for
/// the hour starting at [time], each figure null where it has none.
abstract class ForecastHour
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ForecastHour._({
    required this.time,
    this.temperature,
    this.precipitation,
    this.precipitationChance,
    this.code,
    this.wind,
    this.gusts,
  });

  factory ForecastHour({
    required DateTime time,
    double? temperature,
    double? precipitation,
    int? precipitationChance,
    int? code,
    double? wind,
    double? gusts,
  }) = _ForecastHourImpl;

  factory ForecastHour.fromJson(Map<String, dynamic> jsonSerialization) {
    return ForecastHour(
      time: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['time']),
      temperature: (jsonSerialization['temperature'] as num?)?.toDouble(),
      precipitation: (jsonSerialization['precipitation'] as num?)?.toDouble(),
      precipitationChance: jsonSerialization['precipitationChance'] as int?,
      code: jsonSerialization['code'] as int?,
      wind: (jsonSerialization['wind'] as num?)?.toDouble(),
      gusts: (jsonSerialization['gusts'] as num?)?.toDouble(),
    );
  }

  /// The hour's start, in UTC.
  DateTime time;

  /// At two metres, in °C.
  double? temperature;

  /// What is to fall over the hour (rain, showers, snow as water), in mm.
  double? precipitation;

  /// The chance that anything falls, in percent.
  int? precipitationChance;

  /// The WMO weather code (0 clear, 1–3 clouds, 45–48 fog, 51–67 drizzle and
  /// rain, 71–77 snow, 80–86 showers, 95–99 thunderstorms).
  int? code;

  /// The wind at ten metres, in m/s, and its gusts.
  double? wind;

  double? gusts;

  /// Returns a shallow copy of this [ForecastHour]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ForecastHour copyWith({
    DateTime? time,
    double? temperature,
    double? precipitation,
    int? precipitationChance,
    int? code,
    double? wind,
    double? gusts,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ForecastHour',
      'time': time.toJson(),
      if (temperature != null) 'temperature': temperature,
      if (precipitation != null) 'precipitation': precipitation,
      if (precipitationChance != null)
        'precipitationChance': precipitationChance,
      if (code != null) 'code': code,
      if (wind != null) 'wind': wind,
      if (gusts != null) 'gusts': gusts,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ForecastHour',
      'time': time.toJson(),
      if (temperature != null) 'temperature': temperature,
      if (precipitation != null) 'precipitation': precipitation,
      if (precipitationChance != null)
        'precipitationChance': precipitationChance,
      if (code != null) 'code': code,
      if (wind != null) 'wind': wind,
      if (gusts != null) 'gusts': gusts,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ForecastHourImpl extends ForecastHour {
  _ForecastHourImpl({
    required DateTime time,
    double? temperature,
    double? precipitation,
    int? precipitationChance,
    int? code,
    double? wind,
    double? gusts,
  }) : super._(
         time: time,
         temperature: temperature,
         precipitation: precipitation,
         precipitationChance: precipitationChance,
         code: code,
         wind: wind,
         gusts: gusts,
       );

  /// Returns a shallow copy of this [ForecastHour]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ForecastHour copyWith({
    DateTime? time,
    Object? temperature = _Undefined,
    Object? precipitation = _Undefined,
    Object? precipitationChance = _Undefined,
    Object? code = _Undefined,
    Object? wind = _Undefined,
    Object? gusts = _Undefined,
  }) {
    return ForecastHour(
      time: time ?? this.time,
      temperature: temperature is double? ? temperature : this.temperature,
      precipitation: precipitation is double?
          ? precipitation
          : this.precipitation,
      precipitationChance: precipitationChance is int?
          ? precipitationChance
          : this.precipitationChance,
      code: code is int? ? code : this.code,
      wind: wind is double? ? wind : this.wind,
      gusts: gusts is double? ? gusts : this.gusts,
    );
  }
}
