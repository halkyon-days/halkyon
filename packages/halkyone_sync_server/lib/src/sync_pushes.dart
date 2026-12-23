import 'dart:async';

import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// Pushes to a space's members once the sync engine stored a device's rows
/// there (Halkyon's ADR 0054, D2): sets the engine's hook on [pod], after it
/// is made and before it starts. Only merges received from a device push;
/// what this server sent a device changed nothing here (ADR 0084, D8: the
/// fork's `onOfflineSyncInboundMerge`, which offline sync 1.0.0's events by
/// direction replace). The sync goes on without waiting.
void pushAfterSync(Serverpod pod) => pod.configureOfflineSync(
  onMergeSuccess: (session, event) {
    if (event is OfflineSyncReceivedMerge) {
      unawaited(
        pushOnInboundMerge(session, event.spaceUuid, event.syncingUserId),
      );
    }
  },
);

/// Pushes that [user]'s sync over [syncing] stored rows in [space], to all
/// but the device whose session it is, on a session of the pod's own, as
/// the sync's ends with it; a failure is logged.
Future<void> pushOnInboundMerge(
  Session syncing,
  UuidValue space,
  UuidValue user,
) async {
  final authId = syncing.authenticated?.authId;
  final fromSession = authId != null && Uuid.isValidUUID(fromString: authId)
      ? UuidValue.withValidation(authId)
      : null;
  final session = await syncing.serverpod.createSession(enableLogging: false);
  try {
    await pushSpaceChanged(session, space, by: user, fromSession: fromSession);
  } on Object catch (err, st) {
    session.log(
      'Pushing after a sync failed.',
      level: LogLevel.error,
      exception: err,
      stackTrace: st,
    );
  } finally {
    await session.close();
  }
}
