import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/loop/data/firmware_relay_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';

/// The instance's firmware relay as tests want it: on or off, offering
/// [version]; what it was asked.
class FakeFirmwareRelay() implements FirmwareRelayGateway {
  /// Whether the instance relays (`LOOP_FIRMWARE_RELAY`).
  bool on = true;

  /// The version offered; null for none.
  String? version;

  final checked = <LoopFirmwareInfo>[];

  /// The files downloaded, as `hardware/version`.
  final downloaded = <String>[];

  @override
  Future<bool> offered() async => on;

  @override
  Future<String?> check(LoopFirmwareInfo info) async {
    _refusedWhenOff();
    checked.add(info);
    return version;
  }

  @override
  Future<Uint8List> download({
    required String hardwareCode,
    required String version,
  }) async {
    _refusedWhenOff();
    downloaded.add('$hardwareCode/$version');
    return Uint8List.fromList([1, 2, 3]);
  }

  void _refusedWhenOff() {
    if (!on) {
      throw StateError('off');
    }
  }
}
