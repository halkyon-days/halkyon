import 'dart:async';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show DocumentShelf;
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_exporter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_importer.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/data/calendar_feeds.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_access.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/place_search_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/map_tiles.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/folded_projects.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/notification_access.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/data/system_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/completion_feedback.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/pane_widths.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// A signed-in person's dependencies: who they are, their projects, sections,
/// tasks, labels and settings, on
/// their own local database in their folder, which the sync engine keeps in
/// step with their other devices, every row sealed with their key (ADR 0033,
/// D5, D6). halkyone_app's `PersonScope` opens and disposes them with the
/// person.
class MyrmexPerson(
  /// Whose they are.
  final SignedIn person, {

  /// Their sync with the instance: where it stands, for Settings' card.
  required final SyncService sync,

  /// This device's registration with the instance, woken to sync while
  /// closed (Halkyon's ADR 0054); none where the device has no
  /// distributor library.
  final PushRegistrar? push,

  /// Reads the shared spaces' members anew, then runs what follows a sync:
  /// the assignee's reminders (ADR 0052, D10) and the notices (Halkyon's
  /// ADR 0054, D8); what a pushed run waits for before it closes. None:
  /// nothing follows.
  final Future<void> Function()? catchUp,

  /// Their projects, the Inbox among them, sealed and synced.
  required final ProjectRepository projects,

  /// Their projects' sections, sealed and synced.
  required final SectionRepository sections,

  /// Their tasks, sealed and synced.
  required final TaskRepository tasks,

  /// Their labels, sealed and synced.
  required final LabelRepository labels,

  /// Their filters, sealed and synced (D35).
  required final FilterRepository filters,

  /// Their comments on tasks, sealed and synced (D36).
  required final CommentRepository comments,

  /// What they keep of shared projects and tasks for themselves, sealed and
  /// synced (ADR 0052, D5).
  required final OwnSettingRepository own,

  /// The files attached to their tasks and comments, sealed and synced
  /// (Halkyon's ADR 0043).
  required final AttachmentRepository attachments,

  /// Their settings of Todo's (Upcoming's Display), sealed and synced.
  required final SettingsRepository settings,

  /// The spaces they share projects in, through the module (ADR 0052, D2,
  /// D14); none in tests that don't say, so nothing offers to share.
  final SharedSpaceGateway? sharedSpaces,

  /// The keys of those spaces, sealed to each member (Halkyon's ADR 0044,
  /// D3); none where [sharedSpaces] is none.
  final SharedKeys? sharedKeys,

  /// The faces of each space's members, kept on the device.
  required final SpaceFaces spaceFaces,

  /// Whose spaces are whose, kept on the device.
  required final SpaceOwners spaceOwners,

  /// The device's half of a new space: reached by a sync, its first key
  /// made; none where [sharedSpaces] is none.
  final SpaceSetup? spaceSetup,

  /// The device's notifications, where their tasks' reminders go (ADR
  /// 0033, D5); none in tests that don't say.
  final ReminderGateway reminders = const NoReminders(),

  /// Whether the device may show their reminders, asked once an app start
  /// (D31): the device's, where it is given; else one of their own.
  final NotificationAccess? _notifications,

  /// Where the device watches the places their tasks remind at (D32); none
  /// in tests that don't say.
  final LocationReminderGateway locationReminders = const NoLocationReminders(),

  /// Whether the device may watch them: the device's, where it is given;
  /// else one of their own.
  final LocationReminderAccess? _locationAccess,

  /// How wide the device keeps its side panes: the device's, where it is
  /// given; else for this session.
  final PaneWidths? _paneWidths,

  /// What a task done feels like: the device's, where it is given; else
  /// nothing.
  final CompletionFeedback? _completionFeedback,

  /// The projects whose sub-projects are folded away (decided 10 Nov
  /// 2026): the person's folder's, where it is given; else for this session.
  final FoldedProjects? _foldedProjects,

  /// Where the calendars linked to their projects are fetched from, by the
  /// device itself (D39); none in tests that don't say.
  final CalendarFeedGateway calendarFeeds = const NoCalendarFeeds(),

  /// Where the device keeps the last copy of each of those calendars: the
  /// person's folder's, where it is given; else for this session.
  final CalendarStore? _calendarStore,

  /// Whether the app runs in a browser (Halkyon's ADR 0046, D6): Settings
  /// says reminders come only while a tab is open, and a project's editor
  /// that its calendar shows in the apps alone.
  final bool inBrowser = false,
  final Future<void> Function()? _onDispose,
}) implements Disposable {
  /// The last copy of each calendar linked to their projects (D39).
  late final CalendarStore calendarStore =
      _calendarStore ?? MemoryCalendarStore();

  /// How wide the device keeps its side panes (ADR 0033, D33).
  late final PaneWidths paneWidths = _paneWidths ?? PaneWidths();

  /// A tick or a chime as a task is done (decided 10 Nov 2026).
  late final CompletionFeedback completionFeedback =
      _completionFeedback ?? CompletionFeedback();

  /// The projects folded in Browse and the sidebar, kept on the device.
  late final FoldedProjects foldedProjects =
      _foldedProjects ?? FoldedProjects();

  /// Whether the device may watch the places planned (ADR 0033, D32).
  late final LocationReminderAccess locationAccess =
      _locationAccess ?? LocationReminderAccess(locationReminders);

  /// Whether the device may show their reminders (ADR 0033, D31).
  late final NotificationAccess notifications =
      _notifications ?? NotificationAccess(reminders);

  /// Writes a project out as an archive (ADR 0052, D17).
  late final ProjectExporter projectExporter = ProjectExporter(
    projects: projects,
    sections: sections,
    tasks: tasks,
    comments: comments,
    attachments: attachments,
    labels: labels,
  );

  /// Reads an archive back as a project of the person's (ADR 0052, D17).
  late final ProjectImporter projectImporter = ProjectImporter(
    projects: projects,
    sections: sections,
    tasks: tasks,
    comments: comments,
    attachments: attachments,
    labels: labels,
  );

  /// Whether they may share projects here.
  bool get sharesProjects =>
      sharedSpaces != null && sharedKeys != null && spaceSetup != null;

  /// Shares a project with people (ADR 0052, D17); none where they can't
  /// ([sharesProjects]).
  late final ProjectSharing? projectSharing = switch ((
    sharedSpaces,
    spaceSetup,
  )) {
    (final spaces?, final setup?) => ProjectSharing(
      spaces,
      setup,
      projectExporter,
      projectImporter,
      deleteProject,
    ),
    _ => null,
  };

  /// Deletes the project [id] with its sections and tasks, and its
  /// sub-projects with theirs, as Todoist does (ADR 0033, D28); throws
  /// [InboxKept] for the Inbox, which keeps everything.
  Future<void> deleteProject(String id) async {
    final ids = [id, ...descendantsOf(await projects.all(), id)];
    for (final project in ids) {
      await projects.delete(project);
      await tasks.deleteIn(project);
    }
    await sections.delete([
      for (final section in await sections.all())
        if (ids.contains(section.content?.projectId)) section.id,
    ]);
  }

  /// Deletes the section [id] of the project [projectId] with its tasks.
  Future<void> deleteSection(String projectId, String id) async {
    await tasks.deleteIn(projectId, sectionId: id);
    await sections.delete([id]);
  }

  /// Closes what was opened for the person, and cancels their reminders:
  /// a person signed out, or another signed in, isn't reminded of their
  /// tasks on this device (the next person's are planned anew).
  @override
  Future<void> dispose() async {
    await reminders.replace(const [], channel: '');
    await locationReminders.replace(const [], channel: '');
    await close();
  }

  /// Closes what was opened for the person, their reminders left as they
  /// are: a run woken by a push (Halkyon's ADR 0054, D5), after which they
  /// are still the device's person.
  Future<void> close() async {
    await _onDispose?.call();
  }
}

/// Opens a signed-in person's dependencies ([MyrmexDependencies.openPerson]).
typedef OpenMyrmexPerson = Future<MyrmexPerson> Function(SignedIn person);

/// The app's composition root on one instance, built as the instance opens and
/// handed down through halkyone_app's [AppScope] (`InstanceGate`), whose parts
/// it provides ([AppDependencies]). Tests build it with halkyone_app's fakes.
class MyrmexDependencies({
  /// The server's name as people know it (its host), for messages about it.
  @override required final String serverName,

  /// Who is signed in, and signing in and out.
  @override required final AuthRepository auth,

  /// Signing in with a password and TOTP, and what keeps an account (ADR
  /// 0017), and with a passkey beside it (Halkyon's ADR 0084, D15).
  @override required final PasswordRepository passwords,

  /// What the instance's operators do there (Halkyon's ADR 0021,
  /// D21 to D24). Todo's server is a member of the instance, which leaves
  /// the operators' work to the register's service, so it shows nothing
  /// until Todo's server holds the register.
  @override required final InstanceOperatorRepository instanceOperators,

  /// The person's agents (Halkyon's ADR 0044, D45).
  @override required final AgentRepository agents,

  /// The assistants the operator granted the person (Halkyon's ADR
  /// 0021, step 2). A member of the instance offers none for now, so Todo
  /// shows none; it asks all the same, as an instance whose register Todo's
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

  /// Lets the person pick a file of the device (their profile's picture,
  /// files to attach).
  @override required final FilePicker files,

  /// Opens an attached file in the app the system picks (Halkyon's ADR
  /// 0043, D1).
  required final FileOpener opener,

  /// People's public profiles on the instance, the person's own among them:
  /// one for every Halkyon app (decided 2026-11-02).
  @override required final PublicProfileRepository profiles,

  /// Where the source of what the instance runs is, as its basics name it
  /// (halkyone_base): both licences ask to offer it, which About does
  /// ([sourceCodeUrl]).
  required final Future<String> Function() _sourceCodeUrl,

  /// Opens a signed-in person's dependencies ([openPerson]).
  required final OpenMyrmexPerson _openPerson,

  /// Turns a task's title said aloud into its words, on the device (ADR
  /// 0033, D29); none on Linux.
  required final SpeechInput speech,

  /// This build's version and number, which Settings shows at its foot so
  /// that a report can name the release; none in tests that don't say.
  final ({String version, int? build}) appVersion = (version: '', build: null),

  /// Finds places for a task's location (ADR 0033, D32), through the
  /// instance. Where it has no search, the picker says so and pins are
  /// placed by hand.
  final PlaceSearchGateway? places,

  /// Forecasts through the instance (ADR 0033, D40): none in tests that
  /// don't say.
  final WeatherGateway weather = const NoWeather(),

  /// The tile layer of the location picker's map; none in widget tests,
  /// which reach no network.
  final MapTiles? mapTiles,
  final Future<void> Function()? _onDispose,
}) implements AppDependencies<MyrmexPerson> {
  /// The dependencies above [context] ([AppScope]).
  static MyrmexDependencies of(BuildContext context) =>
      AppScope.of<MyrmexDependencies>(context);

  @override
  Future<MyrmexPerson> openPerson(SignedIn person) => _openPerson(person);

  @override
  Future<String> sourceCodeUrl() => _sourceCodeUrl();

  /// Releases what opening it opened.
  @override
  Future<void> dispose() async {
    await _onDispose?.call();
  }
}

/// What the dependencies on every instance share: the device's own parts,
/// made once when the app starts, outliving every switch of instance.
class MyrmexDevice({
  /// What the device keeps (Halkyon's ADR 0046, D15): its own shelf and
  /// each instance's home, in its folders or the browser's storage.
  required final AppHome home,

  /// This build's number (after the `+` in the pubspec's version), shown
  /// with the version; null where it has none.
  required final int? appBuild,

  /// This build's version (before the `+`).
  final String appVersion = '',

  /// The system's notifications, where reminders go (ADR 0033, D5).
  final ReminderGateway reminders = const NoReminders(),

  /// Where the device watches places (D32): the system's on Android.
  final LocationReminderGateway locationReminders = const NoLocationReminders(),

  /// How wide it keeps its side panes (D33).
  required final PaneWidths paneWidths,

  /// What a task done feels like, the sound turned off or not.
  required final CompletionFeedback completionFeedback,

  /// What sync may do on the network the device is on (Halkyon's ADR
  /// 0042): every person's on this device.
  final MobileDataGate? mobileData,

  /// Whether the device is woken to sync while the app is closed
  /// (Halkyon's ADR 0054): every person's on this device, on Android.
  final PushWake? push,

  /// The account's cryptography: on this isolate's libsodium on a device,
  /// in a crypto worker in a browser (Halkyon's ADR 0046, D17).
  required final AccountCrypto accountCrypto,

  /// Opens an attached file: in the system's app on a device (ADR 0043),
  /// in a tab or as a download in a browser (ADR 0046, D6).
  required final FileOpener opener,

  /// Where the calendars linked to projects are fetched from (D39): none in
  /// a browser, which may not read other sites' (ADR 0046, D6).
  required final CalendarFeedGateway calendarFeeds,

  /// Whether the browser keeps what the app stores (ADR 0046, D5); none on
  /// a device, which keeps it.
  final StorageKeeping? storage,

  /// Whether the app runs in a browser (Halkyon's ADR 0046): reminders come
  /// only while it is open in a tab, and linked calendars aren't shown.
  final bool inBrowser = false,
}) {
  /// Whether the device may show reminders, asked once an app start,
  /// whoever is signed in (D31).
  late final NotificationAccess notifications = NotificationAccess(reminders);

  /// Whether the device may watch places, whoever is signed in (D32).
  late final LocationReminderAccess locationAccess = LocationReminderAccess(
    locationReminders,
  );

  /// Makes them on [home], with what differs between a device and a
  /// browser given by its start (`lib/src/app/start/`).
  static Future<MyrmexDevice> create({
    required AppHome home,
    required ReminderGateway reminders,
    required AccountCrypto accountCrypto,
    required FileOpener opener,
    required CalendarFeedGateway calendarFeeds,
    LocationReminderGateway locationReminders = const NoLocationReminders(),
    StorageKeeping? storage,
    bool inBrowser = false,
  }) async {
    final package = await PackageInfo.fromPlatform();
    final shelf = home.shelf;
    return MyrmexDevice(
      mobileData: await MobileDataGate.forDevice(
        shelf.document('mobile_data.json'),
      ),
      push: await PushWake.open(
        shelf.document('push.json'),
        distributor: await UnifiedPushDistributor.forDevice(),
      ),
      home: home,
      appBuild: int.tryParse(package.buildNumber),
      appVersion: package.version,
      paneWidths: await PaneWidths.open(shelf.document('panes.json')),
      completionFeedback: await CompletionFeedback.forDevice(
        shelf.document('completion_feedback.json'),
      ),
      reminders: reminders,
      locationReminders: locationReminders,
      accountCrypto: accountCrypto,
      opener: opener,
      calendarFeeds: calendarFeeds,
      storage: storage,
      inBrowser: inBrowser,
    );
  }
}

/// The app's words in the device's language, chosen in Settings or else
/// the system's, where no widget asks (a run woken by a push: Halkyon's
/// ADR 0054, D8).
Future<AppLocalizations> deviceTexts(DocumentShelf shelf) async {
  final chosen = (await DocumentLookStore(
    shelf.document('look.json'),
  ).read()).locale;
  return lookupAppLocalizations(
    resolveAppLocale([
      ?chosen,
      ...WidgetsBinding.instance.platformDispatcher.locales,
    ], AppLocalizations.supportedLocales),
  );
}

/// The system's notifications on a device, or none where they don't start (a desktop
/// without a notification service, say): the app works on without
/// reminders.
Future<ReminderGateway> systemReminders() async {
  try {
    final l10n = lookupAppLocalizations(
      resolveAppLocale(
        WidgetsBinding.instance.platformDispatcher.locales,
        AppLocalizations.supportedLocales,
      ),
    );
    return await SystemReminderGateway.create(
      appName: 'Myrmex',
      snoozeLabel: l10n.reminderSnooze,
    );
  } on Object catch (error) {
    log('No reminders on this device: $error', name: 'Reminders');
    return const NoReminders();
  }
}
