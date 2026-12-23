import 'dart:io';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/app/start/halkyon_root.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/sound_player.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/serverpod_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/version/app_version.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/isolate_anki_package_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/device_archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionary_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/file_device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/japanese_analyser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdfrx_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platforms.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/loopback_host.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The app on a device: the instances it keeps accounts on, [builtIn]
/// being the one the build names (the first offered, and the one installs
/// from before the choice go on with), and its own parts; once a headless
/// run after a push ended, at most 30 seconds later (ADR 0054, D5).
Future<Widget> startHalkyon({required Instance builtIn}) async {
  await AndroidRunLock.forDevice().openApp();
  final (device, instances) = await _openDevice(builtIn);
  return halkyonRoot(
    device: device,
    choice: instances,
    // An instance chosen before: the app ran on this device already.
    usedBefore: instances.current != null,
    checker: ServerpodInstanceChecker(app: 'halkyon'),
  );
}

/// A push woke the closed app (ADR 0054, D4): each person signed in on the
/// device synced, headless, unless the app is open.
Future<void> syncHalkyonAfterPush({required Instance builtIn}) async {
  final (device, instances) = await _openDevice(builtIn);
  await runAfterPush(
    lock: AndroidRunLock.forDevice(),
    instances: instances.known,
    distributor: device.push?.source,
    open: (instance) async {
      final dependencies = await serverpodDependencies(instance, device);
      if (dependencies.auth.status case final SignedIn signedIn) {
        final person = await dependencies.openPerson(signedIn);
        return PushedPerson(
          sync: person.sync,
          close: () async {
            await person.dispose();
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
Future<(DeviceParts, InstanceChoice)> _openDevice(Instance builtIn) async {
  final support = (await getApplicationSupportDirectory()).path;
  final storage = InstanceStorage(support, builtIn: builtIn);
  final device = await openDeviceParts(support, storage: storage);
  final instances = InstanceChoice(
    // The device's small documents, in its support folder (ADR 0046, D9).
    DocumentInstanceStore(device.home.shelf.document('instances.json')),
    builtIn: builtIn,
    forget: storage.forget,
    sharesStorage: storage.sharesWith,
  );
  await instances.load(usedBefore: storage.usedBefore());
  return (device, instances);
}

/// The device's parts, kept in [support], each instance's where [storage]
/// says.
Future<DeviceParts> openDeviceParts(
  String support, {
  required InstanceStorage storage,
}) async {
  final package = await PackageInfo.fromPlatform();
  final cache = (await getApplicationCacheDirectory()).path;
  final home = DeviceAppHome(support, storage: storage);
  await PdfrxEngine.initialize();
  final shelf = home.shelf;
  return DeviceParts(
    home: home,
    appVersion: AppVersion(
      version: package.version,
      build: package.buildNumber,
    ),
    sounds: AudioplayersSoundPlayer(),
    pomodoro: pomodoroPlatform(support),
    deviceSettingsStore: DocumentDeviceSettingsStore(
      shelf.document('device_settings.json'),
    ),
    mobileData: await MobileDataGate.forDevice(
      shelf.document('mobile_data.json'),
    ),
    push: await PushWake.open(
      shelf.document('push.json'),
      distributor: await UnifiedPushDistributor.forDevice(),
    ),
    jellyfin: JellyfinRepository(
      (device) => HttpJellyfinGateway(http.Client(), device: device),
      SecureJellyfinStore(),
      deviceName: switch (Platform.operatingSystem) {
        'linux' => 'Linux',
        'windows' => 'Windows',
        'macos' => 'macOS',
        'android' => 'Android',
        'ios' => 'iOS',
        final other => other,
      },
      appVersion: package.version,
    ),
    // The device's, downloaded through the instance in use.
    dictionaries: (client) => FileDeviceDictionaries.open(
      ServerpodDeviceDictionaryGateway(client, http.Client()),
      IsolateJapaneseAnalyser(),
      folder: Directory(p.join(support, 'dictionaries')),
    ),
    accountCrypto: SodiumAccountCrypto(),
    ankiPackages: IsolateAnkiPackageReader(),
    archives: IsolateArchiveReader(),
    exportArchiver: IsolateExportArchiver(),
    editors: practisesInEditors ? HttpLoopbackHost() : null,
    // Books read from Jellyfin, in the system's cache, which it may clear
    // (Halkyon's ADR 0048, D4).
    bookCache: (authUserId) => DirectoryFileCache(
      Directory(p.join(cache, 'people', authUserId, 'jellyfin_books')),
    ),
  );
}
