import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    show Client;
import 'package:halkyone_halkyon_flutter/src/companion/data/web_app_address.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/sound_player.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/version/app_version.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/media_players.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/photo_picker.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/web_search.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_suggestion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/data/stroke_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/loopback_host.dart';

/// Opens the dependencies of one signed-in person.
typedef OpenPerson = Future<PersonDependencies> Function(SignedIn person);

/// The app's composition root on one instance: everything the features depend
/// on, built as the instance opens and handed down through halkyone_app's
/// [AppScope] (`InstanceGate`), whose parts it provides ([AppDependencies]).
///
/// Features get repositories only, never gateways or the Serverpod client.
/// Tests build it with fakes (`test/support/test_dependencies.dart`).
class Dependencies({
  /// The server's name as people know it (its host), for messages about it.
  @override required final String serverName,

  /// Who is signed in, and signing in and out.
  @override required final AuthRepository auth,

  /// Signing in with a password and TOTP, and what keeps an account (ADR
  /// 0017).
  @override required final PasswordRepository passwords,

  /// What the instance's operators do there (ADR 0021, D21 to D24).
  @override required final InstanceOperatorRepository instanceOperators,

  /// The person's agents (Halkyon's ADR 0044, D45).
  @override required final AgentRepository agents,

  /// The assistants the operator granted the person, and asking them or
  /// the person's own (ADR 0021, step 2).
  @override required final AssistantRepository assistants,

  /// Granting assistants, as the instance's operators do (ADR 0021).
  @override required final AssistantOperatorRepository assistantOperators,

  /// Where the source of what the instance runs is, as it says
  /// ([sourceCodeUrl]).
  required final Future<String> Function() _sourceCodeUrl,

  /// The dictionaries the instance holds.
  required final DictionaryRepository dictionaries,

  /// Japanese's dictionaries on this device, which the dictionaries above
  /// cut lines with where they can (ADR 0012).
  required final DeviceDictionaries deviceDictionaries,

  /// Opens a signed-in person's local data ([openPerson]).
  required final OpenPerson _openPerson,

  /// The region maps the app bundles, for map questions.
  required final GeoMapRepository maps,

  /// How kanji and kana are written, as the app bundles it (KanjiVG).
  required final StrokeRepository strokes,

  /// Plays the sounds in content.
  required final SoundPlayer sounds,

  /// Lets the person pick files to import.
  @override required final FilePicker files,

  /// People's public profiles on the instance, the person's own among them:
  /// one for every Halkyon app (decided 2026-11-02).
  @override required final PublicProfileRepository profiles,

  /// Lets the person keep files the app made, such as exports.
  @override required final FileSaver fileSaver,

  /// Whether the person stays signed in once the app is closed: on a
  /// device, its keyring always keeps them (Halkyon's ADR 0046, D12).
  @override final SignInKeeping keeping = const DeviceSignInKeeping(),

  /// Plays the YouTube videos in content.
  required final YoutubeVideos videos,

  /// Opens and shows PDFs.
  required final PdfEngine pdfEngine,

  /// Reads Anki packages to import.
  required final AnkiPackageReader ankiPackages,

  /// Reads archives to import.
  required final ArchiveReader archives,

  /// Packs exports with files into a `.zip`.
  required final ExportArchiver exportArchiver,

  /// Keeps the device's own settings, such as its appearance.
  required final DeviceSettingsStore deviceSettingsStore,

  /// The device's settings as they were kept, read before the app shows, so
  /// that its first frame already has the chosen look and language.
  required final DeviceSettings deviceSettings,

  /// Which release of the app this is.
  required final AppVersion appVersion,

  /// What the system shows of the Pomodoro timer, and its alerts.
  required final PomodoroPlatform pomodoro,

  /// Searches the web for questions.
  required final WebSearch webSearch,

  /// Turns a question spoken into its words, on the device (D67).
  required final SpeechInput speech,

  /// Photos taken or picked to go with a question (D67).
  required final PhotoPicker photos,

  /// The person's own Jellyfin server, to watch and learn from: the
  /// device's, kept across instances.
  required final JellyfinRepository jellyfin,

  /// The Jellyfin server the instance suggests, if any.
  required final JellyfinSuggestion jellyfinSuggestion,

  /// The instance's web app, if it serves one: the reading companion's link
  /// to the rest of the library (ADR 0047, D18).
  required final WebAppAddress webAppAddress,

  /// Plays videos streamed from a server.
  required final MediaPlayers mediaPlayers,
  final Future<void> Function()? _onDispose,
}) implements AppDependencies<PersonDependencies> {
  /// The dependencies above [context] ([AppScope]).
  static Dependencies of(BuildContext context) =>
      AppScope.of<Dependencies>(context);

  @override
  Future<PersonDependencies> openPerson(SignedIn person) => _openPerson(person);

  @override
  Future<String> sourceCodeUrl() => _sourceCodeUrl();

  /// Releases what opening it opened.
  @override
  Future<void> dispose() async {
    await _onDispose?.call();
  }
}

/// What the dependencies on every instance share: the device's own parts,
/// made once when the app starts, outliving every switch of instance; on a
/// device by `openDeviceParts` (`start/device_start.dart`), in a browser by
/// its own (`start/browser_start.dart`, Halkyon's ADR 0046, D16).
class DeviceParts({
  /// What the device keeps (Halkyon's ADR 0046, D15): its own shelf and
  /// each instance's home.
  required final AppHome home,

  /// Which release of the app this is.
  required final AppVersion appVersion,

  /// Plays the sounds in content.
  required final SoundPlayer sounds,

  /// What the system shows of the Pomodoro timer, and its alerts.
  required final PomodoroPlatform pomodoro,

  /// Keeps the device's own settings, such as its appearance.
  required final DeviceSettingsStore deviceSettingsStore,

  /// The device's way to the person's Jellyfin server.
  required final JellyfinRepository jellyfin,

  /// Japanese's dictionaries on the device, downloaded through the
  /// instance a client reaches (ADR 0012); none in a browser.
  required final DeviceDictionaries Function(Client client) dictionaries,

  /// The account's cryptography, away from the UI's thread.
  required final AccountCrypto accountCrypto,

  /// Reads Anki packages, away from the UI's thread.
  required final AnkiPackageReader ankiPackages,

  /// Reads Halkyon's archives, away from the UI's thread.
  required final ArchiveReader archives,

  /// Zips an export with its files, away from the UI's thread.
  required final ExportArchiver exportArchiver,

  /// Where a person's books from Jellyfin are kept, by their id (Halkyon's
  /// ADR 0048, D4): the system's cache on a device, the session in a
  /// browser.
  required final FileCache Function(String authUserId) bookCache,

  /// What sync may do on the network the device is on (Halkyon's ADR
  /// 0042): every person's on this device.
  required final MobileDataGate mobileData,

  /// Whether the device is woken to sync while the app is closed (ADR
  /// 0054): every person's on this device, on Android.
  final PushWake? push,

  /// Where an editor on this machine reaches the app (ADR 0082, D7); null
  /// where none can, as in a browser or on a phone.
  final LoopbackHost? editors,

  /// Whether the browser keeps what the app stores (ADR 0046, D5); null on
  /// a device.
  final StorageKeeping? storage,
});
