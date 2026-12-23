import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_base_client/halkyone_base_client.dart' as base;
import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_halkyon_agent/src/agent_drafts.dart';
import 'package:halkyone_halkyon_agent/src/agent_home.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_sync.dart';
import 'package:halkyone_halkyon_agent/src/open_agent.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/asset/data/sync_asset_gateway.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_core/core/sync/sync_space_lookup.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/privacy_feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/serverpod_feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/sync_feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/sync_learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/sync_note_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/sync_pdf_source_gateway.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/sync_practice_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Signs the agent in on [instance] with [token] where given (kept in
/// [home] in place of the one before, ADR 0068, D2), else the one kept
/// there, makes
/// and sets its keys on its first sign-in, and opens its data as Halkyon's
/// app opens a person's (`_openPersonData`): its local database, its
/// sync, its keys and those of the spaces shared with it, and the
/// repositories its library reads and suggests through.
Future<OpenAgent> openAgent(
  AgentHome home,
  Uri instance, {
  String? token,
}) async {
  final signInWith =
      await home.tokenFor(token) ??
      (throw const AgentHomeRefused(
        'No token yet: run `halkyon-agent sign-in` with the one your owner '
        'made in their Profile, or give it in HALKYON_AGENT_TOKEN.',
      ));
  final sessions = ClientAuthSessionManager(storage: _MemoryAuthStorage());
  final client = protocol.Client('$instance')..authSessionManager = sessions;
  final success = await client.modules.base.agentSignIn.signIn(
    token: signInWith,
  );
  await sessions.updateSignedInUser(success);
  final me = success.authUserId.uuid;
  final keys = await _keysOf(home, client.modules.base);

  final db = await client.createSyncSession(
    home.database,
    persistentUserId: success.authUserId,
  );
  final spaceLookup = SyncSpaceLookup(db, me);
  final spaces = SpaceRouter(spaceLookup);
  // Every write names its space (ADR 0084, Q6).
  final writes = SpaceWrites(db, success.authUserId, placeOf: spaces.spaceOf);
  final sync = AgentSync(
    ({required onMerge}) => client.offlineSync.syncOnce(
      db,
      onMergeSuccess: (merge) {
        if (merge is OfflineSyncReceivedMerge) {
          spaces.forget();
          onMerge();
        }
      },
    ),
  );
  final ledger = PrivacyLedger(DocumentPrivacyLedgerStore(home.shelf));
  await ledger.open();
  final contentKeys = ContentKeys(
    SyncContentKeyGateway(db, sync),
    SodiumContentCipher(),
    () async => keys,
    seen: ledger,
    // An agent always has keys (D6).
    registerHasKeys: () async => true,
  );
  final spaceKeys = SharedSpaceKeys(
    SharedKeys(
      ServerpodSharedKeysGateway(client.modules.base),
      KeyPins(DocumentKeyPinStore(home.shelf.document('key_pins.json'))),
      contentKeys.cipher,
      me: me,
    ),
    contentKeys.cipher,
    () async => (await spaceLookup.sharedStudysets()).keys.toSet(),
  );
  final privacy = Privacy(db, contentKeys, writes)
    ..requestSync = sync.requestSync
    ..spaces = spaces
    ..spaceKeys = spaceKeys;
  await contentKeys.refresh();
  spaceKeys.keepUpOn(sync.synced);
  // A key come only now: what was read blank before is read again.
  spaceKeys.opened.listen((_) => sync.contentOpened());

  final studysets = StudysetRepository(
    SyncStudysetGateway(db, sync, privacy, writes),
  );
  final cards = CardRepository(
    SyncCardGateway(db, sync, me, privacy, writes),
  );
  final notes = NoteRepository(SyncNoteGateway(db, sync, me, privacy, writes));
  final paths = LearningPathRepository(
    SyncLearningPathGateway(db, sync, me, privacy, writes),
  );
  // Read and written, never deleted from (ADR 0044, D48).
  final practice = PracticeRepository(
    SyncPracticeGateway(db, sync, me, privacy, writes),
  );
  final cache = DirectoryFileCache(home.files);
  final assets = AssetRepository(
    SyncAssetGateway(db, sync, privacy, writes),
    ServerpodFileServerGateway(client.modules.base),
    cache,
    privacy,
    uploadTriggers: sync.synced,
  );
  final pdfGateway = SyncPdfSourceGateway(db, sync, privacy, writes);
  final pdfs = PdfSourceRepository(pdfGateway, pdfGateway, assets);
  privacy
    ..files = assets
    ..maintainOn(sync.merges);
  final envelopes = PrivacyFeedbackEnvelopes(privacy, spaces, studysets);
  final feedback = FeedbackRepository(
    SyncFeedbackGateway(db, sync, writes),
    ServerpodFeedbackGateway(client, envelopes),
    cards,
    notes,
    paths,
    assets,
    envelopes,
  );
  final library = AgentLibrary(
    studysets: studysets,
    paths: paths,
    cards: cards,
    notes: notes,
    practice: practice,
    feedback: feedback,
    pdfs: pdfs,
  );
  return OpenAgent(
    library: library,
    drafts: AgentDrafts(
      library: library,
      feedback: feedback,
      assets: assets,
      store: home.drafts,
    ),
    uploadFiles: () async {
      await assets.uploadPending();
      return (await cache.pendingUploads()).isEmpty;
    },
    sync: sync,
    close: () async {
      await sync.dispose();
      await assets.dispose();
      await studysets.dispose();
      await cards.dispose();
      await notes.dispose();
      await paths.dispose();
      await practice.dispose();
      await pdfs.dispose();
      await db.close();
      client.close();
    },
  );
}

/// The agent's keys: those kept in [home], else new ones, kept before
/// their public halves are set on the register, once (D6). Keys kept whose
/// public halves the register already has stay as they are.
Future<UnlockedAccountKeys> _keysOf(
  AgentHome home,
  base.Caller agents,
) async {
  final kept = await home.keys();
  final keys = kept ?? await newAccountKeys();
  if (kept == null) {
    await home.keepKeys(keys);
  }
  if (!await home.keysSet()) {
    try {
      await agents.agents.setKeys(
        encryption: ByteData.sublistView(keys.encryptionPublicKey),
        signing: ByteData.sublistView(keys.signingPublicKey),
      );
    } on base.AgentRefusedException catch (refused) {
      // Set by an earlier run that stopped before it noted so; keys made
      // anew now aren't those, and the agent can't take part.
      if (refused.reason != base.AgentRefusal.keysSet || kept == null) {
        rethrow;
      }
    }
    await home.noteKeysSet();
  }
  return keys;
}

/// Keeps the agent's session in memory: it signs in with its token at
/// every start, for a day's session (D43).
final class _MemoryAuthStorage() implements ClientAuthSuccessStorage {
  AuthSuccess? _session;

  @override
  Future<AuthSuccess?> get() async => _session;

  @override
  Future<void> set(AuthSuccess? data) async => _session = data;
}
