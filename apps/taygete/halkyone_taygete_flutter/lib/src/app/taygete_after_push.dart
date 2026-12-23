import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/app/serverpod_taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';

/// A push woke the closed app (Halkyon's ADR 0054, D4): each person signed
/// in on the device synced, headless, unless the app is open. Their
/// database and sync alone: no band, Health Connect, offline maps or music,
/// and nothing after the sync (the developer's, 19 Nov 2026).
Future<void> syncTaygeteAfterPush(
  TaygeteDevice device,
  InstanceChoice instances,
) => runAfterPush(
  lock: AndroidRunLock.forDevice(),
  instances: instances.known,
  distributor: device.push?.source,
  open: (instance) async {
    final dependencies = await serverpodTaygeteDependencies(instance, device);
    if (dependencies.auth.status case final SignedIn signedIn) {
      final person = await dependencies.openSync(signedIn);
      return PushedPerson(
        sync: person.sync,
        close: () async {
          await person.close();
          await dependencies.dispose();
        },
      );
    }
    await dependencies.dispose();
    return null;
  },
);
