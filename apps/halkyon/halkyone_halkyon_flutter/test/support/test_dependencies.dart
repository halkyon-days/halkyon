import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart'
    show MemoryDocumentShelf, StoredDocument;
import 'package:halkyone_halkyon_core/core/asset/data/asset_gateway.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_gateway.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/path_answer_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_deletions.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_gateway.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/settings/data/settings_gateway.dart';
import 'package:halkyone_halkyon_core/feature/study/data/review_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_gateway.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/chosen_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/web_app_address.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/sound_player.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_checks.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/core/version/app_version.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/media_players.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/file_anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/device_archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_lookups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/photo_picker.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/web_search.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/data/card_drafts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/copy_updater.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/published_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/book_uses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_books.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_suggestion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/data/stroke_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/learning_path_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_run_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/loopback_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_desk.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_link.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/published_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_progress_repository.dart';

import 'fake_conversation_gateway.dart';
import 'fake_device_dictionaries.dart';
import 'fake_dictionary_gateway.dart';
import 'fake_discussion_gateway.dart';
import 'fake_explore_gateway.dart';
import 'fake_file_saver.dart';
import 'fake_grammar_gateway.dart';
import 'fake_jellyfin.dart';
import 'fake_path_answer_gateway.dart';
import 'fake_pdf_engine.dart';
import 'fake_photo_picker.dart';
import 'fake_pomodoro_platform.dart';
import 'fake_publish_gateway.dart';
import 'fake_review_gateway.dart';
import 'fake_settings_gateway.dart';
import 'fake_sound_player.dart';
import 'fake_space_setup.dart';
import 'fake_youtube_videos.dart';
import 'memory_device_settings_store.dart';
import 'memory_pomodoro_run_store.dart';
import 'memory_published_store.dart';
import 'memory_studyset_tab_store.dart';

/// The app's dependencies with fakes instead of the server and the device's
/// database; each test passes in only the fakes it looks at.
///
/// Every person gets [studysetGateway], [cardGateway], [noteGateway],
/// [pathGateway], [answerGateway], [tagGateway], [settingsGateway],
/// [conversationGateway] and the asset fakes (or fresh fakes of their own),
/// unless [openPerson] replaces how a person's dependencies are opened.
///
/// The device starts with [deviceSettings], kept in memory unless a test
/// passes the [deviceSettingsStore] to look at.
///
/// A person's sync runs [syncOnce] (by default, going through without doing
/// anything): once when their data opens if a test passes it, and whenever
/// the person asks; never on timers, which a widget test would find pending.
Dependencies testDependencies({
  AuthGateway? authGateway,
  SignInAddresses? signInAddresses,
  StudysetGateway? studysetGateway,
  CardGateway? cardGateway,
  NoteGateway? noteGateway,
  PracticeGateway? practiceGateway,
  LearningPathGateway? pathGateway,
  PathAnswerGateway? answerGateway,
  FakePdfSourceGateway? pdfGateway,
  ReviewGateway? reviewGateway,
  TagGateway? tagGateway,
  GeoMapRepository? maps,
  StrokeRepository? strokes,
  SoundPlayer? sounds,
  FilePicker? files,
  FileSaver? fileSaver,
  ExportArchiver? exportArchiver,
  YoutubeVideos? videos,
  PdfEngine? pdfEngine,
  SettingsGateway? settingsGateway,
  FakeConversationGateway? conversationGateway,
  AssetGateway? assetGateway,
  FileServerGateway? assetServer,
  FileCache? assetFiles,
  Future<String> Function()? sourceCodeUrl,
  DictionaryGateway? dictionaryGateway,
  DeviceDictionaries? deviceDictionaries,
  DeviceSettingsStore? deviceSettingsStore,
  DeviceSettings deviceSettings = const DeviceSettings(),
  AppVersion appVersion = const AppVersion(version: '1.0.0', build: '1'),
  PomodoroPlatform? pomodoro,
  PomodoroRunStore? pomodoroRuns,
  PublicProfileGateway? profileGateway,
  PublishGateway? publishGateway,
  PublishedStore? publishedStore,
  StudysetTabStore? studysetTabStore,
  StoredDocument? chosenStudyset,
  StoredDocument? cardDrafts,
  SpaceOwnerStore? spaceOwnerStore,
  SpaceFaceStore? spaceFaceStore,
  ExploreGateway? exploreGateway,
  FeedbackWriteGateway? feedbackWriteGateway,
  FeedbackServerGateway? feedbackServerGateway,
  FeedbackEnvelopes? feedbackEnvelopes,
  DiscussionGateway? discussionGateway,
  SharedSpaceGateway? sharedSpaces,
  SharedKeys? sharedKeys,
  SpaceSetup? spaceSetup,
  SyncOnce? syncOnce,
  PendingChangesStore? pendingChanges,
  // A device that synced before, as most are; false for one whose first
  // sync is still to go through.
  bool syncedBefore = true,
  OpenPerson? openPerson,
  WebSearch? webSearch,
  SpeechInput? speech,
  PhotoPicker? photos,
  JellyfinGateway? jellyfinGateway,
  JellyfinStore? jellyfinStore,
  JellyfinSuggestion? jellyfinSuggestion,
  WebAppAddress? webAppAddress,
  MediaPlayers? mediaPlayers,
  PasswordGateway? passwordGateway,
  AccountKeyStore? accountKeys,
  // Nobody operates the instance unless a test says so.
  InstanceOperatorGateway? operatorGateway,
  // Nothing offered unless a test offers it.
  AssistantGateway? assistantGateway,
  AssistantOperatorGateway? assistantOperatorGateway,
  // A person's own key's provider; none answers unless scripted.
  FakeLlmClient? llm,
  // The instance checks no writing unless a test names its languages.
  GrammarGateway? grammarGateway,
  List<String>? grammarLanguages,
  CourseGateway? courseGateway,
  // Where an editor reaches the app; none, so it can't be paired, unless a
  // test gives one (ADR 0082, D7).
  LoopbackHost? editors,
}) {
  final operators = operatorGateway ?? FakeInstanceOperatorGateway();
  final device = deviceDictionaries ?? noDeviceDictionaries();
  final auth = authGateway ?? FakeAuthGateway();
  final addresses = signInAddresses ?? MemorySignInAddresses();
  final crypto = FakeAccountCrypto();
  final accountKeyStore = accountKeys ?? MemoryAccountKeyStore();
  final engine = pdfEngine ?? FakePdfEngine();
  final jellyfin = JellyfinRepository(
    (device) => jellyfinGateway ?? FakeJellyfinGateway(),
    jellyfinStore ?? MemoryJellyfinStore(),
    deviceName: 'Test',
    appVersion: appVersion.version,
  );
  return Dependencies(
    serverName: 'learn.example.org',
    auth: AuthRepository(auth, addresses),
    passwords: PasswordRepository(
      passwordGateway ?? FakePasswordGateway(auth),
      crypto,
      accountKeyStore,
      auth,
      addresses,
    ),
    instanceOperators: InstanceOperatorRepository(operators),
    agents: AgentRepository(FakeAgentGateway()),
    assistants: AssistantRepository(
      assistantGateway ?? FakeAssistantGateway(),
      llm: llm ?? FakeLlmClient(),
    ),
    assistantOperators: AssistantOperatorRepository(
      assistantOperatorGateway ?? FakeAssistantOperatorGateway(),
      operators,
    ),
    // The picture as it is: drawing it anew is real work a widget test's
    // fake clock can't wait for (halkyone_app's avatar_image_test.dart has
    // it).
    profiles: PublicProfileRepository(
      profileGateway ?? FakePublicProfileGateway(),
      drawAvatar: (picture) async => picture,
    ),
    sourceCodeUrl:
        sourceCodeUrl ?? () async => 'https://example.org/halkyon-learn',
    dictionaries: DictionaryRepository(
      dictionaryGateway ?? FakeDictionaryGateway(),
      device,
    ),
    deviceDictionaries: device,
    maps: maps ?? GeoMapRepository(),
    strokes: strokes ?? StrokeRepository(),
    sounds: sounds ?? FakeSoundPlayer(),
    files: files ?? FakeFilePicker(),
    fileSaver: fileSaver ?? FakeFileSaver(),
    videos: videos ?? FakeYoutubeVideos(),
    pdfEngine: engine,
    ankiPackages: InlineAnkiPackageReader(),
    archives: InlineArchiveReader(),
    exportArchiver: exportArchiver ?? InlineExportArchiver(),
    deviceSettingsStore:
        deviceSettingsStore ?? MemoryDeviceSettingsStore(deviceSettings),
    deviceSettings: deviceSettings,
    appVersion: appVersion,
    pomodoro: pomodoro ?? FakePomodoroPlatform(),
    webSearch:
        webSearch ??
        WebSearch(
          open: (url) async => true,
          deviceSearch: (query) async => false,
        ),
    speech: speech ?? FakeSpeechInput(),
    photos: photos ?? FakePhotoPicker(),
    jellyfin: jellyfin,
    jellyfinSuggestion:
        jellyfinSuggestion ?? JellyfinSuggestion(() async => null),
    webAppAddress: webAppAddress ?? WebAppAddress(() async => null),
    mediaPlayers: mediaPlayers ?? FakeMediaPlayers(),
    openPerson:
        openPerson ??
        (person) async {
          final sync = SyncService(
            syncOnce ?? ({required onMerge}) async {},
            pendingChanges: pendingChanges,
            syncedBefore: syncedBefore,
          );
          if (syncOnce != null) {
            sync.syncNow();
          }
          final studysets = StudysetRepository(
            studysetGateway ?? FakeStudysetGateway(),
          );
          final cards = CardRepository(cardGateway ?? FakeCardGateway());
          final notes = NoteRepository(noteGateway ?? FakeNoteGateway());
          final practice = PracticeRepository(
            practiceGateway ?? FakePracticeGateway(),
          );
          final paths = LearningPathRepository(
            pathGateway ?? FakeLearningPathGateway(),
          );
          final pathProgress = PathProgressRepository(
            answerGateway ?? FakePathAnswerGateway(),
          );
          final tags = TagRepository(
            tagGateway ?? FakeTagGateway(),
            cardChanges: cards.changes,
            noteChanges: notes.changes,
            pathChanges: paths.changes,
          );
          final settings = SettingsRepository(
            settingsGateway ?? FakeSettingsGateway(),
          );
          final conversations = ConversationRepository(
            conversationGateway ?? FakeConversationGateway(),
          );
          final reviews = ReviewRepository(
            reviewGateway ?? FakeReviewGateway(),
          );
          final assets = AssetRepository(
            assetGateway ?? FakeAssetGateway(),
            assetServer ?? FakeFileServerGateway(),
            assetFiles ?? MemoryFileCache(),
            FakeAssetSealing(),
          );
          final pdfSources = fakePdfSources(
            pdfGateway ?? FakePdfSourceGateway(),
            assets,
          );
          final deletions = StudysetDeletions(
            studysets,
            cards,
            notes,
            paths,
            pdfSources,
            practice,
          );
          final studysetProgress = StudysetProgressRepository(
            studysets: studysets,
            cards: cards,
            notes: notes,
            paths: paths,
            pdfs: pdfSources,
            practice: practice,
            reviews: reviews,
            settings: settings,
          );
          final practiceLink = editors == null
              ? null
              : PracticeLink(
                  PracticeDesk(
                    practice,
                    studysets,
                    reviews,
                    app: appVersion.version,
                  ),
                  MemoryDocumentShelf().document('paired_editors.json'),
                  editors,
                );
          unawaited(practiceLink?.start());
          final noteDeletions = NoteDeletions(notes);
          final cardDeletions = CardDeletions(cards);
          final pathDeletions = LearningPathDeletions(paths);
          final stepDeletions = StepDeletions(paths);
          final pdfDeletions = PdfDeletions(pdfSources);
          final conversationDeletions = ConversationDeletions(conversations);
          final studysetTabs = StudysetTabs(
            studysetTabStore ?? MemoryStudysetTabStore(),
          );
          await studysetTabs.open();
          final drafts = CardDrafts(
            cardDrafts ?? MemoryDocumentShelf().document('card_drafts.json'),
          );
          await drafts.open();
          final chosen = ChosenStudyset(
            chosenStudyset ?? MemoryDocumentShelf().document('companion.json'),
          );
          await chosen.open();
          final spaceOwners = SpaceOwners(
            spaceOwnerStore ?? MemorySpaceOwnerStore(),
          );
          await spaceOwners.open();
          final spaceFaces = SpaceFaces(
            spaceFaceStore ?? MemorySpaceFaceStore(),
          );
          await spaceFaces.open();
          final books = JellyfinBooks(
            jellyfin,
            MemoryFileCache(),
            MemoryDocumentShelf().document('jellyfin_books.json'),
          );
          final explored = exploreGateway ?? FakeExploreGateway();
          final courses = CourseRepository(
            courseGateway ?? FakeCourseGateway(),
          );
          return PersonDependencies(
            sync: sync,
            jellyfinBooks: books,
            bookUses: BookUses(
              books,
              assets,
              pdfSources,
              studysets,
              PublishedFiles(explored),
            ),
            studysets: studysets,
            cards: cards,
            notes: notes,
            paths: paths,
            pathProgress: pathProgress,
            pdfSources: pdfSources,
            practice: practice,
            practiceLink: practiceLink,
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
              files: DeviceAssistantFiles(assets, engine),
            ),
            assets: assets,
            deletions: deletions,
            noteDeletions: noteDeletions,
            cardDeletions: cardDeletions,
            pathDeletions: pathDeletions,
            stepDeletions: stepDeletions,
            pdfDeletions: pdfDeletions,
            conversationDeletions: conversationDeletions,
            pomodoroRuns: pomodoroRuns ?? MemoryPomodoroRunStore(),
            studysetTabs: studysetTabs,
            chosenStudyset: chosen,
            cardDrafts: drafts,
            spaceOwners: spaceOwners,
            spaceFaces: spaceFaces,
            publishing: PublishRepository(
              publishGateway ?? FakePublishGateway(),
              publishedStore ?? MemoryPublishedStore(),
            ),
            explore: ExploreRepository(
              explored,
              ReleaseCopier(
                studysets,
                cards,
                notes,
                paths,
                pdfSources,
                tags,
                assets,
              ),
              CopyUpdater(
                studysets,
                cards,
                notes,
                paths,
                pdfSources,
                tags,
                assets,
              ),
              studysets,
            ),
            feedback: FeedbackRepository(
              feedbackWriteGateway ?? FakeFeedbackWriteGateway(),
              feedbackServerGateway ?? FakeFeedbackServerGateway(),
              cards,
              notes,
              paths,
              assets,
              feedbackEnvelopes ?? FakeFeedbackEnvelopes(),
            ),
            discussions: DiscussionRepository(
              discussionGateway ?? FakeDiscussionGateway(),
            ),
            grammar: GrammarChecks(
              grammarGateway ?? FakeGrammarGateway(),
              () async => grammarLanguages,
            ),
            sharedSpaces:
                sharedSpaces ??
                FakeSharedSpaceServer(FakeSharedKeysServer()).as('person'),
            sharedKeys:
                sharedKeys ??
                SharedKeys(
                  FakeSharedKeysServer().as('person'),
                  KeyPins(MemoryKeyPinStore()),
                  FakeContentCipher(),
                  me: 'person',
                ),
            spaceSetup: spaceSetup ?? FakeSpaceSetup(),
            courses: courses,
            onDispose: () async {
              await practiceLink?.dispose();
              await courses.dispose();
              await deletions.dispose();
              await noteDeletions.dispose();
              await cardDeletions.dispose();
              await pathDeletions.dispose();
              await stepDeletions.dispose();
              await pdfDeletions.dispose();
              await conversationDeletions.dispose();
              await studysetProgress.dispose();
              await studysets.dispose();
              await tags.dispose();
              await settings.dispose();
              await conversations.dispose();
              await reviews.dispose();
              await cards.dispose();
              await notes.dispose();
              await practice.dispose();
              await paths.dispose();
              await pathProgress.dispose();
              await pdfSources.dispose();
              await assets.dispose();
              await sync.dispose();
            },
          );
        },
  );
}

/// Reads Anki packages where it is asked to: a widget test's fake clock
/// can't wait for another isolate.
class InlineAnkiPackageReader() implements AnkiPackageReader {
  @override
  Future<AnkiPackage> read(Uint8List bytes) async => readAnkiPackage(
    bytes,
    open: FileAnkiCollectionOpener(Directory.systemTemp),
  );
}

/// Reads archives where it is asked to, as [InlineAnkiPackageReader] reads.
class InlineArchiveReader() implements ArchiveReader {
  @override
  Future<List<ImportArchive>> read(Uint8List bytes) async =>
      readArchives(bytes);

  @override
  Future<List<ImportArchive>> readFile(String path) async =>
      readArchivesFromFile(path);
}

/// Packs exports where it is asked to, as [InlineAnkiPackageReader] reads.
class InlineExportArchiver() implements ExportArchiver {
  @override
  Future<Uint8List> zip(List<ExportFile> files) async => zipExport(files);
}
