import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Recording on Android, through the app's own `RecorderService` (Kotlin,
/// `android/app/src/main/kotlin/`, ADR 0030, D13): LocationManager's GPS and
/// the step detector in a foreground service, auto-pause decided there, the
/// file appended to there, and the heart-rate strap and the rower found and
/// read there (D26 to D28).
class AndroidRecorderPlatform() implements RecorderPlatform {
  static const _channel = MethodChannel('one.halky.taygete/recorder');
  static const _lines = EventChannel('one.halky.taygete/recorder/lines');
  static const _openings = EventChannel('one.halky.taygete/recorder/opened');

  @override
  Stream<void> openings() => _openings.receiveBroadcastStream().map((_) {});
  static const _scans = {
    DeviceKind.strap: EventChannel('one.halky.taygete/recorder/straps'),
    DeviceKind.rower: EventChannel('one.halky.taygete/recorder/rowers'),
    DeviceKind.speedSensor: EventChannel(
      'one.halky.taygete/recorder/speedSensors',
    ),
    DeviceKind.powerMeter: EventChannel(
      'one.halky.taygete/recorder/powerMeters',
    ),
  };

  @override
  Future<Set<RecorderPermission>> ask(Set<RecorderPermission> wanted) async {
    final granted = await _channel.invokeMapMethod<String, bool>('ask', [
      for (final permission in wanted) permission.name,
    ]);
    return {
      for (final permission in wanted)
        if (granted?[permission.name] ?? false) permission,
    };
  }

  @override
  Future<void> start({
    required String path,
    required Activity activity,
    required AutoPauseBy? autoPause,
    required RecorderNotice notice,
    String? strap,
    String? rower,
    String? loop,
    Map<String, Object?>? plan,
    Map<String, Object?>? route,
    Map<String, Object?>? music,
    Map<String, Object?>? announce,
    String? speedSensor,
    String? powerMeter,
    int? wheelMm,
  }) => _channel.invokeMethod<void>('start', {
    'path': path,
    'activity': activity.name,
    'autoPause': autoPause?.name,
    'notice': noticeJson(notice),
    'strap': strap,
    'rower': rower,
    'loop': loop,
    'plan': plan == null ? null : jsonEncode(plan),
    'route': route == null ? null : jsonEncode(route),
    'music': music == null ? null : jsonEncode(music),
    'announce': announce == null ? null : jsonEncode(announce),
    'speedSensor': speedSensor,
    'powerMeter': powerMeter,
    'wheelMm': wheelMm,
  });

  @override
  Future<void> pause() => _channel.invokeMethod<void>('pause');

  @override
  Future<void> resume() => _channel.invokeMethod<void>('resume');

  @override
  Future<void> lap() => _channel.invokeMethod<void>('lap');

  @override
  Future<void> stop() => _channel.invokeMethod<void>('stop');

  @override
  Future<void> show(RecorderNotice notice) =>
      _channel.invokeMethod<void>('show', noticeJson(notice));

  @override
  Future<bool> isRecording() async =>
      await _channel.invokeMethod<bool>('isRecording') ?? false;

  @override
  Future<({double lat, double lon})?> position() async =>
      switch (await _channel.invokeMapMethod<String, double>('position')) {
        {'lat': final lat, 'lon': final lon} => (lat: lat, lon: lon),
        _ => null,
      };

  @override
  Future<({double lat, double lon})?> lastPosition() async =>
      switch (await _channel.invokeMapMethod<String, double>('lastPosition')) {
        {'lat': final lat, 'lon': final lon} => (lat: lat, lon: lon),
        _ => null,
      };

  @override
  Stream<String> lines() => _lines.receiveBroadcastStream().cast<String>();

  /// Each device seen as `{address, name, rssi}`; the error `off` where
  /// Bluetooth is.
  @override
  Stream<FoundDevice> scan(DeviceKind kind) => _scans[kind]!
      .receiveBroadcastStream()
      .handleError(
        (Object error) => throw BluetoothOff(),
        test: (error) => error is PlatformException && error.code == 'off',
      )
      .map(
        (event) => switch (event) {
          {'address': final String address, 'rssi': final int rssi} =>
            FoundDevice(
              address: address,
              name: switch (event['name']) {
                final String name when name.isNotEmpty => name,
                _ => null,
              },
              rssi: rssi,
            ),
          _ => throw FormatException('A device not read: $event'),
        },
      );
}

/// [notice] as the service reads it, JSON: times in milliseconds, since 1970
/// for a moment.
String noticeJson(RecorderNotice notice) => jsonEncode({
  'title': notice.title,
  'text': notice.text,
  if (notice.moving case final moving?) 'movingMs': moving.inMilliseconds,
  'shownAt': notice.shownAt.millisecondsSinceEpoch,
  'pause': notice.pause,
  'resume': notice.resume,
  'channelName': notice.channelName,
});
