import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';

/// The Loop's firmware through the instance (ADR 0030, D10, D40): Taygete's
/// server asks Polar in the person's place and hands the file on.
abstract interface class FirmwareRelayGateway() {
  /// Whether the instance relays firmware (`LOOP_FIRMWARE_RELAY`).
  Future<bool> offered();

  /// The version Polar offers for the band [info] names; null where none.
  Future<String?> check(LoopFirmwareInfo info);

  /// The file of [version] for bands of [hardwareCode].
  Future<Uint8List> download({
    required String hardwareCode,
    required String version,
  });
}
