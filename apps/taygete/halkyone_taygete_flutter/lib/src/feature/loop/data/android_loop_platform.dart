import 'package:flutter/services.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';

/// The Loop on Android, through the app's own `LoopBridge` (Kotlin,
/// `android/app/src/main/kotlin/`, ADR 0030, D34) on Polar's SDK; nearby
/// devices asked through the recorder's channel, as for a strap.
class AndroidLoopPlatform(final RecorderPlatform _recorder)
    implements LoopPlatform {
  static const _channel = MethodChannel('one.halky.taygete/loop');
  static const _state = EventChannel('one.halky.taygete/loop/state');
  static const _search = EventChannel('one.halky.taygete/loop/search');

  @override
  Future<bool> askBluetooth() async => (await _recorder.ask({
    RecorderPermission.bluetooth,
  })).contains(RecorderPermission.bluetooth);

  @override
  Stream<FoundDevice> search() => _search.receiveBroadcastStream().map(
    (event) => switch (event) {
      {
        'id': final String id,
        'name': final String? name,
        'rssi': final int rssi,
      } =>
        FoundDevice(address: id, name: name, rssi: rssi),
      _ => throw const FormatException('A Loop found unread'),
    },
  );

  @override
  late final Stream<LoopEvent> events = _state
      .receiveBroadcastStream()
      .map(loopEventOf)
      .where((event) => event != null)
      .cast<LoopEvent>();

  @override
  Future<void> connect(String id) => _call('connect', {'id': id});

  @override
  Future<void> disconnect(String id) => _call('disconnect', {'id': id});

  @override
  Future<void> setUp(String id, LoopFigures figures) =>
      _call('setUp', {'id': id, 'figures': figures.toMap()});

  @override
  Future<void> setClock(String id) => _call('setClock', {'id': id});

  @override
  Future<void> reset(String id) => _call('reset', {'id': id});

  @override
  Future<LoopTrainingDetection> trainingDetection(String id) async {
    try {
      final settings = await _channel.invokeMapMethod<String, Object?>(
        'trainingDetection',
        {'id': id},
      );
      return LoopTrainingDetection(
        on: settings?['on'] as bool?,
        minimumSeconds: settings?['minimumSeconds'] as int?,
        sensitivity: settings?['sensitivity'] as int?,
      );
    } on PlatformException catch (error) {
      throw LoopFailed(error.message);
    }
  }

  @override
  Future<void> setTrainingDetection(
    String id, {
    required bool on,
    required int minimumSeconds,
  }) => _call('setTrainingDetection', {
    'id': id,
    'on': on,
    'minimumSeconds': minimumSeconds,
  });

  @override
  Future<List<Object?>> readDays(
    String id, {
    required DateTime from,
    DateTime? keptUntil,
  }) async {
    try {
      return await _channel.invokeListMethod<Object?>('readDays', {
            'id': id,
            'from': dayKey(from),
            'keptUntil': ?switch (keptUntil) {
              final date? => dayKey(date),
              null => null,
            },
          }) ??
          const [];
    } on PlatformException catch (error) {
      throw LoopFailed(error.message);
    }
  }

  @override
  Future<LoopFirmwareInfo> firmwareInfo(String id) async {
    try {
      return switch (await _channel.invokeMethod<Object?>('firmwareInfo', {
        'id': id,
      })) {
        {
          'uuid': final String uuid,
          'version': final String version,
          'hardwareCode': final String hardwareCode,
        } =>
          (uuid: uuid, version: version, hardwareCode: hardwareCode),
        _ => throw const LoopFailed('firmware unread'),
      };
    } on PlatformException catch (error) {
      throw LoopFailed(error.message);
    }
  }

  @override
  Future<String?> checkFirmware(String id) async {
    try {
      return await _channel.invokeMethod<String>('checkFirmware', {'id': id});
    } on PlatformException catch (error) {
      throw LoopFailed(error.message);
    }
  }

  @override
  Future<void> updateFirmware(String id, {String? file}) =>
      _call('updateFirmware', {'id': id, 'file': ?file});

  @override
  Future<void> background(LoopBackground? config) =>
      _call('background', {'config': config?.toMap()});

  Future<void> _call(String method, Map<String, Object?> arguments) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on PlatformException catch (error) {
      throw LoopFailed(error.message);
    }
  }
}

/// What `LoopBridge` sent as one of [LoopEvent]; null for what the app
/// doesn't know.
LoopEvent? loopEventOf(Object? event) => switch (event) {
  {'id': final String id, 'event': 'connecting'} => LoopConnecting(id),
  {'id': final String id, 'event': 'connected', 'name': final String? name} =>
    LoopConnected(id, name: name),
  {'id': final String id, 'event': 'ready'} => LoopReady(id),
  {'id': final String id, 'event': 'disconnected'} => LoopDisconnected(id),
  {'id': final String id, 'event': 'battery', 'level': final int level} =>
    LoopBattery(id, level),
  {
    'id': final String id,
    'event': 'charging',
    'charging': final bool charging,
  } =>
    LoopCharging(id, charging: charging),
  {
    'id': final String id,
    'event': 'firmware',
    'version': final String version,
  } =>
    LoopFirmware(id, version),
  {'id': final String id, 'event': 'firmware', 'stage': final String stage} =>
    LoopFirmwareStage(id, stage),
  _ => null,
};
