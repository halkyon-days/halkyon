import 'dart:developer';

import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/push/push_distributor.dart';
import 'package:halkyone_app/src/push/run_lock.dart';
import 'package:halkyone_app/src/sync/sync_service.dart';

/// The argument UnifiedPush starts the app's `main` with, in an engine of
/// its own, when a push comes while the app is closed (ADR 0054, D4).
const pushedStart = '--unifiedpush-bg';

/// Whether [args] are a push's start of the closed app: run
/// [runAfterPush], not the app.
bool startedByPush(List<String> args) => args.contains(pushedStart);

/// What a headless run opened of one person: their [sync], started, and
/// the app's catching up after it, then [close].
class const PushedPerson({
  required final SyncService sync,

  /// The app's hook after a sync that went through: a sync brings what
  /// another device changed, which the app may tell of (D4).
  final Future<void> Function()? catchUp,

  /// Closes what was opened: the person's, then the instance's.
  required final Future<void> Function() close,
});

/// The headless run after a push woke the closed app (Halkyon's ADR 0054,
/// D4, D5): unless the app is open or another run under way ([lock]), for
/// each of [instances] someone is signed in on, [open] opens their data as
/// the app does, one sync runs (as the device's mobile-data setting allows)
/// and, where it went through, the app catches up. One instance after
/// another, each closed before the next; an instance [open] finds nobody
/// signed in on (null) is unregistered with the [distributor].
Future<void> runAfterPush({
  required RunLock lock,
  required List<Instance> instances,
  required Future<PushedPerson?> Function(Instance instance) open,
  PushDistributor? distributor,
}) async {
  if (!await lock.claimRun()) {
    return;
  }
  try {
    for (final instance in instances) {
      try {
        final person = await open(instance);
        if (person == null) {
          await distributor?.unregister('$instance');
          continue;
        }
        try {
          final sync = person.sync;
          await sync.idle;
          final status = sync.status;
          if (status.failure == null && !status.heldBack) {
            await person.catchUp?.call();
          }
        } finally {
          await person.close();
        }
      } on Object catch (error, st) {
        log(
          'A run after a push failed on ${instance.name}',
          name: 'Push',
          error: error,
          stackTrace: st,
        );
      }
    }
  } finally {
    await lock.releaseRun();
  }
}
