import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart'
    show Client, UuidValue;
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/sync_content_key_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/space_router.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sync_row_space_lookup.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_sealing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/sync_attachment_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/data/calendar_feeds.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/sync_comment_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/sync_filter_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/sync_label_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_access.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/place_search_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/serverpod_place_search_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/map_tiles.dart';
import 'package:halkyone_myrmex_flutter/src/feature/notice/data/shared_notices.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/sync_own_setting_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/folded_projects.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/sync_project_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/notification_access.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/sync_section_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/sync_settings_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/space_members_keeper.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/sync_space_setup.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/completion_feedback.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/sync_task_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/data/serverpod_weather_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/pane_widths.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Builds the production graph on [instance], around one Serverpod client
/// of its own, with what [device] shares across instances. Its session and
/// its people's folders are the instance's own (its `InstanceHome`); the
/// client holds no secrets.
Future<MyrmexDependencies> serverpodMyrmexDependencies(
  Instance instance,
  MyrmexDevice device,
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
  final accountCrypto = device.accountCrypto;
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
  return MyrmexDependencies(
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
    opener: device.opener,
    profiles: PublicProfileRepository(
      BasePublicProfileGateway(client.modules.base),
    ),
    speech: DeviceSpeechInput(),
    appVersion: (version: device.appVersion, build: device.appBuild),
    places: _publicPhoton
        ? PublicPhotonGateway()
        : InstancePlaceSearch.of(client),
    weather: InstanceWeather(client),
    mapTiles: vectorTiles,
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
          await folders.openOnly(person.authUserId),
          accountKeys: () => accountKeys.read(person.authUserId),
          reminders: device.reminders,
          texts: () => deviceTexts(device.home.shelf),
          notifications: device.notifications,
          locationReminders: device.locationReminders,
          locationAccess: device.locationAccess,
          paneWidths: device.paneWidths,
          completionFeedback: device.completionFeedback,
          mobileData: device.mobileData,
          push: device.push,
          instance: instance,
          storage: device.storage,
          calendarFeeds: device.calendarFeeds,
          inBrowser: device.inBrowser,
          onClosed: closed.complete,
        );
      } on Object {
        // Nothing was opened, so there is nothing to wait for.
        closed.complete();
        rethrow;
      }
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

/// Opens [person]'s own local database in [place] (see [PersonPlaces]), its
/// sync, their key, projects, sections, tasks and labels, the Inbox made where it isn't yet;
/// [onClosed] runs once all is closed again.
Future<MyrmexPerson> _openPersonData(
  Client client,
  AppCompatibility compatibility,
  SignedIn person,
  PersonPlace place, {
  required Future<UnlockedAccountKeys?> Function() accountKeys,
  required ReminderGateway reminders,
  required NotificationAccess notifications,
  required LocationReminderGateway locationReminders,
  required LocationReminderAccess locationAccess,
  required PaneWidths paneWidths,
  required CompletionFeedback completionFeedback,
  required MobileDataGate? mobileData,
  required PushWake? push,
  required Instance instance,
  required StorageKeeping? storage,
  required CalendarFeedGateway calendarFeeds,
  required bool inBrowser,
  required void Function() onClosed,

  /// The app's words in the device's language, where no widget asks.
  required Future<AppLocalizations> Function() texts,
}) async {
  final db = await client.createSyncSession(
    place.database,
    persistentUserId: UuidValue.withValidation(person.authUserId),
  );
  final shelf = place.shelf;
  // A new row of a shared project goes in its space, the person's own in
  // theirs (ADR 0052, D15): placed by its repository before it is written,
  // as the engine reads no sealed payload.
  final spaceLookup = SyncRowSpaceLookup(db, person.authUserId);
  final spaces = SpaceRouter(spaceLookup, person: person.authUserId);
  // Every write names its space (ADR 0084, Q6).
  final writes = SpaceWrites(
    db,
    UuidValue.withValidation(person.authUserId),
    placeOf: (row) async => placedSpaceOf(spaces, row)?.uuid,
  );
  final kept = DocumentPendingChangesStore(
    shelf.document('sync_pending.json'),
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
    storage: storage,
    // The server tells of each change elsewhere while the app runs (ADR 0054, D12).
    changes: serverChangesOf(client.modules.base),
  )..start();
  // Woken while closed, and syncing on a push to the open app (D3, D5).
  final pushes = push == null
      ? null
      : (PushRegistrar(
          push,
          ServerpodPushGateway(client.modules.base),
          instance: '$instance',
          onPush: sync.changedElsewhere,
        )..start());
  // The person's key, with which everything of theirs is sealed (D5); read
  // again whenever the projects are, as a sync may have brought it.
  final cipher = SodiumContentCipher();
  // The keys of the shared spaces the person is a member of (ADR 0052,
  // D16), opened into the same cipher, kept up after each sync.
  final keyGateway = ServerpodSharedKeysGateway(client.modules.base);
  final pins = KeyPins(DocumentKeyPinStore(shelf.document('key_pins.json')));
  final sharedKeys = SharedKeys(
    keyGateway,
    pins,
    cipher,
    me: person.authUserId,
  );
  final spaceKeys = SharedSpaceKeys(
    sharedKeys,
    cipher,
    spaceLookup.sharedSpaces,
  );
  final keys = MyrmexKeys(
    SyncContentKeyGateway(db, sync),
    cipher,
    accountKeys,
    spaces: spaceKeys,
  );
  await keys.refresh();
  spaceKeys.keepUpOn(sync.synced);
  // A key come only now: what was read blank before is read again.
  spaceKeys.opened.listen((_) => sync.contentOpened());
  // What the person keeps of shared projects and tasks for themselves (ADR
  // 0052, D5).
  final own = OwnSettingRepository.sealed(
    SyncOwnSettingGateway(db, sync),
    keys,
  );
  final projects = ProjectRepository.sealed(
    SyncProjectGateway(db, sync, writes),
    keys,
    own: own,
    spaces: spaces,
  );
  final sections = SectionRepository.sealed(
    SyncSectionGateway(db, sync, writes),
    keys,
    spaces: spaces,
  );
  final settings = SettingsRepository.sealed(
    SyncSettingsGateway(db, sync),
    keys,
  );
  final attachments = AttachmentRepository(
    SyncAttachmentGateway(db, sync, writes),
    KeyedAttachmentSealing(keys),
    ServerpodFileServerGateway(client.modules.base),
    place.files(),
    uploadTriggers: sync.synced,
    filesAllowed: () => sync.filesAllowed,
    spaces: spaces,
  );
  final comments = CommentRepository.sealed(
    SyncCommentGateway(db, sync, writes),
    keys,
    onDeleted: attachments.deleteOnComments,
    spaces: spaces,
    // Who wrote each comment, signed (ADR 0052, D8).
    signatures: SpaceSignatures(cipher, pins, me: person.authUserId),
  );
  final spaceFaces = SpaceFaces(
    DocumentSpaceFaceStore(shelf.document('space_faces.json')),
  );
  await spaceFaces.open();
  final sharedSpaces = ServerpodSharedSpaceGateway(client.modules.base);
  // Each shared space's members, read after every sync (ADR 0052, D7):
  // an assignee's face, and the person's own membership.
  final members = SpaceMembersKeeper.onModule(
    sharedSpaces,
    spaceFaces,
    spaceLookup.sharedSpaces,
    keys: keyGateway,
  );
  final tasks = TaskRepository.sealed(
    SyncTaskGateway(db, sync, writes),
    keys,
    // A task's comments go with it, and the files attached to it and them.
    onDeleted: (ids) async {
      await comments.deleteOn(ids);
      await attachments.deleteOnTasks(ids);
    },
    // And moved across spaces, copied with it (ADR 0052, D18).
    moveAlong: (taskIds) async {
      final commentIds = await comments.copyOnto(taskIds);
      await attachments.copyOnto(taskIds, commentIds);
    },
    automaticReminder: () async => (await settings.read()).reminders.automatic,
    own: own,
    spaces: spaces,
    // Who completes or assigns a task in a shared project (D7, D8).
    memberIn: members.meIn,
  );
  // What others did on the person's tasks in shared projects, told after
  // each sync (ADR 0052, D11; Halkyon's ADR 0054, D8).
  final notices = SharedNotices(
    DocumentNoticeStore(shelf.document('notices.json')),
    tasks: tasks.all,
    comments: comments.all,
    spaceOf: (task) => spaces.of('task', task),
    memberIn: members.meIn,
    faces: spaceFaces,
    me: person.authUserId,
    texts: texts,
    system: reminders,
  );
  // The members read after each sync, then an assignee's reminders given
  // (D10) and the notices told.
  members.keepUpOn(
    sync.synced,
    then: () async {
      await tasks.remindAssigned();
      await notices.tell();
    },
  );
  final labels = LabelRepository.sealed(SyncLabelGateway(db, sync), keys);
  final filters = FilterRepository.sealed(SyncFilterGateway(db, sync), keys);
  final spaceOwners = SpaceOwners(
    DocumentSpaceOwnerStore(shelf.document('space_owners.json')),
  );
  await spaceOwners.open();
  // The Inbox, made once by whichever device is first; nothing where this
  // device holds none of the account's keys.
  unawaited(
    projects.ensureInbox().then<void>(
      (_) {},
      onError: (Object error) =>
          log('The Inbox not made: $error', name: 'Projects'),
    ),
  );
  return MyrmexPerson(
    person,
    sync: sync,
    push: pushes,
    catchUp: members.refresh,
    projects: projects,
    sections: sections,
    tasks: tasks,
    labels: labels,
    filters: filters,
    comments: comments,
    own: own,
    attachments: attachments,
    settings: settings,
    sharedSpaces: sharedSpaces,
    sharedKeys: sharedKeys,
    spaceFaces: spaceFaces,
    spaceOwners: spaceOwners,
    spaceSetup: SyncSpaceSetup(
      sync,
      spaceLookup.sharedSpaces,
      spaceKeys,
      () => keys.unlocked,
    ),
    reminders: reminders,
    notifications: notifications,
    locationReminders: locationReminders,
    locationAccess: locationAccess,
    paneWidths: paneWidths,
    completionFeedback: completionFeedback,
    foldedProjects: await FoldedProjects.open(
      shelf.document('folded_projects.json'),
    ),
    calendarFeeds: calendarFeeds,
    inBrowser: inBrowser,
    calendarStore: DocumentCalendarStore(shelf.shelf('calendars')),
    onDispose: () async {
      try {
        await members.dispose();
        await projects.dispose();
        await sections.dispose();
        await tasks.dispose();
        await labels.dispose();
        await filters.dispose();
        await comments.dispose();
        await own.dispose();
        await attachments.dispose();
        await settings.dispose();
        await spaceKeys.dispose();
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

/// Whether this build searches on komoot's public Photon (ADR 0033, D32),
/// not the instance's: a debug build asked to alone, for an instance without
/// one.
const _publicPhoton =
    kDebugMode && bool.fromEnvironment('MYRMEX_PUBLIC_PHOTON');
