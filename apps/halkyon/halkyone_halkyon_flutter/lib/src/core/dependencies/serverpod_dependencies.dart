import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    show Client, PublishRefusal, PublishRefusedException, UuidValue;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/asset/data/sync_asset_gateway.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_core/core/sync/sync_space_lookup.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/deleted_cards.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/data/sync_course_gateway.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/privacy_feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/serverpod_feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/sync_feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/sync_learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_deletions.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/sync_note_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/sync_pdf_source_gateway.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/sync_practice_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/sync_tag_gateway.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/chosen_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/web_app_address.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_checks.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/serverpod_grammar_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/media_players.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_lookups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/photo_picker.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/sync_conversation_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/web_search.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/data/card_drafts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/serverpod_dictionary_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/serverpod_discussion_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/copy_updater.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/learning_count_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/learning_counting.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/published_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/serverpod_explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/book_uses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_books.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_suggestion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/data/stroke_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/learning_path_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/sync_path_answer_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdfrx_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_run_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/loopback_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_desk.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_link.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/published_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/serverpod_publish_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/sync_settings_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/sync_space_setup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/sync_review_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_progress_repository.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Builds the production graph on [instance], around one Serverpod
/// client of its own, with what [device] shares across instances. Its
/// session and its people's folders are the instance's own
/// (its `InstanceHome`); the client holds no secrets.
Future<Dependencies> serverpodDependencies(
  Instance instance,
  DeviceParts device,
) async {
  final home = device.home.of(instance);
  final client = Client('${instance.url}')
    ..connectivityMonitor = FlutterConnectivityMonitor()
    ..authSessionManager = FlutterAuthSessionManager(
      storage: home.session,
    );
  final appVersion = device.appVersion;
  // Whether the server still works with this build: asked before the
  // first sync of each launch.
  final compatibility = AppCompatibility(
    appBuild: int.tryParse(appVersion.build),
    minimumAppBuild: () async => (await client.instance.info()).minimumAppBuild,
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
  final pdfEngine = PdfrxEngine();
  final assistants = AssistantRepository(
    ServerpodAssistantGateway(client.modules.base),
  );
  final assistantOperators = AssistantOperatorRepository(
    ServerpodAssistantOperatorGateway(client.modules.base),
    ServerpodInstanceOperatorGateway(client.modules.base),
  );
  final folders = home.places;
  // One person at a time: before the next person's data opens, the previous
  // person's database has closed, so their folder can go. If it doesn't
  // close, the app goes on after a while and the folder goes next time.
  var previousClosed = Future<void>.value();
  // The device's, downloaded through the instance in use.
  final deviceDictionaries = device.dictionaries(client);
  return Dependencies(
    serverName: instance.name,
    keeping: home.keeping,
    auth: AuthRepository(authGateway, addresses),
    passwords: passwords,
    instanceOperators: instanceOperators,
    agents: AgentRepository(ServerpodAgentGateway(client.modules.base)),
    assistants: assistants,
    assistantOperators: assistantOperators,
    profiles: PublicProfileRepository(
      BasePublicProfileGateway(client.modules.base),
    ),
    sourceCodeUrl: () async => (await client.instance.info()).sourceCodeUrl,
    dictionaries: DictionaryRepository(
      ServerpodDictionaryGateway(client),
      deviceDictionaries,
    ),
    deviceDictionaries: deviceDictionaries,
    maps: GeoMapRepository(),
    strokes: StrokeRepository(),
    sounds: device.sounds,
    files: FileSelectorFilePicker(),
    fileSaver: PlatformFileSaver(),
    videos: IframeYoutubeVideos(),
    pdfEngine: pdfEngine,
    ankiPackages: device.ankiPackages,
    archives: device.archives,
    exportArchiver: device.exportArchiver,
    deviceSettingsStore: device.deviceSettingsStore,
    // Read anew for each instance: they may have changed on another.
    deviceSettings: await device.deviceSettingsStore.read(),
    appVersion: appVersion,
    pomodoro: device.pomodoro,
    webSearch: WebSearch(),
    speech: DeviceSpeechInput(),
    photos: ImagePickerPhotoPicker(),
    jellyfin: device.jellyfin,
    jellyfinSuggestion: JellyfinSuggestion(
      () async => (await client.instance.info()).jellyfinUrl,
    ),
    webAppAddress: WebAppAddress(
      () async => (await client.instance.info()).webAppUrl,
    ),
    mediaPlayers: PlatformMediaPlayers(),
    openPerson: (person) async {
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
          await folders.openOnly(person.authUserId),
          accountKeys: () => accountKeys.read(person.authUserId),
          pdfEngine: pdfEngine,
          mobileData: device.mobileData,
          editors: device.editors,
          appVersion: appVersion.version,
          push: device.push,
          instance: instance,
          storage: device.storage,
          jellyfin: device.jellyfin,
          bookCache: device.bookCache(person.authUserId),
          onClosed: closed.complete,
        );
      } on Object {
        // Nothing was opened, so there is nothing to wait for.
        closed.complete();
        rethrow;
      }
    },
    // The device's parts stay, for the next instance.
    onDispose: () async {
      await deviceDictionaries.dispose();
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
/// sync, and the repositories; [onClosed] runs once all is closed again.
Future<PersonDependencies> _openPersonData(
  Client client,
  AppCompatibility compatibility,
  SignedIn person,
  PersonPlace place, {
  required Future<UnlockedAccountKeys?> Function() accountKeys,
  required PdfEngine pdfEngine,
  required MobileDataGate? mobileData,
  required LoopbackHost? editors,
  required String appVersion,
  required PushWake? push,
  required Instance instance,
  required StorageKeeping? storage,
  required JellyfinRepository jellyfin,
  required FileCache bookCache,
  required void Function() onClosed,
}) async {
  // The person's small documents (ADR 0046, D9).
  final shelf = place.shelf;
  final userId = UuidValue.withValidation(person.authUserId);
  final db = await client.createSyncSession(
    place.database,
    persistentUserId: userId,
  );
  // A new row of a studyset shared goes in its space, the person's own rows
  // in theirs (Halkyon's ADR 0044, D24).
  final spaceLookup = SyncSpaceLookup(db, person.authUserId);
  final spaces = SpaceRouter(spaceLookup);
  // Every write names its space (ADR 0084, Q6).
  final writes = SpaceWrites(db, userId, placeOf: spaces.spaceOf);
  final kept = DocumentPendingChangesStore(
    shelf.document('sync_pending.json'),
  );
  final sync = SyncService(
    compatibleSync(
      // A rating written here of a card deleted elsewhere goes once a sync
      // tells of the deletion (Halkyon's ADR 0044, D26).
      ({required onMerge}) => syncForgettingDeletedCards(
        (onMergeSuccess) =>
            client.offlineSync.syncOnce(db, onMergeSuccess: onMergeSuccess),
        () => forgetRowsOfDeletedCards(db, writes),
        // Only when changes from other devices came in: a sync that only
        // sent this device's changes has nothing new to read.
        (merge) {
          if (merge is OfflineSyncReceivedMerge) {
            // A sync may have brought or taken shared studysets.
            spaces.forget();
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
  // The person's keys, with which private studysets, their tags and their
  // settings are sealed and opened (ADR 0019).
  // What this device saw of their privacy, which the instance can't take
  // back (the reading of 22 Oct).
  final privacyLedger = PrivacyLedger(
    DocumentPrivacyLedgerStore(shelf),
  );
  await privacyLedger.open();
  final contentKeys = ContentKeys(
    SyncContentKeyGateway(db, sync),
    SodiumContentCipher(),
    accountKeys,
    seen: privacyLedger,
    // Whether the account has keys is the register's to say (a password
    // wraps them), not the key rows the instance hands over (the short
    // reading of 22 Oct).
    registerHasKeys: () async =>
        (await client.modules.base.account.signInWays()).password,
  );
  // The keys of the studysets shared with the person, opened as members'
  // devices seal them, sealed to newcomers in turn, each member held to the
  // public keys first seen for them (Halkyon's ADR 0044, D3, D18, D20).
  final sharedKeys = SharedKeys(
    ServerpodSharedKeysGateway(client.modules.base),
    KeyPins(DocumentKeyPinStore(shelf.document('key_pins.json'))),
    contentKeys.cipher,
    me: person.authUserId,
  );
  final spaceKeys = SharedSpaceKeys(
    sharedKeys,
    contentKeys.cipher,
    () async => (await spaceLookup.sharedStudysets()).keys.toSet(),
  );
  final privacy = Privacy(db, contentKeys, writes)
    ..requestSync = sync.requestSync
    ..spaces = spaces
    ..spaceKeys = spaceKeys;
  await contentKeys.refresh();
  // Once the person's own keys are open, with which the space's are.
  spaceKeys.keepUpOn(sync.synced);
  // A key come only now: what was read blank before is read again.
  spaceKeys.opened.listen((_) => sync.contentOpened());
  final studysets = StudysetRepository(
    SyncStudysetGateway(db, sync, privacy, writes),
  );
  final cards = CardRepository(
    SyncCardGateway(db, sync, person.authUserId, privacy, writes),
  );
  final notes = NoteRepository(
    SyncNoteGateway(db, sync, person.authUserId, privacy, writes),
  );
  final practice = PracticeRepository(
    SyncPracticeGateway(db, sync, person.authUserId, privacy, writes),
  );
  final paths = LearningPathRepository(
    SyncLearningPathGateway(db, sync, person.authUserId, privacy, writes),
  );
  final pathProgress = PathProgressRepository(
    SyncPathAnswerGateway(db, sync, privacy),
  );
  final tags = TagRepository(
    SyncTagGateway(db, sync, privacy),
    cardChanges: cards.changes,
    noteChanges: notes.changes,
    pathChanges: paths.changes,
  );
  final settings = SettingsRepository(SyncSettingsGateway(db, sync, privacy));
  final conversations = ConversationRepository(
    SyncConversationGateway(db, sync, privacy),
  );
  final reviews = ReviewRepository(SyncReviewGateway(db, sync));
  // Count me and the copies' publications, which the instance can't read
  // any more (ADR 0019, D3).
  final counting = LearningCounting(
    ServerpodLearningCountGateway(client),
    settings,
    studysets,
    canCount: () => contentKeys.canEncrypt || !contentKeys.accountHasKeys,
  )..start(sync.synced);
  // The largest PDF the instance keeps (FILE_MAX_MB, ADR 0048's amendment
  // of 23 Nov 2026), asked once it is first needed and kept; while the
  // instance can't be asked, or says nothing, as an older one, 100 MB.
  int? maxPdfBytes;
  final assets = AssetRepository(
    SyncAssetGateway(db, sync, privacy, writes),
    ServerpodFileServerGateway(client.modules.base),
    place.files(),
    privacy,
    uploadTriggers: sync.synced,
    filesAllowed: () => sync.filesAllowed,
    maxPdfBytes: () async {
      if (maxPdfBytes case final known?) {
        return known;
      }
      try {
        final basics = await client.modules.base.instance.basics();
        return maxPdfBytes =
            basics.maxFileBytes ?? AssetRepository.defaultMaxPdfBytes;
      } on Object {
        return AssetRepository.defaultMaxPdfBytes;
      }
    },
  );
  // A tree made private or not, or moved, takes its files along (ADR 0019);
  // what a run left, or a device that hadn't heard wrote, is sealed as the
  // data opens and after every sync that merged.
  privacy
    ..files = assets
    ..maintainOn(sync.merges);
  // The PDFs and their reading log alike.
  final pdfGateway = SyncPdfSourceGateway(db, sync, privacy, writes);
  final pdfSources = PdfSourceRepository(pdfGateway, pdfGateway, assets);
  final deletions = StudysetDeletions(
    studysets,
    cards,
    notes,
    paths,
    pdfSources,
    practice,
  )..deleteExpiredOn(sync.synced);
  final studysetProgress = StudysetProgressRepository(
    studysets: studysets,
    cards: cards,
    notes: notes,
    paths: paths,
    pdfs: pdfSources,
    reviews: reviews,
    settings: settings,
    practice: practice,
    kept: shelf.document('studyset_progress.json'),
    facts: shelf.document('card_study_facts.json'),
  );
  final practiceLink = switch (editors) {
    final host? => PracticeLink(
      PracticeDesk(practice, studysets, reviews, app: appVersion),
      shelf.document('paired_editors.json'),
      host,
    ),
    null => null,
  };
  unawaited(practiceLink?.start());
  final feedbackEnvelopes = PrivacyFeedbackEnvelopes(
    privacy,
    spaces,
    studysets,
  );
  final noteDeletions = NoteDeletions(notes);
  final cardDeletions = CardDeletions(cards);
  final pathDeletions = LearningPathDeletions(paths);
  final stepDeletions = StepDeletions(paths);
  final pdfDeletions = PdfDeletions(pdfSources);
  final conversationDeletions = ConversationDeletions(conversations);
  final publishing = PublishRepository(
    ServerpodPublishGateway(client),
    DocumentPublishedStore(shelf.document('published.json')),
    tagNames: (studysetId) async {
      final tree = subtreeOf(studysetId, await studysets.withDeleted());
      // Refused here, before any tag's name goes out, where anything in it
      // is private: the tree and the tags' links are the instance's to
      // change (the short reading of 22 Oct).
      if (await privacy.holdsSealed(tree.toSet())) {
        throw PublishRefusedException(reason: PublishRefusal.private);
      }
      final tagging = await tags.read();
      final carried = <String>{
        for (final card in await cards.cardsIn(tree))
          for (final tag in tagging.of(card.id)) tag.id,
        for (final id in tree) ...[
          for (final note in await notes.notesOf(id))
            for (final tag in tagging.ofNote(note.id)) tag.id,
          for (final path in await paths.pathsOf(id))
            for (final tag in tagging.ofPath(path.id)) tag.id,
        ],
      };
      return {
        for (final tag in tagging.all)
          if (carried.contains(tag.id)) tag.id: tag.name,
      };
    },
  );
  final studysetTabs = StudysetTabs(
    DocumentStudysetTabStore(shelf.document('studyset_tabs.json')),
  );
  await studysetTabs.open();
  final chosenStudyset = ChosenStudyset(shelf.document('companion.json'));
  await chosenStudyset.open();
  final cardDrafts = CardDrafts(shelf.document('card_drafts.json'));
  await cardDrafts.open();
  cardDrafts.forgetGoneOn(
    sync.synced,
    studysets: studysets.allIds,
    cards: cards.allIds,
  );
  final spaceOwners = SpaceOwners(
    DocumentSpaceOwnerStore(shelf.document('space_owners.json')),
  );
  await spaceOwners.open();
  final spaceFaces = SpaceFaces(
    DocumentSpaceFaceStore(shelf.document('space_faces.json')),
  );
  await spaceFaces.open();
  final sharedSpaces = ServerpodSharedSpaceGateway(client.modules.base);
  // The person's courses, in their own space until shared (ADR 0084, D15).
  final courseGateway = SyncCourseGateway(
    db,
    sync,
    privacy,
    writes,
    person.authUserId,
    othersOwn: () => spaceOwners.othersOwn,
    deleteSpace: sharedSpaces.delete,
  );
  final courses = CourseRepository(courseGateway);

  final discussions = DiscussionRepository(ServerpodDiscussionGateway(client));
  final exploreGateway = ServerpodExploreGateway(client);
  final jellyfinBooks = JellyfinBooks(
    jellyfin,
    bookCache,
    shelf.document('jellyfin_books.json'),
    metered: () => mobileData?.metered ?? false,
  );
  return PersonDependencies(
    sync: sync,
    jellyfinBooks: jellyfinBooks,
    bookUses: BookUses(
      jellyfinBooks,
      assets,
      pdfSources,
      studysets,
      PublishedFiles(exploreGateway),
    ),
    push: pushes,
    studysets: studysets,
    cards: cards,
    notes: notes,
    paths: paths,
    pathProgress: pathProgress,
    pdfSources: pdfSources,
    practice: practice,
    practiceLink: practiceLink,
    courses: courses,
    reviews: reviews,
    studysetProgress: studysetProgress,
    tags: tags,
    settings: settings,
    conversations: conversations,
    assistantLookups: AssistantLookups(
      studysets: studysets.withDeleted,
      cardsOf: cards.cardsOf,
      notesOf: notes.notesOf,
      pdfsOf: pdfSources.sourcesOf,
      files: DeviceAssistantFiles(assets, pdfEngine),
    ),
    assets: assets,
    deletions: deletions,
    noteDeletions: noteDeletions,
    cardDeletions: cardDeletions,
    pathDeletions: pathDeletions,
    stepDeletions: stepDeletions,
    pdfDeletions: pdfDeletions,
    conversationDeletions: conversationDeletions,
    pomodoroRuns: DocumentPomodoroRunStore(shelf.document('pomodoro.json')),
    studysetTabs: studysetTabs,
    chosenStudyset: chosenStudyset,
    cardDrafts: cardDrafts,
    spaceOwners: spaceOwners,
    spaceFaces: spaceFaces,
    publishing: publishing,
    explore: ExploreRepository(
      exploreGateway,
      ReleaseCopier(studysets, cards, notes, paths, pdfSources, tags, assets),
      CopyUpdater(studysets, cards, notes, paths, pdfSources, tags, assets),
      studysets,
    ),
    feedback: FeedbackRepository(
      SyncFeedbackGateway(db, sync, writes),
      ServerpodFeedbackGateway(client, feedbackEnvelopes),
      cards,
      notes,
      paths,
      assets,
      feedbackEnvelopes,
    ),
    discussions: discussions,
    grammar: GrammarChecks(
      ServerpodGrammarGateway(client),
      () async => (await client.instance.info()).grammarLanguages,
    ),
    sharedSpaces: sharedSpaces,
    sharedKeys: sharedKeys,
    spaceSetup: SyncSpaceSetup(
      sync,
      spaceLookup,
      spaces,
      spaceKeys,
      () => contentKeys.canEncrypt,
    ),
    onDispose: () async {
      try {
        // Before all: an editor asking still must find nothing half closed.
        await practiceLink?.dispose();
        // Deletions first: those still waiting are dropped, those under way
        // (a studyset's for good too) finish while their repositories are
        // open.
        await cardDrafts.dispose();
        await deletions.dispose();
        await noteDeletions.dispose();
        await cardDeletions.dispose();
        await pathDeletions.dispose();
        await stepDeletions.dispose();
        await pdfDeletions.dispose();
        await conversationDeletions.dispose();
        await discussions.dispose();
        await counting.dispose();
        await studysetProgress.dispose();
        await studysets.dispose();
        await tags.dispose();
        await settings.dispose();
        await conversations.dispose();
        await reviews.dispose();
        await cards.dispose();
        await notes.dispose();
        await practice.dispose();
        await courses.dispose();
        await paths.dispose();
        await pathProgress.dispose();
        await pdfSources.dispose();
        await assets.dispose();
        await publishing.dispose();
        await privacy.dispose();
        await spaceKeys.dispose();
        await pushes?.dispose();
        await sync.dispose();
        await db.close();
      } finally {
        // The keys opened here go once nothing can write any more, and what
        // the device saw of privacy is written.
        await contentKeys.dispose();
        onClosed();
      }
    },
  );
}
