import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/app/serverpod_enhydra_dependencies.dart';

/// A push woke the closed app (Halkyon's ADR 0054, D4): each person signed
/// in on the device synced, headless, unless the app is open; nothing runs
/// after the sync (the developer's, 19 Nov 2026).
Future<void> syncEnhydraAfterPush(
  EnhydraDevice device,
  InstanceChoice instances,
) => runAfterPush(
  lock: AndroidRunLock.forDevice(),
  instances: instances.known,
  distributor: device.push?.source,
  open: (instance) async {
    final dependencies = await serverpodEnhydraDependencies(instance, device);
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
