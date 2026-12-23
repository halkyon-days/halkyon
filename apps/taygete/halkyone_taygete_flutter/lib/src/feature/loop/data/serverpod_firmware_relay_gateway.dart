import 'dart:typed_data';

import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    show Client;
import 'package:halkyone_taygete_flutter/src/feature/loop/data/firmware_relay_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';

/// [FirmwareRelayGateway] on Taygete's server (`firmware`).
class ServerpodFirmwareRelayGateway(final Client _client)
    implements FirmwareRelayGateway {
  @override
  Future<bool> offered() => _client.firmware.offered();

  @override
  Future<String?> check(LoopFirmwareInfo info) async =>
      (await _client.firmware.check(
        info.uuid,
        info.version,
        info.hardwareCode,
      ))?.version;

  @override
  Future<Uint8List> download({
    required String hardwareCode,
    required String version,
  }) async {
    final file = await _client.firmware.download(hardwareCode, version);
    return file.buffer.asUint8List(file.offsetInBytes, file.lengthInBytes);
  }
}
