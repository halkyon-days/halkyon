import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/push/push_config.dart';
import 'package:halkyone_base_server/src/push/push_target.dart';
import 'package:halkyone_base_server/src/push/pushes.dart';
import 'package:halkyone_base_server/src/push/web_push_crypto.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Where a signed-in device is woken to sync (Halkyon's ADR 0054): the
/// instance's VAPID key, which a device hands its distributor, and the
/// address the distributor gave it, kept for the device's own session. A
/// device names no session but its own: the session comes from the call.
class PushEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// The instance's VAPID public key (an uncompressed P-256 point,
  /// base64url without padding), which a device registers with at its
  /// distributor; null where the instance pushes to nobody.
  Future<String?> vapidKey(Session session) async {
    final settings = pushSettingsOf(session.serverpod);
    return settings == null
        ? null
        : base64Url.encode(settings.vapid.public).replaceAll('=', '');
  }

  /// Keeps [registration] as where the caller's device is pushed to, in
  /// place of any it had. Refused ([PushAddressRefusedException]), keeping
  /// nothing, where the instance pushes to nobody, a session isn't a
  /// server-side one, the address is one the server may not push to (D10)
  /// or the keys aren't a device's.
  Future<void> register(
    Session session,
    PushRegistration registration,
  ) async {
    final settings = pushSettingsOf(session.serverpod);
    final authenticated = session.authenticated!;
    if (settings == null ||
        !Uuid.isValidUUID(fromString: authenticated.authId)) {
      throw PushAddressRefusedException(
        reason: PushAddressRefusal.unavailable,
      );
    }
    final p256dh = _bytes(registration.p256dh);
    final auth = _bytes(registration.auth);
    final address = Uri.tryParse(registration.address);
    if (address == null) {
      throw PushAddressRefusedException(reason: PushAddressRefusal.notHttps);
    }
    await checkedPushTarget(
      address,
      allowedHosts: settings.distributors,
      resolve: settings.resolve,
    );
    if (!areDeviceKeys(p256dh, auth)) {
      throw PushAddressRefusedException(reason: PushAddressRefusal.badKeys);
    }
    final sessionId = UuidValue.withValidation(authenticated.authId);
    final row = PushAddress(
      sessionId: sessionId,
      authUserId: authenticated.authUserId,
      transport: PushTransport.webPush,
      address: address.toString(),
      p256dh: registration.p256dh,
      auth: registration.auth,
      updatedAt: clock.now().toUtc(),
    );
    await session.db.transaction((transaction) async {
      // DELETE FROM "push_address" WHERE "sessionId" = $1
      await PushAddress.db.deleteWhere(
        session,
        where: (t) => t.sessionId.equals(sessionId),
        transaction: transaction,
      );
      // INSERT INTO "push_address" (…) VALUES (…)
      await PushAddress.db.insertRow(session, row, transaction: transaction);
    });
  }

  /// Tells the caller's running app each time something changed in a space
  /// it syncs (Halkyon's ADR 0054, D12): as it connects, so that it catches
  /// up, then whenever the server would push to its device, but for what
  /// the device wrote itself; each change, unfolded, whether or not the
  /// instance pushes. It lasts until the app closes it.
  Stream<ChangeNotice> changes(Session session) async* {
    final authenticated = session.authenticated!;
    // Listening before the first notice, so nothing told after it is lost.
    final told = session.messages.createStream<SpaceChange>(
      changesChannelOf(authenticated.authUserId),
    );
    yield ChangeNotice(opened: true);
    await for (final change in told) {
      if (change.fromSession?.uuid != authenticated.authId) {
        yield ChangeNotice(opened: false);
      }
    }
  }

  /// Forgets where the caller's device is pushed to: it signs out, or its
  /// person switched pushes off there; nothing where it had no address.
  Future<void> forget(Session session) async {
    final authId = session.authenticated!.authId;
    if (!Uuid.isValidUUID(fromString: authId)) {
      return;
    }
    // DELETE FROM "push_address" WHERE "sessionId" = $1
    await PushAddress.db.deleteWhere(
      session,
      where: (t) => t.sessionId.equals(UuidValue.withValidation(authId)),
    );
  }
}

Uint8List _bytes(ByteData data) =>
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
