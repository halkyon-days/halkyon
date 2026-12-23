import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_core/core/sync/sync_space_lookup.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Studysets in a shared space (Halkyon's ADR 0044, D21, D22): written with
/// the space's latest key, refused while none is open, never made readable
/// or given a key of the person's own, and a private studyset the instance
/// claims is shared keeps its own key. On the real gateways, over a local
/// database without a server.
void main() {
  final person = const protocol.Uuid().v7obj();
  final space = const protocol.Uuid().v7();
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late FakeSharedKeysServer server;
  late _Lookup lookup;
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('shared_trees');
    addTearDown(() => folder.delete(recursive: true));
    final client = protocol.Client('http://127.0.0.1:9/');
    db = await client.createSyncSession(
      '${folder.path}/sync.sqlite',
      persistentUserId: person,
    );
    // Closed before its folder goes: a suite of such tests runs out of open
    // files, and Windows deletes no file still open.
    addTearDown(db.close);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    addTearDown(sync.dispose);
    server = FakeSharedKeysServer()
      ..addMember(
        space,
        'alice',
        keys: (
          encryption: alice.encryptionPublicKey,
          signing: alice.signingPublicKey,
        ),
      );
    lookup = _Lookup();
  });

  /// Alice's device, a member of [space].
  Future<
    ({
      Privacy privacy,
      SharedSpaceKeys spaceKeys,
      SyncStudysetGateway studysets,
      SyncCardGateway cards,
      SpaceRouter router,
    })
  >
  device({bool onTheEngine = false}) async {
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => alice,
      seen: ledger,
    );
    await keys.refresh();
    final spaceKeys = SharedSpaceKeys(
      SharedKeys(
        server.as('alice'),
        KeyPins(MemoryKeyPinStore()),
        keys.cipher,
        me: 'alice',
      ),
      keys.cipher,
      () async => {space},
    );
    // On the engine, the router asks the database, and each new row goes
    // where it places it, as the app's do (ADR 0084, Q6).
    final router = SpaceRouter(
      onTheEngine ? SyncSpaceLookup(db, person.uuid) : lookup,
    );
    final writes = onTheEngine
        ? SpaceWrites(db, person, placeOf: router.spaceOf)
        : SpaceWrites(db, person);
    final privacy = Privacy(db, keys, writes)
      ..spaces = router
      ..spaceKeys = spaceKeys;
    addTearDown(() async {
      await privacy.dispose();
      await spaceKeys.dispose();
      await keys.dispose();
    });
    return (
      privacy: privacy,
      spaceKeys: spaceKeys,
      studysets: SyncStudysetGateway(db, sync, privacy, writes),
      cards: SyncCardGateway(
        db,
        sync,
        const protocol.Uuid().v7(),
        privacy,
        writes,
      ),
      router: router,
    );
  }

  ByteData json(Map<String, Object?> value) =>
      ByteData.sublistView(utf8.encode(jsonEncode(value)));

  ByteData cardPayload(String front) => json({
    'schemaVersion': 1,
    'type': 'basic',
    'front': front,
    'back': 'back',
  });

  /// A studyset a member shared, as a sync brings it.
  Future<String> sharedStudyset() async {
    final id = Privacy.newId();
    await protocol.Studyset.db.insertRow(
      db,
      protocol.Studyset(
        id: id,
        payload: json({'schemaVersion': 1, 'title': 'Shared'}),
        updatedAt: DateTime.utc(2026, 11, 11),
        position: 'a0',
      ),
    );
    lookup.shared[space] = {id.uuid};
    return id.uuid;
  }

  Future<List<String?>> revisionKeys(String cardId) async => [
    for (final revision in await protocol.CardRevision.db.find(
      db,
      where: (t) => t.cardId.equals(protocol.UuidValue.withValidation(cardId)),
      orderBy: (t) => t.id,
    ))
      revision.keyId,
  ];

  test('a card written into a shared studyset is refused while no key of '
      "the space is open, then sealed with the space's latest key, an "
      'earlier revision keeping the key it had (D22)', () async {
    final laptop = await device();
    final studyset = await sharedStudyset();

    await expectLater(
      laptop.cards.insertCard(
        studysetId: studyset,
        position: 'a0',
        payload: cardPayload('first'),
      ),
      throwsA(
        isA<PrivacyRefused>().having(
          (r) => r.reason,
          'reason',
          PrivacyRefusal.spaceKeyMissing,
        ),
      ),
    );

    final first = await laptop.spaceKeys.newKey(space);
    final card = await laptop.cards.insertCard(
      studysetId: studyset,
      position: 'a0',
      payload: cardPayload('first'),
    );
    expect(await revisionKeys(card), [first.value]);

    final second = await laptop.spaceKeys.newKey(space);
    await laptop.cards.insertRevision(
      cardId: card,
      parents: const {},
      payload: cardPayload('second'),
    );
    expect(await revisionKeys(card), [first.value, second.value]);
  });

  test('a studyset placed in a space before it is written goes there with '
      "the space's key, and so do the studysets and cards inside it", () async {
    await _joined(db, person, space);
    final laptop = await device(onTheEngine: true);
    final top = Privacy.newId().uuid;
    laptop.router.placeIn(top, space);

    await expectLater(
      laptop.studysets.insert(
        json({'schemaVersion': 1, 'title': 'Shared'}),
        DateTime.utc(2026, 11, 11),
        id: top,
      ),
      throwsA(
        isA<PrivacyRefused>().having(
          (r) => r.reason,
          'reason',
          PrivacyRefusal.spaceKeyMissing,
        ),
      ),
      reason: 'no key of the space is open yet',
    );
    expect(
      await protocol.Studyset.db.findById(
        db,
        protocol.UuidValue.withValidation(top),
      ),
      isNull,
    );

    final key = await laptop.spaceKeys.newKey(space);
    expect(
      await laptop.studysets.insert(
        json({'schemaVersion': 1, 'title': 'Shared'}),
        DateTime.utc(2026, 11, 11),
        id: top,
      ),
      top,
    );
    final child = await laptop.studysets.insert(
      json({'schemaVersion': 1, 'title': 'Inside'}),
      DateTime.utc(2026, 11, 11),
      parentId: top,
    );
    final card = await laptop.cards.insertCard(
      studysetId: child,
      position: 'a0',
      payload: cardPayload('shared'),
    );

    final spaceUuid = protocol.UuidValue.withValidation(space);
    for (final id in [top, child]) {
      final row = (await protocol.Studyset.db.findById(
        db,
        protocol.UuidValue.withValidation(id),
      ))!;
      expect(row.keyId, key.value);
      expect(
        await protocol.Studyset.db.count(
          db,
          where: (t) => t.id.equals(row.id) & t.spaceEquals(spaceUuid),
        ),
        1,
      );
    }
    expect(await revisionKeys(card), [key.value]);
    final sharing = await laptop.studysets.sharing();
    expect(sharing[top], (space: space, viewOnly: false));
    expect(sharing[child], (space: space, viewOnly: false));
    expect(
      await protocol.Card.db.count(
        db,
        where: (t) =>
            t.id.equals(protocol.UuidValue.withValidation(card)) &
            t.spaceEquals(spaceUuid),
      ),
      1,
    );
  });

  test('a shared studyset is never made readable, nor given a key of the '
      "person's own (D21)", () async {
    final laptop = await device();
    final studyset = await sharedStudyset();
    await laptop.spaceKeys.newKey(space);

    for (final private in [false, true]) {
      await expectLater(
        laptop.privacy.setPrivate(studyset, private: private),
        throwsA(
          isA<PrivacyRefused>().having(
            (r) => r.reason,
            'reason',
            PrivacyRefusal.shared,
          ),
        ),
      );
    }
  });

  test('a private studyset the instance claims is shared keeps its own key: '
      'nothing of it is written for the members to read', () async {
    final laptop = await device();
    final own = await laptop.studysets.insert(
      json({'schemaVersion': 1, 'title': 'Diary'}),
      DateTime.utc(2026, 11, 11),
    );
    final ownKey = await laptop.privacy.keyOfStudyset(own);
    await laptop.spaceKeys.newKey(space);

    lookup.shared[space] = {own};
    laptop.privacy.forgetTrees();
    final card = await laptop.cards.insertCard(
      studysetId: own,
      position: 'a0',
      payload: cardPayload('secret'),
    );
    expect(await revisionKeys(card), [ownKey]);
  });
}

/// Makes the person a member who writes of [space] in [db], as a sync
/// brings a space: the engine knows a space by a row in it, here a studyset
/// of a member's.
Future<void> _joined(
  OfflineSyncDatabaseSession db,
  protocol.UuidValue person,
  String space,
) async {
  final uuid = protocol.UuidValue.withValidation(space);
  await db.db.transactionForUser(
    uuid,
    (t) => protocol.Studyset.db.insertRow(
      db,
      protocol.Studyset(payload: ByteData(1)),
      transaction: t,
    ),
  );
  final row = await OfflineSyncSpace.db.findFirstRow(
    db,
    where: (t) => t.uuidSpaceId.equals(uuid),
  );
  await OfflineSyncSpaceMember.db.insertRow(
    db,
    OfflineSyncSpaceMember(
      spaceId: row!.id!,
      userUuid: person,
      role: OfflineSyncSpaceRole.readWrite,
    ),
  );
}

/// The studysets in each shared space, as the sync engine's grants say.
class _Lookup() implements SpaceLookup {
  final shared = <String, Set<String>>{};

  @override
  Future<Map<String, Set<String>>> sharedStudysets() async => shared;

  @override
  Future<Set<String>> readOnlySpaces() async => const {};

  @override
  Future<String?> studysetOfCard(String id) async => null;

  @override
  Future<String?> studysetOfNote(String id) async => null;

  @override
  Future<String?> studysetOfPath(String id) async => null;

  @override
  Future<String?> pathOfStep(String id) async => null;
}
