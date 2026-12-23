import 'dart:typed_data';

import 'package:halkyone_taygete_server/src/firmware/firmware_relay.dart';
import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The Polar Loop's firmware through the instance (ADR 0030, D10, D40), for
/// the people signed in: the instance asks Polar in their place, so Polar
/// learns its address rather than theirs.
class FirmwareEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Whether the instance relays firmware.
  Future<bool> offered(Session session) async =>
      FirmwareRelay.of(session.serverpod).offered;

  /// The update for the band of [uuid] (Polar's UUID made from its ID) at
  /// [firmwareVersion] with [hardwareCode]; null where there is none.
  Future<LoopFirmware?> check(
    Session session,
    String uuid,
    String firmwareVersion,
    String hardwareCode,
  ) => FirmwareRelay.of(session.serverpod).check(
    session.authenticated!.authUserId,
    uuid: uuid,
    firmwareVersion: firmwareVersion,
    hardwareCode: hardwareCode,
  );

  /// The file of [version] for bands of [hardwareCode], as a check named it.
  Future<ByteData> download(
    Session session,
    String hardwareCode,
    String version,
  ) => FirmwareRelay.of(session.serverpod).download(
    session.authenticated!.authUserId,
    hardwareCode: hardwareCode,
    version: version,
  );
}
