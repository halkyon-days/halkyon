import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/data/taygete_exporter.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/data/taygete_importer.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/chosen_place_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/android_health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_connect.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/android_loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/firmware_relay_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/polar_loop.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_source_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/offline_maps.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/widget/map_tiles.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/data/movement_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/data/moving_more.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_library.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/android_recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/announce_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/device_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/place_search_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_files.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_session_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Where a device records workouts (ADR 0030, D13, D18, D27, D28): its
/// recorder, and the person's recording file, their devices (strap, rower,
/// the bike's sensors, D49) in their folder, and the activities they have
/// announced (D49).
typedef RecordingDevice = ({
  RecorderPlatform platform,
  File file,
  Map<DeviceKind, DeviceStore> devices,
  AnnounceStore announces,
});

/// A signed-in person's dependencies: who they are and their workouts,
/// sealed and synced with their other devices, where the device records, and the
/// instance's map. halkyone_app's `PersonScope` opens and
/// disposes them with the person.
class TaygetePerson(
  /// Whose they are.
  final SignedIn person, {

  /// What sends their changes and brings their other devices' (D14):
  /// Settings' Sync card and the cog's dot follow it.
  required final SyncService sync,

  /// This device's registration with the instance, woken to sync while
  /// closed (Halkyon's ADR 0054); none where the device has no
  /// distributor library.
  final PushRegistrar? push,

  /// Their workouts, sealed and synced.
  required final WorkoutRepository workouts,

  /// The figures of their body (D33), sealed and synced.
  required final ProfileRepository profile,

  /// Their days and nights from the Loop (D37), sealed and synced; shown on
  /// every device of theirs, read on the phone holding the band.
  required final DayRepository days,

  /// Their interval plans (D42), sealed and synced.
  required final PlanRepository plans,

  /// Their routes (D44), sealed and synced.
  required final RouteRepository routes,

  /// The places they train at with their equipment (ADR 0034), sealed and
  /// synced.
  required final PlaceRepository places,

  /// The place last chosen on this device (ADR 0034, D4).
  required final ChosenPlaceStore chosenPlace,

  /// Their weights (D64), entered or read from Health Connect, sealed and
  /// synced.
  required final WeightRepository weights,

  /// Their strength plans (ADR 0035), sealed and synced.
  required final StrengthPlanRepository strengthPlans,

  /// The strength session under way on this device (ADR 0035, D3).
  required final StrengthSessionStore strengthSession,

  /// The instance's planning of routes (D44).
  required final RoutingGateway routing,

  /// The instance's search for places, for the planner (D50).
  required final PlaceSearchGateway placeSearch,

  /// Workouts' weather through the instance (ADR 0036).
  required final WeatherGateway weather,

  /// The instance's map source (D22).
  required final MapSourceRepository maps,

  /// The map's tiles for that source: [keptVectorTiles] in the app,
  /// [vectorTiles] by default, none in widget tests.
  final MapTiles mapTiles = vectorTiles,

  /// The routes' maps this device keeps offline (D45); null where none can
  /// be (widget tests but those of it).
  final OfflineMaps? offlineMaps,

  /// Routes' GPX files in and out (D45); null in widget tests but those of
  /// it.
  final RouteFiles? routeFiles,

  /// Where this device records; null where it doesn't (iOS until 5d, the
  /// desktop, which shows and plans, D17).
  final RecordingDevice? recording,

  /// Health Connect on this phone (D31); null where there is none (iOS
  /// until Apple Health, the desktop).
  final HealthConnect? health,

  /// Their Polar Loop on this phone (D34); null where Taygete can't hold one
  /// (iOS for now, the desktop).
  final PolarLoop? loop,

  /// Their music from Jellyfin on this phone (D47); null where none plays
  /// (iOS for now, the desktop).
  final MusicLibrary? music,

  /// What this phone keeps of their marked playlists (D47); null where
  /// [music] is.
  final MusicDownloads? keptMusic,

  /// Their reminders to move and suggested workouts on this phone (ADR
  /// 0037); null where nothing counts steps for them (iOS for now, the
  /// desktop).
  final MovingMore? movement,
  final Future<void> Function()? _onDispose,
}) implements Disposable {
  /// Workouts deleted, to be undone for a moment (D24); dropped with the
  /// person's data, the workouts then kept.
  late final deletions = DelayedDeletions(workouts.delete, logName: 'Workouts');

  /// Plans deleted, to be undone for a moment, as workouts are.
  late final planDeletions = DelayedDeletions(plans.delete, logName: 'Plans');

  /// Strength plans deleted, to be undone for a moment, as plans are.
  late final strengthPlanDeletions = DelayedDeletions(
    strengthPlans.delete,
    logName: 'Strength plans',
  );

  /// Routes deleted, to be undone for a moment, as workouts are.
  late final routeDeletions = DelayedDeletions(
    routes.delete,
    logName: 'Routes',
  );

  /// Writes everything they keep out as an archive (ADR 0075, D3).
  late final TaygeteExporter exporter = TaygeteExporter(
    profile: profile,
    workouts: workouts,
    days: days,
    weights: weights,
    plans: plans,
    routes: routes,
    places: places,
    strengthPlans: strengthPlans,
  );

  /// Reads an archive of everything back (ADR 0075, D4).
  late final TaygeteImporter importer = TaygeteImporter(
    profile: profile,
    workouts: workouts,
    days: days,
    weights: weights,
    plans: plans,
    routes: routes,
    places: places,
    strengthPlans: strengthPlans,
  );

  /// Closes what was opened for the person.
  @override
  Future<void> dispose() async {
    await deletions.dispose();
    await planDeletions.dispose();
    await routeDeletions.dispose();
    await offlineMaps?.dispose();
    await health?.dispose();
    await keptMusic?.dispose();
    music?.dispose();
    await loop?.dispose();
    await _onDispose?.call();
  }
}

/// Opens a signed-in person's dependencies ([TaygeteDependencies.openPerson]).
typedef OpenTaygetePerson = Future<TaygetePerson> Function(SignedIn person);

/// The app's composition root on one instance, built as the instance opens and
/// handed down through halkyone_app's [AppScope] (`InstanceGate`), whose parts
/// it provides ([AppDependencies]). Tests build it with halkyone_app's fakes.
class TaygeteDependencies({
  /// The server's name as people know it (its host), for messages about it.
  @override required final String serverName,

  /// Who is signed in, and signing in and out.
  @override required final AuthRepository auth,

  /// Signing in with a password and TOTP, and what keeps an account (ADR
  /// 0017), and with a passkey beside it (Halkyon's ADR 0084, D15).
  @override required final PasswordRepository passwords,

  /// What the instance's operators do there (Halkyon's ADR 0021,
  /// D21 to D24). Taygete's server is a member of the instance, which leaves
  /// the operators' work to the register's service, so it shows nothing
  /// until Taygete's server holds the register.
  @override required final InstanceOperatorRepository instanceOperators,

  /// The person's agents (Halkyon's ADR 0044, D45).
  @override required final AgentRepository agents,

  /// The assistants the operator granted the person (Halkyon's ADR
  /// 0021, step 2). A member of the instance offers none for now, so Taygete
  /// shows none; it asks all the same, as an instance whose register Taygete's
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
  required final OpenTaygetePerson _openPerson,

  /// Opens a signed-in person's database and sync alone ([openSync]); none
  /// in tests that don't push.
  final Future<PushedPerson> Function(SignedIn person)? _openSync,

  /// This build's version and number, which Settings shows at its foot so
  /// that a report can name the release; none in tests that don't say.
  final ({String version, int? build}) appVersion = (version: '', build: null),
  final Future<void> Function()? _onDispose,
}) implements AppDependencies<TaygetePerson> {
  /// The dependencies above [context] ([AppScope]).
  static TaygeteDependencies of(BuildContext context) =>
      AppScope.of<TaygeteDependencies>(context);

  @override
  Future<TaygetePerson> openPerson(SignedIn person) => _openPerson(person);

  /// [person]'s database and sync alone, for a run woken by a push
  /// (Halkyon's ADR 0054, D4): it syncs and starts nothing else, no band,
  /// Health Connect, offline maps or music, which catch up as the app
  /// opens; nothing runs after its sync (the developer's, 19 Nov 2026).
  Future<PushedPerson> openSync(SignedIn person) =>
      (_openSync ?? (throw StateError('No sync alone here')))(person);

  @override
  Future<String> sourceCodeUrl() => _sourceCodeUrl();

  /// Releases what opening it opened.
  @override
  Future<void> dispose() async {
    await _onDispose?.call();
  }
}

/// A person's data, sealed on Serverpod's sync (Halkyon's ADR 0084).
typedef TaygeteData = ({
  WorkoutRepository workouts,
  ProfileRepository profile,
  DayRepository days,
  PlanRepository plans,
  RouteRepository routes,
  PlaceRepository places,
  WeightRepository weights,
  StrengthPlanRepository strengthPlans,
});

/// What the instance does for the person: its endpoints.
typedef TaygeteCalls = ({
  RoutingGateway routing,
  PlaceSearchGateway placeSearch,
  WeatherGateway weather,
  MapSourceGateway mapSource,
  FirmwareRelayGateway firmware,
});

/// [person]'s dependencies over their [data] and the instance's [calls],
/// with what this device holds for them in [folder]: the routes' maps kept
/// offline, and on Android Health Connect, the band, the recorder, music and
/// moving more. [close] runs once the repositories are closed, closing what
/// they were kept on.
TaygetePerson taygetePersonOn(
  SignedIn person,
  Directory folder, {
  required SyncService sync,
  required PushRegistrar? push,
  required TaygeteData data,
  required TaygeteCalls calls,
  required String appVersion,
  required Future<void> Function() close,
}) {
  final (
    :workouts,
    :profile,
    :days,
    :plans,
    :routes,
    :places,
    :weights,
    :strengthPlans,
  ) = data;
  final maps = MapSourceRepository(
    calls.mapSource,
    kept: File(p.join(folder.path, 'map_source.json')),
  );
  // Follows the kept routes as they change (D45).
  final offlineMaps = OfflineMaps(
    Directory(p.join(folder.path, 'offline_maps')),
  );
  unawaited(offlineMaps.open(routes, maps));
  // Writes what changed while the app was closed, as it opens (D31).
  final health = Platform.isAndroid
      ? (HealthConnect(
          AndroidHealthPlatform(),
          HealthStore(File(p.join(folder.path, 'health_connect.json'))),
          workouts,
          weights: weights,
        )..start())
      : null;
  final recorder = Platform.isAndroid ? AndroidRecorderPlatform() : null;
  // Connects to the band remembered while the app is open (D34).
  final loop = recorder == null
      ? null
      : (PolarLoop(
          AndroidLoopPlatform(recorder),
          LoopStore(File(p.join(folder.path, 'loop.json'))),
          profile,
          days: days,
          workouts: workouts,
          backgroundLines: File(p.join(folder.path, 'loop_days.txt')),
          relay: calls.firmware,
        )..start());
  // Jellyfin's account and the marked playlists, on this phone alone; their
  // tracks kept up as the app opens and resumes (D47).
  final music = Platform.isAndroid
      ? MusicLibrary(
          MusicStore(File(p.join(folder.path, 'music.json'))),
          AndroidJellyfinTokenStore(person.authUserId),
          version: appVersion,
        )
      : null;
  final keptMusic = music == null
      ? null
      : (MusicDownloads(
          music,
          Directory(p.join(folder.path, 'music')),
          AndroidMusicPlatform(),
          person: person.authUserId,
        )..open());
  final resumed = keptMusic == null
      ? null
      : AppLifecycleListener(onResume: () => unawaited(keptMusic.sync()));
  return TaygetePerson(
    person,
    sync: sync,
    push: push,
    workouts: workouts,
    profile: profile,
    days: days,
    plans: plans,
    routes: routes,
    places: places,
    chosenPlace: ChosenPlaceStore(File(p.join(folder.path, 'place.json'))),
    weights: weights,
    strengthPlans: strengthPlans,
    strengthSession: StrengthSessionStore(
      File(p.join(folder.path, 'strength_session.json')),
    ),
    routing: calls.routing,
    placeSearch: calls.placeSearch,
    weather: calls.weather,
    maps: maps,
    mapTiles: keptVectorTiles(offlineMaps),
    offlineMaps: offlineMaps,
    routeFiles: PlatformRouteFiles(PlatformFileSaver()),
    recording: recorder != null
        ? (
            platform: recorder,
            file: File(p.join(folder.path, 'recording.txt')),
            devices: {
              for (final (kind, name) in const [
                (DeviceKind.strap, 'strap'),
                (DeviceKind.rower, 'rower'),
                (DeviceKind.speedSensor, 'speed_sensor'),
                (DeviceKind.powerMeter, 'power_meter'),
              ])
                kind: DeviceStore(File(p.join(folder.path, '$name.json'))),
            },
            announces: AnnounceStore(
              File(p.join(folder.path, 'announce.json')),
            ),
          )
        : null,
    health: health,
    loop: loop,
    music: music,
    keptMusic: keptMusic,
    movement: recorder == null
        ? null
        : MovingMore(
            AndroidMovementPlatform(),
            recorder,
            File(p.join(folder.path, 'movement.json')),
          ),
    onDispose: () async {
      resumed?.dispose();
      try {
        await workouts.dispose();
        await profile.dispose();
        await days.dispose();
        await plans.dispose();
        await routes.dispose();
        await places.dispose();
        await weights.dispose();
        await strengthPlans.dispose();
      } finally {
        await close();
      }
    },
  );
}

/// What the dependencies on every instance share: the device's own parts,
/// made once when the app starts, outliving every switch of instance.
class TaygeteDevice({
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

  /// This build's version (before the `+`), which Jellyfin lists Taygete's
  /// sign-ins by (D47).
  final String appVersion = '',

  /// What sync may do on the network the device is on (Halkyon's ADR
  /// 0042): every person's on this device.
  final MobileDataGate? mobileData,

  /// Whether the device is woken to sync while the app is closed
  /// (Halkyon's ADR 0054): every person's on this device, on Android.
  final PushWake? push,
}) {
  /// Makes them, [builtIn] being the instance the build names.
  static Future<TaygeteDevice> create({required Instance builtIn}) async {
    final package = await PackageInfo.fromPlatform();
    final support = (await getApplicationSupportDirectory()).path;
    final storage = InstanceStorage(support, builtIn: builtIn);
    final home = DeviceAppHome(support, storage: storage);
    return TaygeteDevice(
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
    );
  }
}
