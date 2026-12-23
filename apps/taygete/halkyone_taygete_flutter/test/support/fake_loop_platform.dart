import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';

/// Polar's SDK as tests want it: bands nearby, each in reach or not; what
/// was asked of them.
class FakeLoopPlatform({
  var bool bluetooth = true,
}) implements LoopPlatform {
  /// The bands nearby; those [inReach] connect.
  final nearby = <FoundDevice>[];
  final inReach = <String>{};

  /// Bands that refuse to be set up.
  final refusing = <String>{};

  /// What was asked, in order: `connect a`, `setUp a`, `setClock a`, …
  final calls = <String>[];

  /// What each read of the days gives, after its `read` line, one read's
  /// at a time; none left, nothing but the `read` line.
  final days = <List<Map<String, Object?>>>[];

  /// Whether reads of the days fail, the band in reach or not.
  bool readFails = false;

  /// The day reads happen on, as the band's calendar has it.
  DateTime today = DateTime.utc(2026, 10, 28);

  /// The background job's config, as last given; null where none runs.
  LoopBackground? backgroundConfig;

  /// The update Polar offers directly; null for none.
  String? firmwareOffered;

  /// Whether an update fails while it writes.
  bool firmwareFails = false;

  /// Whether a band comes back after its firmware was written.
  bool comesBack = true;

  /// The band's detection of training (ADR 0037), and each setting of it
  /// (its asking kept out of [calls], whose order other tests hold).
  LoopTrainingDetection detection = const LoopTrainingDetection(
    on: false,
    minimumSeconds: 600,
    sensitivity: 1,
  );
  final detectionSet = <({bool on, int minimumSeconds})>[];

  /// The figures each band was set up with.
  final setUpWith = <String, LoopFigures>{};

  final _events = StreamController<LoopEvent>.broadcast();
  final _connected = <String>{};

  /// Tells what [event] tells, as a band would.
  void tell(LoopEvent event) => _events.add(event);

  /// The band [id] comes in reach and connects, if asked to.
  void comeInReach(String id) {
    inReach.add(id);
    if (_connected.contains(id)) {
      _connectNow(id);
    }
  }

  /// The band [id] goes out of reach.
  void goAway(String id) {
    inReach.remove(id);
    _events.add(LoopDisconnected(id));
  }

  @override
  Future<bool> askBluetooth() async {
    calls.add('askBluetooth');
    return bluetooth;
  }

  @override
  Stream<FoundDevice> search() => Stream.fromIterable(nearby);

  @override
  Stream<LoopEvent> get events => _events.stream;

  @override
  Future<void> connect(String id) async {
    calls.add('connect $id');
    _connected.add(id);
    if (inReach.contains(id)) {
      scheduleMicrotask(() => _connectNow(id));
    }
  }

  void _connectNow(String id) {
    _events
      ..add(LoopConnecting(id))
      ..add(LoopConnected(id, name: 'Polar Loop $id'))
      ..add(LoopReady(id));
  }

  @override
  Future<void> disconnect(String id) async {
    calls.add('disconnect $id');
    _connected.remove(id);
  }

  @override
  Future<void> setUp(String id, LoopFigures figures) async {
    calls.add('setUp $id');
    if (refusing.contains(id) || !inReach.contains(id)) {
      throw const LoopFailed('refused');
    }
    setUpWith[id] = figures;
  }

  @override
  Future<LoopTrainingDetection> trainingDetection(String id) async {
    if (!inReach.contains(id)) {
      throw const LoopFailed('away');
    }
    return detection;
  }

  @override
  Future<void> setTrainingDetection(
    String id, {
    required bool on,
    required int minimumSeconds,
  }) async {
    if (!inReach.contains(id)) {
      throw const LoopFailed('away');
    }
    detectionSet.add((on: on, minimumSeconds: minimumSeconds));
    detection = LoopTrainingDetection(
      on: on,
      minimumSeconds: minimumSeconds,
      sensitivity: detection.sensitivity,
    );
  }

  @override
  Future<void> setClock(String id) async {
    calls.add('setClock $id');
  }

  @override
  Future<List<Object?>> readDays(
    String id, {
    required DateTime from,
    DateTime? keptUntil,
  }) async {
    calls.add(
      'readDays $id ${dayKey(from)} '
      '${keptUntil == null ? '-' : dayKey(keptUntil)}',
    );
    if (!inReach.contains(id) || readFails) {
      throw const LoopFailed('not in reach');
    }
    return [
      {
        'kind': 'read',
        'on': dayKey(today),
        'from': dayKey(from),
        'to': dayKey(today),
      },
      if (days.isNotEmpty) ...days.removeAt(0),
    ];
  }

  @override
  Future<LoopFirmwareInfo> firmwareInfo(String id) async {
    calls.add('firmwareInfo $id');
    if (!inReach.contains(id)) {
      throw const LoopFailed('not in reach');
    }
    return (uuid: 'uuid-$id', version: '1.0.0', hardwareCode: 'hw-1');
  }

  @override
  Future<String?> checkFirmware(String id) async {
    calls.add('checkFirmware $id');
    if (!inReach.contains(id)) {
      throw const LoopFailed('not in reach');
    }
    return firmwareOffered;
  }

  @override
  Future<void> updateFirmware(String id, {String? file}) async {
    calls.add('updateFirmware $id${file == null ? '' : ' file'}');
    if (!inReach.contains(id)) {
      throw const LoopFailed('not in reach');
    }
    _events
      ..add(LoopFirmwareStage(id, 'fetching'))
      ..add(LoopFirmwareStage(id, 'writing'));
    // Told before the update returns, as the bridge does.
    await pumpEventQueue();
    if (firmwareFails) {
      throw const LoopFailed('failed');
    }
    // It restarts, and connects again where it comes back.
    _events
      ..add(LoopFirmwareStage(id, 'done'))
      ..add(LoopDisconnected(id));
    await pumpEventQueue();
    if (!comesBack) {
      inReach.remove(id);
    }
  }

  @override
  Future<void> background(LoopBackground? config) async {
    calls.add('background ${config == null ? 'off' : 'on'}');
    backgroundConfig = config;
  }

  @override
  Future<void> reset(String id) async {
    calls.add('reset $id');
    if (!inReach.contains(id)) {
      throw const LoopFailed('not in reach');
    }
  }
}
