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

/// An hour's weather at a place (ADR 0036): what Open-Meteo answers for the
/// hour starting at [time], each figure null where it has none.
abstract class WeatherHour
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  WeatherHour._({
    required this.time,
    this.temperature,
    this.feelsLike,
    this.humidity,
    this.precipitation,
    this.code,
    this.wind,
    this.gusts,
    this.windFrom,
  });

  factory WeatherHour({
    required DateTime time,
    double? temperature,
    double? feelsLike,
    int? humidity,
    double? precipitation,
    int? code,
    double? wind,
    double? gusts,
    int? windFrom,
  }) = _WeatherHourImpl;

  factory WeatherHour.fromJson(Map<String, dynamic> jsonSerialization) {
    return WeatherHour(
      time: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['time']),
      temperature: (jsonSerialization['temperature'] as num?)?.toDouble(),
      feelsLike: (jsonSerialization['feelsLike'] as num?)?.toDouble(),
      humidity: jsonSerialization['humidity'] as int?,
      precipitation: (jsonSerialization['precipitation'] as num?)?.toDouble(),
      code: jsonSerialization['code'] as int?,
      wind: (jsonSerialization['wind'] as num?)?.toDouble(),
      gusts: (jsonSerialization['gusts'] as num?)?.toDouble(),
      windFrom: jsonSerialization['windFrom'] as int?,
    );
  }

  /// The hour's start, in UTC.
  DateTime time;

  /// At two metres, in °C.
  double? temperature;

  /// How it felt, in °C.
  double? feelsLike;

  /// Relative humidity, in percent.
  int? humidity;

  /// What fell over the hour (rain, showers, snow as water), in mm.
  double? precipitation;

  /// The WMO weather code (0 clear, 1–3 clouds, 45–48 fog, 51–67 drizzle and
  /// rain, 71–77 snow, 80–86 showers, 95–99 thunderstorms).
  int? code;

  /// The wind at ten metres, in m/s, and its gusts.
  double? wind;

  double? gusts;

  /// Where the wind came from, in degrees from north.
  int? windFrom;

  /// Returns a shallow copy of this [WeatherHour]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  WeatherHour copyWith({
    DateTime? time,
    double? temperature,
    double? feelsLike,
    int? humidity,
    double? precipitation,
    int? code,
    double? wind,
    double? gusts,
    int? windFrom,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'WeatherHour',
      'time': time.toJson(),
      if (temperature != null) 'temperature': temperature,
      if (feelsLike != null) 'feelsLike': feelsLike,
      if (humidity != null) 'humidity': humidity,
      if (precipitation != null) 'precipitation': precipitation,
      if (code != null) 'code': code,
      if (wind != null) 'wind': wind,
      if (gusts != null) 'gusts': gusts,
      if (windFrom != null) 'windFrom': windFrom,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'WeatherHour',
      'time': time.toJson(),
      if (temperature != null) 'temperature': temperature,
      if (feelsLike != null) 'feelsLike': feelsLike,
      if (humidity != null) 'humidity': humidity,
      if (precipitation != null) 'precipitation': precipitation,
      if (code != null) 'code': code,
      if (wind != null) 'wind': wind,
      if (gusts != null) 'gusts': gusts,
      if (windFrom != null) 'windFrom': windFrom,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _WeatherHourImpl extends WeatherHour {
  _WeatherHourImpl({
    required DateTime time,
    double? temperature,
    double? feelsLike,
    int? humidity,
    double? precipitation,
    int? code,
    double? wind,
    double? gusts,
    int? windFrom,
  }) : super._(
         time: time,
         temperature: temperature,
         feelsLike: feelsLike,
         humidity: humidity,
         precipitation: precipitation,
         code: code,
         wind: wind,
         gusts: gusts,
         windFrom: windFrom,
       );

  /// Returns a shallow copy of this [WeatherHour]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  WeatherHour copyWith({
    DateTime? time,
    Object? temperature = _Undefined,
    Object? feelsLike = _Undefined,
    Object? humidity = _Undefined,
    Object? precipitation = _Undefined,
    Object? code = _Undefined,
    Object? wind = _Undefined,
    Object? gusts = _Undefined,
    Object? windFrom = _Undefined,
  }) {
    return WeatherHour(
      time: time ?? this.time,
      temperature: temperature is double? ? temperature : this.temperature,
      feelsLike: feelsLike is double? ? feelsLike : this.feelsLike,
      humidity: humidity is int? ? humidity : this.humidity,
      precipitation: precipitation is double?
          ? precipitation
          : this.precipitation,
      code: code is int? ? code : this.code,
      wind: wind is double? ? wind : this.wind,
      gusts: gusts is double? ? gusts : this.gusts,
      windFrom: windFrom is int? ? windFrom : this.windFrom,
    );
  }
}
