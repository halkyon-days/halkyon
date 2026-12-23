import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';

/// [SpaceSetup] on the device's sync: a new space reaches the device by a
/// sync, which brings the person's membership of it (the engine's grant,
/// Halkyon's ADR 0044, D15); then its first key is made and sealed to them
/// (D3), and the top studyset is placed through the router (D24).
class SyncSpaceSetup(
  final SyncService _sync,
  final SpaceLookup _lookup,
  final SpaceRouter _router,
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
      _router.forget();
      if ((await _lookup.sharedStudysets()).containsKey(space)) {
        await _keys.newKey(space);
        return;
      }
    }
    throw const SharingRefused(SharingRefusal.notReached);
  }

  @override
  void placeIn(String studysetId, String space) =>
      _router.placeIn(studysetId, space);
}
