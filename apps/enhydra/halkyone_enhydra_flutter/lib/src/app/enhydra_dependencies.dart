import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/core/device/no_speech.dart';
import 'package:halkyone_enhydra_flutter/src/core/device/screen_awake.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/bell_player.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/guide_player.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/data/enhydra_exporter.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/data/enhydra_importer.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/lesson_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/library_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/library_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_repository.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// A signed-in person's dependencies: who they are, their settings,
/// sittings and dreams on their own local database in their folder, which the sync
/// engine keeps in step with their other devices, every row sealed with
/// their key (ADR 0038, D7), and the device's bells and screen for sitting
/// (D5, D6). halkyone_app's `PersonScope` opens and disposes them with the
/// person.
class EnhydraPerson(
  /// Whose they are.
  final SignedIn person, {

  /// Their sync with the instance: where it stands, for Settings' card.
  required final SyncService sync,

  /// This device's registration with the instance, woken to sync while
  /// closed (Halkyon's ADR 0054); none where the device has no
  /// distributor library.
  final PushRegistrar? push,

  /// Their settings of Enhydra's, sealed and synced.
  required final SettingsRepository settings,

  /// The sittings they kept, sealed and synced.
  required final SittingRepository sittings,

  /// The dreams they wrote down, sealed and synced (D14).
  required final DreamRepository dreams,

  /// The instance's library, and the recordings kept on the device (D16).
  required final LibraryRepository library,

  /// The lessons of the library's courses they did, sealed and synced
  /// (D16).
  required final LessonRepository lessons,

  /// The device's bells; none in tests that don't say.
  final BellPlayer bells = const NoBells(),

  /// The device's screen, kept on while sitting; nothing in tests that
  /// don't say.
  final ScreenAwake screen = const NoScreenAwake(),

  /// The device's speech recognition, for dictating a dream (D15); none in
  /// tests that don't say.
  final SpeechInput speech = const NoSpeechInput(),

  /// The device's player of the library's recordings (D16); none in tests
  /// that don't say.
  final GuidePlayer guide = const NoGuidePlayer(),
  final Future<void> Function()? _onDispose,
}) implements Disposable {
  /// Writes everything they keep out as an archive (ADR 0075, D3).
  late final EnhydraExporter exporter = EnhydraExporter(
    settings: settings,
    sittings: sittings,
    dreams: dreams,
    lessons: lessons,
  );

  /// Reads an archive of everything back (ADR 0075, D4).
  late final EnhydraImporter importer = EnhydraImporter(
    settings: settings,
    sittings: sittings,
    dreams: dreams,
    lessons: lessons,
  );

  /// Closes what was opened for the person.
  @override
  Future<void> dispose() async {
    await _onDispose?.call();
  }
}

/// Opens a signed-in person's dependencies ([EnhydraDependencies.openPerson]).
typedef OpenEnhydraPerson = Future<EnhydraPerson> Function(SignedIn person);

/// The app's composition root on one instance, built as the instance opens and
/// handed down through halkyone_app's [AppScope] (`InstanceGate`), whose parts
/// it provides ([AppDependencies]). Tests build it with halkyone_app's fakes.
class EnhydraDependencies({
  /// The server's name as people know it (its host), for messages about it.
  @override required final String serverName,

  /// Who is signed in, and signing in and out.
  @override required final AuthRepository auth,

  /// Signing in with a password and TOTP, and what keeps an account (ADR
  /// 0017), and with a passkey beside it (Halkyon's ADR 0084, D15).
  @override required final PasswordRepository passwords,

  /// What the instance's operators do there (Halkyon's ADR 0021,
  /// D21 to D24). Enhydra's server is a member of the instance, which leaves
  /// the operators' work to the register's service, so it shows nothing
  /// until Enhydra's server holds the register.
  @override required final InstanceOperatorRepository instanceOperators,

  /// The person's agents (Halkyon's ADR 0044, D45).
  @override required final AgentRepository agents,

  /// The assistants the operator granted the person (Halkyon's ADR
  /// 0021, step 2). A member of the instance offers none for now, so Enhydra
  /// shows none; it asks all the same, as an instance whose register Enhydra's
  /// server holds would answer.
  @override required final AssistantRepository assistants,

  /// Granting assistants, as the instance's operators do (ADR 0021); as
  /// [instanceOperators], nothing on a member.
  @override required final AssistantOperatorRepository assistantOperators,

  /// Keeps a file the app made where the person chooses (a recovery phrase,
  /// recovery codes).
  @override required final FileSaver fileSaver,

  /// Whether the person stays signed in once the app is closed: on a
  /// device, its keyring always keeps them (Halkyon's ADR 0046, D12).
  @override final SignInKeeping keeping = const DeviceSignInKeeping(),

  /// Lets the person pick a file of the device (their profile's picture).
  @override required final FilePicker files,

  /// People's public profiles on the instance, the person's own among them:
  /// one for every Halkyon app (decided 2026-11-02).
  @override required final PublicProfileRepository profiles,

  /// Where the source of what the instance runs is, as its basics name it
  /// (halkyone_base): both licences ask to offer it, which About does
  /// ([sourceCodeUrl]).
  required final Future<String> Function() _sourceCodeUrl,

  /// Opens a signed-in person's dependencies ([openPerson]).
  required final OpenEnhydraPerson _openPerson,

  /// This build's version and number, which Settings shows at its foot so
  /// that a report can name the release; none in tests that don't say.
  final ({String version, int? build}) appVersion = (version: '', build: null),
  final Future<void> Function()? _onDispose,
}) implements AppDependencies<EnhydraPerson> {
  /// The dependencies above [context] ([AppScope]).
  static EnhydraDependencies of(BuildContext context) =>
      AppScope.of<EnhydraDependencies>(context);

  @override
  Future<EnhydraPerson> openPerson(SignedIn person) => _openPerson(person);

  /// [person]'s sync, for a run a push woke (Halkyon's ADR 0054, D4), with
  /// what else opens for them: Enhydra starts nothing the run must not.
  Future<PushedPerson> openSync(SignedIn person) async {
    final opened = await openPerson(person);
    return PushedPerson(sync: opened.sync, close: opened.dispose);
  }

  @override
  Future<String> sourceCodeUrl() => _sourceCodeUrl();

  /// Releases what opening it opened.
  @override
  Future<void> dispose() async {
    await _onDispose?.call();
  }
}

/// A person's practice, sealed on Serverpod's sync (Halkyon's ADR 0084).
typedef EnhydraData = ({
  SettingsRepository settings,
  SittingRepository sittings,
  DreamRepository dreams,
  LessonRepository lessons,
});

/// The device's parts a person's practice plays on.
typedef EnhydraDeviceParts = ({
  BellPlayer bells,
  ScreenAwake screen,
  SpeechInput speech,
  GuidePlayer guide,
});

/// [person]'s dependencies over their [data] and the instance's [library],
/// with what this device keeps for them in [folder]: the library's last
/// catalogue and the recordings kept (D16). [close] runs once the
/// repositories are closed, closing what they were kept on.
EnhydraPerson enhydraPersonOn(
  SignedIn person,
  Directory folder, {
  required SyncService sync,
  required PushRegistrar? push,
  required EnhydraData data,
  required LibraryGateway library,
  required EnhydraDeviceParts device,
  required Future<void> Function() close,
}) {
  final (:settings, :sittings, :dreams, :lessons) = data;
  // The library's last catalogue and the recordings kept, in the person's
  // folder, which goes with them (D16).
  final libraryRepository = LibraryRepository(
    library,
    store: FileCatalogueStore(File(p.join(folder.path, 'library.json'))),
    downloads: FileLibraryDownloads(
      Directory(p.join(folder.path, 'library')),
    ),
  );
  return EnhydraPerson(
    person,
    sync: sync,
    push: push,
    settings: settings,
    sittings: sittings,
    dreams: dreams,
    library: libraryRepository,
    lessons: lessons,
    bells: device.bells,
    screen: device.screen,
    speech: device.speech,
    guide: device.guide,
    onDispose: () async {
      try {
        await settings.dispose();
        await sittings.dispose();
        await dreams.dispose();
        await lessons.dispose();
        await device.guide.stop();
      } finally {
        await close();
      }
    },
  );
}

/// What the dependencies on every instance share: the device's own parts,
/// made once when the app starts, outliving every switch of instance.
class EnhydraDevice({
  /// The app's support folder, where the device keeps its files.
  required final String support,

  /// Where the device keeps what it holds of the account on each instance.
  required final InstanceStorage storage,

  /// What the device keeps (Halkyon's ADR 0046, D15): its own shelf and
  /// each instance's home, kept where [storage] says.
  required final DeviceAppHome home,

  /// This build's number (after the `+` in the pubspec's version), shown
  /// with the version; null where it has none.
  required final int? appBuild,

  /// This build's version (before the `+`).
  final String appVersion = '',

  /// The bells, one player for the whole app (ADR 0038, D5).
  final BellPlayer bells = const NoBells(),

  /// The screen, kept on while sitting (D6).
  final ScreenAwake screen = const NoScreenAwake(),

  /// The device's speech recognition, for dictating a dream (D15).
  final SpeechInput speech = const NoSpeechInput(),

  /// The player of the library's recordings, one for the whole app (D16).
  final GuidePlayer guide = const NoGuidePlayer(),

  /// What sync may do on the network the device is on (Halkyon's ADR
  /// 0042): every person's on this device.
  final MobileDataGate? mobileData,

  /// Whether the device is woken to sync while the app is closed
  /// (Halkyon's ADR 0054): every person's on this device, on Android.
  final PushWake? push,
}) {
  /// How long the recogniser may wait through a pause while a dream is
  /// told, and how long one listen may last: as long as the platform allows
  /// (Android stops sooner whatever is asked), Dictation listening again
  /// after each (D15).
  static const dictationPause = Duration(seconds: 30);
  static const dictationListen = Duration(minutes: 10);

  /// Makes them, [builtIn] being the instance the build names.
  static Future<EnhydraDevice> create({required Instance builtIn}) async {
    final package = await PackageInfo.fromPlatform();
    final support = (await getApplicationSupportDirectory()).path;
    final storage = InstanceStorage(support, builtIn: builtIn);
    final home = DeviceAppHome(support, storage: storage);
    return EnhydraDevice(
      support: support,
      mobileData: await MobileDataGate.forDevice(
        home.shelf.document('mobile_data.json'),
      ),
      push: await PushWake.open(
        home.shelf.document('push.json'),
        distributor: await UnifiedPushDistributor.forDevice(),
      ),
      storage: storage,
      home: home,
      appBuild: int.tryParse(package.buildNumber),
      appVersion: package.version,
      bells: AudioplayersBellPlayer(),
      screen: const WakelockScreenAwake(),
      guide: AudioplayersGuidePlayer(),
      // On the device where Android can (D15): a dream is the person's own.
      speech: DeviceSpeechInput(
        preferOnDevice: true,
        pauseFor: dictationPause,
        listenFor: dictationListen,
      ),
    );
  }
}
