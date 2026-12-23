import 'dart:async';
import 'dart:io';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/file_documents.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    show Client, UuidValue;
import 'package:halkyone_taygete_flutter/src/app/person_database.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/sync_day_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/sync_place_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/serverpod_firmware_relay_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/serverpod_map_source_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/sync_plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/sync_profile_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/serverpod_place_search_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/serverpod_routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/sync_route_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/sync_strength_plan_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/data/serverpod_weather_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/sync_weight_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/sync_workout_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:path/path.dart' as p;
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Builds the production graph on [instance], around one Serverpod client
/// of its own, with what [device] shares across instances. Its session and
/// its people's folders are the instance's own (its `InstanceHome`); the
/// client holds no secrets.
Future<TaygeteDependencies> serverpodTaygeteDependencies(
  Instance instance,
  TaygeteDevice device,
) async {
  final home = device.home.of(instance);
  final client = Client('${instance.url}')
    ..connectivityMonitor = FlutterConnectivityMonitor()
    ..authSessionManager = FlutterAuthSessionManager(
      storage: home.session,
    );
  // Restores a stored session before anything asks who is signed in, so
  // the app doesn't ask how to start while someone is.
  await client.auth.initialize();

  final authGateway = ServerpodAuthGateway(
    client,
    base: client.modules.base,
    waits: home.waits,
  );
  // As the session above: an account waiting for the operator shows its
  // wait, not the start screen.
  await authGateway.initialize();
  // Whether the server still works with this build: asked before the
  // first sync of each launch.
  final compatibility = AppCompatibility(
    appBuild: device.appBuild,
    minimumAppBuild: () async =>
        (await client.modules.base.instance.basics()).minimumAppBuild,
  );
  final folders = home.places;
  final addresses = DocumentSignInAddresses(home.people);
  final accountCrypto = SodiumAccountCrypto();
  final accountKeys = home.accountKeys;
  final passwords = PasswordRepository(
    ServerpodPasswordGateway(client, base: client.modules.base),
    accountCrypto,
    accountKeys,
    authGateway,
    addresses,
    passkeys: passkeysOfDevice(instance.url),
  );
  final instanceOperators = InstanceOperatorRepository(
    ServerpodInstanceOperatorGateway(client.modules.base),
  );
  final assistants = AssistantRepository(
    ServerpodAssistantGateway(client.modules.base),
  );
  final assistantOperators = AssistantOperatorRepository(
    ServerpodAssistantOperatorGateway(client.modules.base),
    ServerpodInstanceOperatorGateway(client.modules.base),
  );
  // The last person's data closing, before the next one's opens.
  var previousClosed = Future<void>.value();
  return TaygeteDependencies(
    serverName: instance.name,
    keeping: home.keeping,
    auth: AuthRepository(authGateway, addresses),
    passwords: passwords,
    instanceOperators: instanceOperators,
    agents: AgentRepository(ServerpodAgentGateway(client.modules.base)),
    assistants: assistants,
    assistantOperators: assistantOperators,
    fileSaver: PlatformFileSaver(),
    files: FileSelectorFilePicker(),
    profiles: PublicProfileRepository(
      BasePublicProfileGateway(client.modules.base),
    ),
    appVersion: (version: device.appVersion, build: device.appBuild),
    sourceCodeUrl: () async =>
        (await client.modules.base.instance.basics()).sourceCodeUrl,
    openPerson: (person) async {
      // The person before may still be closing their database, which may
      // be this one's (signed in again): waited for, but not for ever.
      await previousClosed.timeout(
        const Duration(seconds: 10),
        onTimeout: () {},
      );
      final closed = Completer<void>();
      previousClosed = closed.future;
      try {
        return await _openPersonData(
          client,
          compatibility,
          person,
          // One person's folder on the device at a time, as Learn keeps it.
          (await folders.openOnly(person.authUserId)).folder,
          appVersion: device.appVersion,
          accountKeys: () => accountKeys.read(person.authUserId),
          mobileData: device.mobileData,
          push: device.push,
          instance: instance,
          onClosed: closed.complete,
        );
      } on Object {
        // Nothing was opened, so there is nothing to wait for.
        closed.complete();
        rethrow;
      }
    },
    openSync: (person) async {
      final (:db, :sync) = await _openDatabaseAndSync(
        client,
        compatibility,
        (await folders.openOnly(person.authUserId)).folder,
        person: person,
        mobileData: device.mobileData,
      );
      return PushedPerson(
        sync: sync,
        close: () async {
          await sync.dispose();
          await db.close();
        },
      );
    },
    onDispose: () async {
      await passwords.dispose();
      await instanceOperators.dispose();
      await assistants.dispose();
      await assistantOperators.dispose();
      await authGateway.dispose();
      client.close();
    },
  );
}

/// Opens [person]'s own local database in [folder] (see [PersonFolders]), its
/// sync, their key and their workouts; [onClosed] runs once all is closed
/// again.
Future<TaygetePerson> _openPersonData(
  Client client,
  AppCompatibility compatibility,
  SignedIn person,
  Directory folder, {
  required String appVersion,
  required Future<UnlockedAccountKeys?> Function() accountKeys,
  required MobileDataGate? mobileData,
  required PushWake? push,
  required Instance instance,
  required void Function() onClosed,
}) async {
  final (:db, :sync) = await _openDatabaseAndSync(
    client,
    compatibility,
    folder,
    person: person,
    mobileData: mobileData,
  );
  // Woken while closed, and syncing on a push to the open app (Halkyon's
  // ADR 0054, D3, D5).
  final pushes = push == null
      ? null
      : (PushRegistrar(
          push,
          ServerpodPushGateway(client.modules.base),
          instance: '$instance',
          onPush: sync.changedElsewhere,
        )..start());
  // The person's key, with which everything of theirs is sealed (D15); read
  // again whenever the workouts are, as a sync may have brought it.
  final keys = TaygeteKeys(
    SyncContentKeyGateway(db, sync),
    SodiumContentCipher(),
    accountKeys,
  );
  await keys.refresh();
  return taygetePersonOn(
    person,
    folder,
    sync: sync,
    push: pushes,
    data: (
      workouts: WorkoutRepository.sealed(SyncWorkoutGateway(db, sync), keys),
      profile: ProfileRepository.sealed(
        SyncProfileGateway(db, sync),
        keys,
        person: person.authUserId,
      ),
      days: DayRepository.sealed(SyncDayGateway(db, sync), keys),
      plans: PlanRepository.sealed(SyncPlanGateway(db, sync), keys),
      routes: RouteRepository.sealed(SyncRouteGateway(db, sync), keys),
      places: PlaceRepository.sealed(SyncPlaceGateway(db, sync), keys),
      weights: WeightRepository.sealed(SyncWeightGateway(db, sync), keys),
      strengthPlans: StrengthPlanRepository.sealed(
        SyncStrengthPlanGateway(db, sync),
        keys,
      ),
    ),
    calls: (
      routing: ServerpodRoutingGateway(client),
      placeSearch: ServerpodPlaceSearchGateway(client),
      weather: ServerpodWeatherGateway(client),
      mapSource: ServerpodMapSourceGateway(client),
      firmware: ServerpodFirmwareRelayGateway(client),
    ),
    appVersion: appVersion,
    close: () async {
      try {
        await pushes?.dispose();
        await sync.dispose();
        await db.close();
      } finally {
        // The key opened here goes once nothing can write any more.
        keys.dispose();
        onClosed();
      }
    },
  );
}

/// [person]'s database in [folder] and its sync, started: told of changes
/// elsewhere by the server while the app runs (Halkyon's ADR 0054, D12).
Future<({OfflineSyncDatabaseSession db, SyncService sync})>
_openDatabaseAndSync(
  Client client,
  AppCompatibility compatibility,
  Directory folder, {
  required SignedIn person,
  required MobileDataGate? mobileData,
}) async {
  final db = await openPersonDatabase(
    client,
    p.join(folder.path, 'sync.sqlite'),
    person: UuidValue.withValidation(person.authUserId),
  );
  final kept = DocumentPendingChangesStore(
    FileDocumentShelf(folder).document('sync_pending.json'),
  );
  final sync = SyncService(
    compatibleSync(
      ({required onMerge}) => client.offlineSync.syncOnce(
        db,
        // Only when changes from other devices came in: a sync that only
        // sent this device's changes has nothing new to read.
        onMergeSuccess: (merge) {
          if (merge is OfflineSyncReceivedMerge) {
            onMerge();
          }
        },
      ),
      compatibility,
    ),
    pendingChanges: kept,
    syncedBefore: (await kept.read()).synced,
    mobileData: mobileData,
    changes: serverChangesOf(client.modules.base),
  )..start();
  return (db: db, sync: sync);
}
