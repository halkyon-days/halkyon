import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';

/// [SpaceSetup] on the device's sync, as Halkyon's: a new space reaches the
/// device by a sync, which brings the person's membership of it (the
/// engine's grant, ADR 0052, D15); then its first key is made and sealed
/// to them (Halkyon's ADR 0044, D3).
class SyncSpaceSetup(
  final SyncService _sync,

  /// The shared spaces the person is a member of, as the engine has them
  /// (`SyncRowSpaceLookup.sharedSpaces`).
  final Future<Set<String>> Function() _sharedSpaces,
  final SharedSpaceKeys _keys,

  /// Whether this device holds the account's keys.
  final bool Function() _canSeal, {

  /// How long each sync is waited for.
  final Duration wait = const Duration(seconds: 30),

  /// How many syncs are tried before the space counts as not reached.
  final int tries = 3,
}) implements SpaceSetup {
  @override
  bool get canSeal => _canSeal();

  @override
  Future<void> ready(String space) async {
    for (var i = 0; i < tries; i++) {
      final synced = _sync.synced.first;
      _sync.syncNow();
      try {
        await synced.timeout(wait);
      } on TimeoutException {
        continue;
      }
      if ((await _sharedSpaces()).contains(space)) {
        await _keys.newKey(space);
        return;
      }
    }
    throw const ProjectSharingRefused(ProjectSharingRefusal.notReached);
  }
}
