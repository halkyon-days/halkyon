import 'dart:io';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/serverpod_myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/start/myrmex_root.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/data/calendar_feeds.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// The app on a device: the instances it keeps accounts on, [builtIn]
/// being the one the build names (the first offered at the first start),
/// and its own parts; once a headless run after a push ended, at most 30
/// seconds later (Halkyon's ADR 0054, D5).
Future<Widget> startMyrmex({required Instance builtIn}) async {
  await AndroidRunLock.forDevice().openApp();
  final (device, instances) = await _openDevice(builtIn);
  return await myrmexRoot(
    device: device,
    choice: instances,
    // An instance chosen before: the app ran on this device already.
    usedBefore: instances.current != null,
    checker: ServerpodInstanceChecker(app: 'myrmex'),
  );
}

/// A push woke the closed app (Halkyon's ADR 0054, D4): each person
/// signed in on the device synced, headless, unless the app is open.
Future<void> syncMyrmexAfterPush({required Instance builtIn}) async {
  final (device, instances) = await _openDevice(builtIn);
  await runAfterPush(
    lock: AndroidRunLock.forDevice(),
    instances: instances.known,
    distributor: device.push?.source,
    open: (instance) async {
      final dependencies = await serverpodMyrmexDependencies(instance, device);
      if (dependencies.auth.status case final SignedIn signedIn) {
        final person = await dependencies.openPerson(signedIn);
        return PushedPerson(
          sync: person.sync,
          // The members read anew, the assignee's reminders given and the
          // notices told (ADR 0054, D8).
          catchUp: person.catchUp,
          // Their reminders stay: they are still the device's person.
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
}

/// The device's parts and the instances it keeps accounts on.
Future<(MyrmexDevice, InstanceChoice)> _openDevice(Instance builtIn) async {
  final support = (await getApplicationSupportDirectory()).path;
  final storage = InstanceStorage(support, builtIn: builtIn);
  final device = await MyrmexDevice.create(
    // The device's small documents, in its support folder (ADR 0046, D9).
    home: DeviceAppHome(support, storage: storage),
    reminders: await systemReminders(),
    locationReminders: Platform.isAndroid
        ? const AndroidLocationReminders()
        : const NoLocationReminders(),
    accountCrypto: SodiumAccountCrypto(),
    opener: SystemFileOpener(await getTemporaryDirectory()),
    calendarFeeds: HttpCalendarFeeds(),
  );
  final instances = InstanceChoice(
    DocumentInstanceStore(device.home.shelf.document('instances.json')),
    builtIn: builtIn,
    forget: storage.forget,
    sharesStorage: storage.sharesWith,
  );
  await instances.load(usedBefore: storage.usedBefore());
  return (device, instances);
}
