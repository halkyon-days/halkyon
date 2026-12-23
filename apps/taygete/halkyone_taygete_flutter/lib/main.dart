import 'dart:io';

import 'package:flutter/services.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/file_documents.dart';
import 'package:halkyone_taygete_flutter/src/app/licences.dart';
import 'package:halkyone_taygete_flutter/src/app/serverpod_taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_after_push.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_app.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // every error nothing caught kept for About's Copy diagnostics
  captureErrors();
  // Noto Sans' and Lucide's notices (halkyone_ui), the flags' and Unicode
  // CLDR's (halkyone_app), and Polar's where its SDK is linked, on Android.
  registerFontLicenses();
  registerHalkyonAppLicenses();
  if (Platform.isAndroid) {
    registerPolarLicense();
  }
  // The instance the build names (`--dart-define=SERVER_URL=…`, or
  // `assets/config.json`): the first offered at the first start.
  final builtIn = Instance.parse(await builtInServerUrl())!;
  // A push woke the closed app: sync, headless (Halkyon's ADR 0054, D4).
  final pushed = startedByPush(args);
  if (!pushed) {
    // Once a headless run after a push ended, at most 30 seconds later
    // (D5).
    await AndroidRunLock.forDevice().openApp();
  }
  final device = await TaygeteDevice.create(builtIn: builtIn);
  // The device's small documents, in its support folder (ADR 0046, D9).
  final deviceShelf = FileDocumentShelf(Directory(device.support));
  final instances = InstanceChoice(
    DocumentInstanceStore(deviceShelf.document('instances.json')),
    builtIn: builtIn,
    forget: device.storage.forget,
    sharesStorage: device.storage.sharesWith,
  );
  await instances.load(usedBefore: device.storage.usedBefore());
  if (pushed) {
    await syncTaygeteAfterPush(device, instances);
    return;
  }
  // The device's appearance and language, read before the first frame so
  // that it opens in them.
  final look = await LookCubit.open(
    DocumentLookStore(deviceShelf.document('look.json')),
  );
  runApp(
    WhatsNewScope(
      whatsNew: WhatsNew(
        AssetWhatsNewSource(rootBundle),
        DocumentWhatsNewStore(deviceShelf.document('whats_new.json')),
        version: device.appVersion,
      ),
      // An instance chosen before: the app ran on this device already.
      usedBefore: instances.current != null,
      child: TaygeteApp(
        choice: instances,
        // Only an instance of Taygete: one of another Halkyon app's
        // answers too, but holds nothing of this app's.
        checker: ServerpodInstanceChecker(app: 'taygete'),
        appBuild: device.appBuild,
        shelf: deviceShelf,
        open: (instance) => serverpodTaygeteDependencies(instance, device),
        look: look,
      ),
    ),
  );
}
