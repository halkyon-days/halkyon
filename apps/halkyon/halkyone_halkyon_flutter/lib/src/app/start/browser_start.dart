import 'dart:typed_data';

import 'package:halkyone_app/browser.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_browser/halkyone_browser.dart' show SessionFileCache;
import 'package:halkyone_browser/web_worker.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/app/start/halkyon_root.dart';
import 'package:halkyone_halkyon_flutter/src/app/worker/task_parts.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/sound_player.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:halkyone_halkyon_flutter/src/core/version/app_version.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The app in a browser (Halkyon's ADR 0046, D10, D16): on the instance
/// whose subdomain serves the page, [builtIn] while developing elsewhere,
/// with no other to choose; its parts in the browser's storage.
Future<Widget> startHalkyon({required Instance builtIn}) async {
  final instance = Instance.servingPage(Uri.base, built: builtIn);
  final home = await openBrowserAppHome(appName: 'halkyon', instance: instance);
  final device = await browserDeviceParts(home, builtIn: instance);
  return halkyonRoot(
    device: device,
    choice: InstanceChoice.only(instance),
    // The app's documents in this browser: it ran here before.
    usedBefore:
        await home.shelf.document('device_settings.json').read() != null,
    // Left out of the build's font manifest, so the page doesn't fetch some
    // 41 MB before it shows anything (D20).
    fonts: LazyCjkFonts(loadBundledFont),
  );
}

/// What the app in a browser shares across instances, on [home]: the web
/// app's and the reading companion's (ADR 0047), [builtIn]'s keeping
/// holding the Jellyfin server's sign-in.
Future<DeviceParts> browserDeviceParts(
  BrowserAppHome home, {
  required Instance builtIn,
}) async {
  final package = await PackageInfo.fromPlatform();
  // PDFium (5 MB) is fetched as the first PDF opens, not here (D20).
  final shelf = home.shelf;
  final keeping = home.of(builtIn).keeping;
  return DeviceParts(
    home: home,
    appVersion: AppVersion(
      version: package.version,
      build: package.buildNumber,
    ),
    sounds: AudioplayersSoundPlayer(),
    // The timer shows in the app alone: a page posts no notification of
    // its own while closed.
    pomodoro: const NoPomodoroPlatform(),
    deviceSettingsStore: DocumentDeviceSettingsStore(
      shelf.document('device_settings.json'),
    ),
    mobileData: await MobileDataGate.forDevice(
      shelf.document('mobile_data.json'),
    ),
    // Whether the browser keeps the rows, which Settings › Sync says (D5).
    storage: home.storage,
    jellyfin: JellyfinRepository(
      (device) => HttpJellyfinGateway(http.Client(), device: device),
      // As the session is kept (D16).
      KeptJellyfinStore(keeping.text('jellyfin')),
      deviceName: 'Browser',
      appVersion: package.version,
    ),
    // Words are looked up through the instance (D16).
    dictionaries: (client) => const NoDeviceDictionaries(),
    // Each step in a crypto worker of its own, with sodium.js (D17).
    accountCrypto: TaskAccountCrypto(cryptoWorker),
    // Each call in a Halkyon worker of its own (D17); Anki's compression
    // decodes in WebAssembly alone (D7).
    ankiPackages: _webAssembly
        ? TaskAnkiPackageReader(_halkyonWorker)
        : const _NoAnkiReaderInJavaScript(),
    archives: TaskArchiveReader(_halkyonWorker),
    exportArchiver: TaskExportArchiver(_halkyonWorker),
    // For the session alone, as the person's files (D5; ADR 0048, D4).
    bookCache: (authUserId) => SessionFileCache(),
  );
}

/// Halkyon's worker (`web_worker/halkyon_worker.dart`), its build the page's.
const _halkyonWorker = WebWorkerScript(name: 'halkyon_worker');

/// Whether the page runs its WebAssembly build.
const _webAssembly = bool.fromEnvironment('dart.tool.dart2wasm');

/// In the page's JavaScript build, whose numbers can't decode Anki's
/// compression (D7): refuses each package, saying so.
final class const _NoAnkiReaderInJavaScript() implements AnkiPackageReader {
  @override
  Future<AnkiPackage> read(Uint8List bytes) async =>
      throw const AnkiPackageException(AnkiPackageProblem.needsWebAssembly);
}

/// No push wakes the app in a browser (ADR 0054, D3).
Future<void> syncHalkyonAfterPush({required Instance builtIn}) async {}
