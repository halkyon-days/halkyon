import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/tree_files.dart';
import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/sync_learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/sync_tag_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/sync_path_answer_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/sync_settings_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Private studysets against an instance that changes rows (ADR 0019, the
/// reading of 22 Oct): what the device writes, after the instance withholds,
/// replays, plants or moves rows in its local database as a sync would
/// bring them, is never readable where it was private. On the real
/// gateways, over a local database without a server.
void main() {
  final person = const protocol.Uuid().v7obj();
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('private_trees');
    addTearDown(() => folder.delete(recursive: true));
    final client = protocol.Client('http://127.0.0.1:9/');
    db = await client.createSyncSession(
      '${folder.path}/sync.sqlite',
      persistentUserId: person,
    );
    // Closed before its folder goes: a suite of such tests runs out of open
    // files, and Windows deletes no file still open.
    addTearDown(db.close);
    // Never syncs: the instance's doings are written into the database here.
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    addTearDown(sync.dispose);
  });

  /// A device of the person: its own keys open (none with [account] null)
  /// and what it saw kept in [seen] (a fresh device without).
  Future<_Device> device({
    UnlockedAccountKeys? account,
    MemoryPrivacyLedgerStore? seen,
    TreeFiles? files,
    Future<bool?> Function()? registerHasKeys,
  }) async {
    final ledger = PrivacyLedger(seen ?? MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => account,
      seen: ledger,
      registerHasKeys: registerHasKeys,
    );
    await keys.refresh();
    final writes = SpaceWrites(db, person);
    final privacy = Privacy(db, keys, writes)..files = files;
    addTearDown(() async {
      await privacy.dispose();
      await keys.dispose();
    });
    return _Device(
      privacy,
      SyncStudysetGateway(db, sync, privacy, writes),
      SyncCardGateway(
        db,
        sync,
        const protocol.Uuid().v7(),
        privacy,
        writes,
      ),
      SyncTagGateway(db, sync, privacy),
      SyncSettingsGateway(db, sync, privacy),
      SyncLearningPathGateway(
        db,
        sync,
        const protocol.Uuid().v7(),
        privacy,
        writes,
      ),
      SyncPathAnswerGateway(db, sync, privacy),
    );
  }

  ByteData json(Map<String, Object?> value) =>
      ByteData.sublistView(utf8.encode(jsonEncode(value)));

  ByteData studysetPayload(String title) =>
      json({'schemaVersion': 1, 'title': title});

  ByteData cardPayload(String front) => json({
    'schemaVersion': 1,
    'type': 'basic',
    'front': front,
    'back': 'back',
  });

  Future<List<protocol.CardRevision>> revisionsOf(String cardId) =>
      protocol.CardRevision.db.find(
        db,
        where: (t) =>
            t.cardId.equals(protocol.UuidValue.withValidation(cardId)),
      );

  /// Whether every revision of [cardId] in the database is sealed.
  Future<bool> sealed(String cardId) async =>
      (await revisionsOf(cardId)).every((r) => r.keyId != null);

  /// Writes [row] into the database as the instance would, by a sync.
  Future<void> instanceWrites(Object row) async {
    switch (row) {
      case final protocol.Studyset studyset:
        await protocol.Studyset.db.updateRow(db, studyset);
      case final protocol.CardRevision revision:
        await protocol.CardRevision.db.insertRow(db, revision);
      case final protocol.Tag tag:
        await protocol.Tag.db.insertRow(db, tag);
      case final protocol.PersonSettings settings:
        await protocol.PersonSettings.db.updateRow(db, settings);
    }
  }

  test('a new studyset is private, and its cards are written sealed', () async {
    final laptop = await device(account: alice);
    final id = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final card = await laptop.cards.insertCard(
      studysetId: id,
      position: 'a0',
      payload: cardPayload('secret'),
    );

    expect(await sealed(card), isTrue);
    final row = (await laptop.studysets.all()).single;
    expect(row.isPrivate, isTrue);
    expect(row.locked, isFalse);
  });

  test("revisions written many at once are sealed each with its card's "
      'key, as one at a time are; a readable tree keeps them readable and '
      'signed', () async {
    final laptop = await device(account: alice);
    final diary = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final secret = await laptop.cards.insertCard(
      studysetId: diary,
      position: 'a0',
      payload: cardPayload('secret'),
    );
    final open = await laptop.studysets.insert(
      studysetPayload('Open'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.studysets.setPrivate(open, private: false);
    final shared = await laptop.cards.insertCard(
      studysetId: open,
      position: 'a0',
      payload: cardPayload('shared'),
    );
    final heads = {
      for (final id in [secret, shared])
        id: (await revisionsOf(id)).single.id!.uuid,
    };

    await laptop.cards.insertRevisions([
      for (final id in [secret, shared])
        (
          id: laptop.cards.newRevisionId(),
          cardId: id,
          parents: {heads[id]!},
          payload: cardPayload('$id again'),
        ),
    ]);

    expect(await revisionsOf(secret), hasLength(2));
    expect(await sealed(secret), isTrue);
    final readable = await revisionsOf(shared);
    expect(readable, hasLength(2));
    expect(readable.every((r) => r.keyId == null && r.nonce != null), isTrue);
    expect(
      [
        for (final row in await laptop.cards.revisionsOf({secret, shared}))
          utf8.decode(row.payload.buffer.asUint8List()),
      ],
      containsAll([contains('$secret again'), contains('$shared again')]),
    );
  });

  test(
    "a readable top row the instance replays doesn't make the tree "
    'readable: new cards are sealed, and the replayed row is locked',
    () async {
      final laptop = await device(account: alice);
      final id = await laptop.studysets.insert(
        studysetPayload('Diary'),
        DateTime.utc(2026, 10, 22),
      );
      final top = (await protocol.Studyset.db.findById(
        db,
        protocol.UuidValue.withValidation(id),
      ))!;

      // The instance hands back a readable version of it, as from before.
      await instanceWrites(
        protocol.Studyset(
          id: top.id,
          spaceId: top.spaceId,
          parentId: top.parentId,
          position: top.position,
          updatedAt: top.updatedAt,
          payload: studysetPayload('Old'),
        ),
      );
      laptop.privacy.forgetTrees();
      final card = await laptop.cards.insertCard(
        studysetId: id,
        position: 'a0',
        payload: cardPayload('written after'),
      );

      expect(await sealed(card), isTrue);
      final row = (await laptop.studysets.all()).single;
      expect(row.isPrivate, isTrue);
      expect(row.locked, isTrue, reason: 'nobody signed the replayed row');
    },
  );

  test('a key record withheld from a device that saw it never makes it write '
      'readable', () async {
    final seen = MemoryPrivacyLedgerStore();
    final laptop = await device(account: alice, seen: seen);
    final id = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final card = await laptop.cards.insertCard(
      studysetId: id,
      position: 'a0',
      payload: cardPayload('first'),
    );
    await laptop.privacy.ledger.flush();

    // The instance withholds the tree's record alone, and the device
    // starts again.
    await protocol.ContentKey.db.deleteWhere(
      db,
      where: (t) => t.dataKeyId.like('s1.$id.%'),
    );
    final again = await device(account: alice, seen: seen);

    await expectLater(
      again.cards.insertRevision(
        cardId: card,
        parents: const {},
        payload: cardPayload('second'),
      ),
      throwsStateError,
      reason: 'the key is not open here, so nothing is written at all',
    );
    expect(await sealed(card), isTrue);
  });

  test('moving a private studyset under a readable one changes nothing: it '
      'is private by its own record', () async {
    final laptop = await device(account: alice);
    final private = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.privacy.setPrivate(private, private: true);
    final readable = await laptop.studysets.insert(
      studysetPayload('Kitchen German'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.studysets.setPrivate(readable, private: false);
    final row = (await protocol.Studyset.db.findById(
      db,
      protocol.UuidValue.withValidation(private),
    ))!;

    // The instance moves it.
    await instanceWrites(
      row.copyWith(parentId: protocol.UuidValue.withValidation(readable)),
    );
    laptop.privacy.forgetTrees();
    final card = await laptop.cards.insertCard(
      studysetId: private,
      position: 'a0',
      payload: cardPayload('written after'),
    );

    expect(await sealed(card), isTrue);
  });

  test('a readable revision the instance plants in a private tree is locked, '
      'never shown', () async {
    final laptop = await device(account: alice);
    final id = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final card = await laptop.cards.insertCard(
      studysetId: id,
      position: 'a0',
      payload: cardPayload('mine'),
    );

    await instanceWrites(
      protocol.CardRevision(
        id: Privacy.newId(),
        cardId: protocol.UuidValue.withValidation(card),
        parents: const [],
        authorId: const protocol.Uuid().v7obj(),
        payload: cardPayload('planted'),
      ),
    );
    final revisions = await laptop.cards.revisionsOf({card});

    expect(revisions, hasLength(2));
    expect(
      [
        for (final r in revisions)
          if (r.payload.lengthInBytes > 0)
            utf8.decode(Uint8List.sublistView(r.payload)),
      ],
      [contains('mine')],
    );
  });

  test("a readable revision a device of the person signed, that hadn't heard "
      'yet, is shown and sealed anew', () async {
    final laptop = await device(account: alice);
    final id = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final card = await laptop.cards.insertCard(
      studysetId: id,
      position: 'a0',
      payload: cardPayload('mine'),
    );
    final stale = Privacy.newId();
    final signed = laptop.privacy.seal(
      cardPayload('from the phone'),
      keyId: null,
      table: 'card_revision',
      id: stale.uuid,
      bound: 'card:$card',
    );
    expect(signed.nonce, isNotNull, reason: 'a readable row is signed');
    await instanceWrites(
      protocol.CardRevision(
        id: stale,
        cardId: protocol.UuidValue.withValidation(card),
        parents: const [],
        authorId: const protocol.Uuid().v7obj(),
        nonce: signed.nonce,
        payload: signed.payload,
      ),
    );

    expect(
      [
        for (final r in await laptop.cards.revisionsOf({card}))
          utf8.decode(Uint8List.sublistView(r.payload)),
      ],
      containsAll([contains('mine'), contains('from the phone')]),
    );
    await laptop.privacy.maintain();
    expect(await sealed(card), isTrue);
  });

  test('cards of a private studyset are never moved into a readable one, '
      'and readable ones moved into a private one are sealed', () async {
    final laptop = await device(account: alice);
    final private = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final readable = await laptop.studysets.insert(
      studysetPayload('Kitchen German'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.studysets.setPrivate(readable, private: false);
    final secret = await laptop.cards.insertCard(
      studysetId: private,
      position: 'a0',
      payload: cardPayload('secret'),
    );
    final open = await laptop.cards.insertCard(
      studysetId: readable,
      position: 'a0',
      payload: cardPayload('open'),
    );
    expect(await sealed(open), isFalse);

    await expectLater(
      laptop.cards.updateStudyset(secret, readable, 'a1'),
      throwsA(
        isA<PrivacyRefused>().having(
          (e) => e.reason,
          'reason',
          PrivacyRefusal.movedIntoReadable,
        ),
      ),
    );
    expect(
      (await protocol.Card.db.findById(
        db,
        protocol.UuidValue.withValidation(secret),
      ))!.studysetId.uuid,
      private,
    );
    expect(await sealed(secret), isTrue);

    await laptop.cards.updateStudyset(open, private, 'a1');
    expect(await sealed(open), isTrue);
  });

  test('cards moved together are all checked before any moves: one private '
      'card among them keeps every one where it was; readable ones moved '
      'into a private studyset together are all sealed', () async {
    final laptop = await device(account: alice);
    final private = await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final readable = await laptop.studysets.insert(
      studysetPayload('Kitchen German'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.studysets.setPrivate(readable, private: false);
    final elsewhere = await laptop.studysets.insert(
      studysetPayload('Cooking'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.studysets.setPrivate(elsewhere, private: false);
    final secret = await laptop.cards.insertCard(
      studysetId: private,
      position: 'a0',
      payload: cardPayload('secret'),
    );
    final opens = [
      for (final front in ['open 1', 'open 2'])
        await laptop.cards.insertCard(
          studysetId: elsewhere,
          position: 'a0',
          payload: cardPayload(front),
        ),
    ];
    Future<String> studysetOf(String card) async =>
        (await protocol.Card.db.findById(
          db,
          protocol.UuidValue.withValidation(card),
        ))!.studysetId.uuid;

    await expectLater(
      laptop.cards.updateStudysets(readable, {
        opens[0]: 'a1',
        secret: 'a2',
        opens[1]: 'a3',
      }),
      throwsA(isA<PrivacyRefused>()),
    );
    expect(
      [for (final card in opens) await studysetOf(card)],
      [
        elsewhere,
        elsewhere,
      ],
    );
    expect(await studysetOf(secret), private);

    await laptop.cards.updateStudysets(private, {
      opens[0]: 'a1',
      opens[1]: 'a2',
    });
    for (final card in opens) {
      expect(await studysetOf(card), private);
      expect(await sealed(card), isTrue);
    }
  });

  test('a private topic moved into a readable studyset stays private, with a '
      'key of its own', () async {
    final laptop = await device(account: alice);
    final private = await laptop.studysets.insert(
      studysetPayload('Japanese'),
      DateTime.utc(2026, 10, 22),
    );
    final topic = await laptop.studysets.insert(
      studysetPayload('N3'),
      DateTime.utc(2026, 10, 22),
      parentId: private,
    );
    final card = await laptop.cards.insertCard(
      studysetId: topic,
      position: 'a0',
      payload: cardPayload('secret'),
    );
    final readable = await laptop.studysets.insert(
      studysetPayload('Kitchen German'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.studysets.setPrivate(readable, private: false);

    await laptop.studysets.updateParent(
      topic,
      readable,
      'a1',
      DateTime.utc(2026, 10, 22),
    );

    expect(await sealed(card), isTrue);
    expect(await laptop.privacy.ownKeyOf(topic), isNotNull);
    expect(await laptop.privacy.keyOfStudyset(readable), isNull);
    final again = await laptop.cards.insertCard(
      studysetId: topic,
      position: 'a1',
      payload: cardPayload('written after'),
    );
    expect(await sealed(again), isTrue);
  });

  test('an interrupted rewrite is finished as the data opens again', () async {
    final seen = MemoryPrivacyLedgerStore();
    final files = _FailingFiles();
    final laptop = await device(account: alice, seen: seen, files: files);
    final readable = await laptop.studysets.insert(
      studysetPayload('Kitchen German'),
      DateTime.utc(2026, 10, 22),
    );
    await laptop.studysets.setPrivate(readable, private: false);
    final card = await laptop.cards.insertCard(
      studysetId: readable,
      position: 'a0',
      payload: json({
        'schemaVersion': 1,
        'type': 'basic',
        'front': 'asset:${files.asset}',
        'back': 'back',
      }),
    );

    // A file that failed to move: counted, and owed.
    expect(await laptop.studysets.setPrivate(readable, private: true), 1);
    await laptop.privacy.ledger.flush();
    expect(laptop.privacy.ledger.pending, hasLength(1));
    expect(laptop.privacy.partlyReadable(readable), isTrue);

    files.failing = false;
    final again = await device(account: alice, seen: seen, files: files);
    await again.privacy.maintain();

    expect(await sealed(card), isTrue);
    expect(again.privacy.ledger.pending, isEmpty);
  });

  test("settings handed back from before a later change aren't read: Count "
      'me is never rolled back', () async {
    final laptop = await device(account: alice);
    final id = await laptop.settings.insert(json({'countLearning': false}));
    final before = (await protocol.PersonSettings.db.findById(
      db,
      protocol.UuidValue.withValidation(id),
    ))!;
    await laptop.settings.updatePayload(id, json({'countLearning': true}));
    await laptop.settings.updatePayload(id, json({'countLearning': false}));
    expect(await laptop.settings.rows(), hasLength(1));

    await instanceWrites(before);

    expect(await laptop.settings.rows(), isEmpty);
  });

  test('a device without the keys of an account that has them makes nothing '
      'readable that would be private', () async {
    final laptop = await device(account: alice);
    await laptop.studysets.insert(
      studysetPayload('Diary'),
      DateTime.utc(2026, 10, 22),
    );
    final keyless = await device();

    await expectLater(
      keyless.studysets.insert(
        studysetPayload('Another'),
        DateTime.utc(2026, 10, 22),
      ),
      throwsA(isA<PrivacyRefused>()),
    );
    await expectLater(
      keyless.tags.insertTag(json({'name': 'N3'})),
      throwsA(isA<PrivacyRefused>()),
    );
    await expectLater(
      keyless.settings.insert(json({'countLearning': true})),
      throwsA(isA<PrivacyRefused>()),
    );
  });

  test("the person's readable tags are sealed once their key exists; a "
      'readable one planted later is left out', () async {
    // Tags from before, written readable.
    final old = Privacy.newId();
    await protocol.Tag.db.insertRow(
      db,
      protocol.Tag(id: old, payload: json({'name': 'JLPT-N3'})),
    );
    final laptop = await device(account: alice);
    await laptop.privacy.maintain();

    final kept = (await protocol.Tag.db.findById(db, old))!;
    expect(kept.keyId, isNotNull);
    expect(await laptop.tags.tags(), hasLength(1));

    await instanceWrites(
      protocol.Tag(id: Privacy.newId(), payload: json({'name': 'JLPT-N3'})),
    );
    expect(await laptop.tags.tags(), hasLength(1));
  });
  group('the short reading of 22 Oct', () {
    Future<String> privateStudyset(_Device d, String title) =>
        d.studysets.insert(studysetPayload(title), DateTime.utc(2026, 10, 22));

    Future<String> readableStudyset(_Device d, String title) async {
      final id = await privateStudyset(d, title);
      await d.studysets.setPrivate(id, private: false);
      return id;
    }

    Future<void> instanceMovesCard(String card, String into) async {
      final row = (await protocol.Card.db.findById(
        db,
        protocol.UuidValue.withValidation(card),
      ))!;
      await protocol.Card.db.updateRow(
        db,
        row.copyWith(studysetId: protocol.UuidValue.withValidation(into)),
      );
    }

    test("making a studyset readable never opens another tree's rows the "
        'instance moved into it', () async {
      final laptop = await device(account: alice);
      final secret = await privateStudyset(laptop, 'Diary');
      final card = await laptop.cards.insertCard(
        studysetId: secret,
        position: 'a0',
        payload: cardPayload('secret'),
      );
      final other = await privateStudyset(laptop, 'Other');

      await instanceMovesCard(card, other);
      laptop.privacy.forgetTrees();
      await laptop.studysets.setPrivate(other, private: false);

      expect(await sealed(card), isTrue);
    });

    test("a sweep never seals another tree's rows under its own key, so a "
        'later readable never opens them', () async {
      final laptop = await device(account: alice);
      final secret = await privateStudyset(laptop, 'Diary');
      final card = await laptop.cards.insertCard(
        studysetId: secret,
        position: 'a0',
        payload: cardPayload('secret'),
      );
      final keyBefore = (await revisionsOf(card)).single.keyId;
      final other = await privateStudyset(laptop, 'Other');

      await instanceMovesCard(card, other);
      laptop.privacy.forgetTrees();
      await laptop.privacy.maintain();

      expect((await revisionsOf(card)).single.keyId, keyBefore);
    });

    test('a replayed sealed row under a key a record ended never leads a '
        "card's next edit to be written readable", () async {
      final laptop = await device(account: alice);
      final secret = await privateStudyset(laptop, 'Diary');
      final card = await laptop.cards.insertCard(
        studysetId: secret,
        position: 'a0',
        payload: cardPayload('secret'),
      );
      // A studyset private once, readable since (as every published one).
      final once = await privateStudyset(laptop, 'Published');
      final old = await laptop.cards.insertCard(
        studysetId: once,
        position: 'a0',
        payload: cardPayload('old'),
      );
      final sealedOld = (await revisionsOf(old)).single;
      await laptop.studysets.setPrivate(once, private: false);

      // The instance hands back the old sealed revision, under its own id,
      // pointed at the card, and moves the card into the readable studyset.
      await protocol.CardRevision.db.updateRow(
        db,
        sealedOld.copyWith(cardId: protocol.UuidValue.withValidation(card)),
      );
      await instanceMovesCard(card, once);
      laptop.privacy.forgetTrees();
      await laptop.cards.revisionsOf({card});
      await laptop.cards.insertRevision(
        cardId: card,
        parents: const {},
        payload: cardPayload('edited'),
      );

      // The newest by its id (UUID v7, ordered by time).
      final newest = ((await revisionsOf(
        card,
      ))..sort((a, b) => a.id!.uuid.compareTo(b.id!.uuid))).last;
      expect(newest.keyId, isNotNull);
    });

    test('a make-readable left pending never runs over a later private '
        'record', () async {
      final files = _FailingFiles()..failing = false;
      final laptop = await device(account: alice, files: files);
      final id = await privateStudyset(laptop, 'Diary');
      files.keys[files.asset] = await laptop.privacy.keyOfStudyset(id);
      final card = await laptop.cards.insertCard(
        studysetId: id,
        position: 'a0',
        payload: json({
          'schemaVersion': 1,
          'type': 'basic',
          'front': 'asset:${files.asset}',
          'back': 'back',
        }),
      );
      // The laptop's make-readable was cut short; the phone has made it
      // private again since.
      laptop.privacy.ledger.begin((studysetId: id, keyId: null, adopt: false));
      await laptop.privacy.keys.newStudysetKey(id);

      await laptop.privacy.maintain();

      expect(await sealed(card), isTrue);
      expect(laptop.privacy.ledger.pending, isEmpty);
      expect(
        files.addedUnder,
        isNot(contains(null)),
        reason: 'nothing was ever made readable, not even for a moment',
      );
    });

    group('Finish and edits nobody signed', () {
      Future<(_Device, String, String)> planted() async {
        final laptop = await device(account: alice);
        final id = await privateStudyset(laptop, 'Diary');
        final card = await laptop.cards.insertCard(
          studysetId: id,
          position: 'a0',
          payload: cardPayload('mine'),
        );
        // A device without the keys edited the card meanwhile, readable.
        await protocol.CardRevision.db.insertRow(
          db,
          protocol.CardRevision(
            id: Privacy.newId(),
            cardId: protocol.UuidValue.withValidation(card),
            parents: const [],
            authorId: const protocol.Uuid().v7obj(),
            payload: cardPayload('from the keyless device'),
          ),
        );
        return (laptop, id, card);
      }

      test('lists each with what it says; left, they stay locked', () async {
        final (laptop, id, card) = await planted();

        final edits = await laptop.privacy.unsignedIn(id);
        expect(edits, hasLength(1));
        expect(edits.single.kind, UnsignedEditKind.card);
        expect(edits.single.preview, contains('from the keyless device'));
        await laptop.privacy.maintain();

        expect(await sealed(card), isFalse);
        expect(
          [
            for (final r in await laptop.cards.revisionsOf({card}))
              if (r.payload.lengthInBytes > 0)
                utf8.decode(Uint8List.sublistView(r.payload)),
          ],
          [contains('mine')],
        );
      });

      test("taken in, exactly those listed are sealed as the person's and "
          'shown; one that came after the list stays locked', () async {
        final (laptop, id, card) = await planted();
        final listed = await laptop.privacy.unsignedIn(id);
        // A sync brings another one nobody signed after the list was shown.
        final later = Privacy.newId();
        await instanceWrites(
          protocol.CardRevision(
            id: later,
            cardId: protocol.UuidValue.withValidation(card),
            parents: const [],
            authorId: const protocol.Uuid().v7obj(),
            payload: cardPayload('planted after the list'),
          ),
        );

        await laptop.privacy.adoptUnsigned(id, listed);

        expect(
          (await protocol.CardRevision.db.findById(
            db,
            protocol.UuidValue.withValidation(listed.single.id),
          ))!.keyId,
          isNotNull,
        );
        expect(
          (await protocol.CardRevision.db.findById(db, later))!.keyId,
          isNull,
        );
        expect(
          [
            for (final r in await laptop.cards.revisionsOf({card}))
              if (r.payload.lengthInBytes > 0)
                utf8.decode(Uint8List.sublistView(r.payload)),
          ],
          containsAll([contains('mine'), contains('keyless')]),
        );
      });

      test('an edit changed since it was listed is not taken in', () async {
        final (laptop, id, card) = await planted();
        final listed = await laptop.privacy.unsignedIn(id);
        final row = (await protocol.CardRevision.db.findById(
          db,
          protocol.UuidValue.withValidation(listed.single.id),
        ))!;
        await protocol.CardRevision.db.updateRow(
          db,
          row.copyWith(payload: cardPayload('swapped after the list')),
        );

        await laptop.privacy.adoptUnsigned(id, listed);

        expect(
          (await protocol.CardRevision.db.findById(db, row.id!))!.keyId,
          isNull,
        );
      });
    });

    test("a file that won't move is owed, the tree partly readable, and the "
        'upkeep goes on', () async {
      final files = _FailingFiles();
      final laptop = await device(account: alice, files: files);
      final id = await readableStudyset(laptop, 'Kitchen German');
      await laptop.cards.insertCard(
        studysetId: id,
        position: 'a0',
        payload: json({
          'schemaVersion': 1,
          'type': 'basic',
          'front': 'asset:${files.asset}',
          'back': 'back',
        }),
      );

      final left = await laptop.studysets.setPrivate(id, private: true);

      expect(left, 1);
      expect(laptop.privacy.partlyReadable(id), isTrue);
      expect(laptop.privacy.ledger.pending, hasLength(1));
      // A tag from before is still sealed by the upkeep meanwhile.
      final tag = Privacy.newId();
      await protocol.Tag.db.insertRow(
        db,
        protocol.Tag(id: tag, payload: json({'name': 'N3'})),
      );
      await laptop.privacy.maintain();
      expect((await protocol.Tag.db.findById(db, tag))!.keyId, isNotNull);
    });

    test("two devices' changes to the settings at once both count", () async {
      final laptop = await device(account: alice);
      final id = await laptop.settings.insert(json({'goal': 1}));
      final phone = await device(account: alice);
      expect(await phone.settings.rows(), hasLength(1));

      await laptop.settings.updatePayload(id, json({'goal': 2}));
      await laptop.settings.updatePayload(id, json({'goal': 3}));
      // The phone, offline meanwhile, writes last, and wins the row.
      await phone.settings.updatePayload(id, json({'goal': 4}));

      final rows = await laptop.settings.rows();
      expect(rows, hasLength(1));
      expect(
        utf8.decode(Uint8List.sublistView(rows.single.payload)),
        contains('4'),
      );
    });

    test('an older readable record handed back never ends a newer private '
        'one, on a device that never saw either', () async {
      final laptop = await device(account: alice);
      final id = await privateStudyset(laptop, 'Diary');
      await laptop.studysets.setPrivate(id, private: false);
      await laptop.studysets.setPrivate(id, private: true);

      final fresh = await device(account: alice);

      expect(await fresh.privacy.keyOfStudyset(id), isNotNull);
    });

    test('a device whose clock is behind the last record still makes a '
        'studyset private', () async {
      final laptop = await device(account: alice);
      final id = await privateStudyset(laptop, 'Diary');
      await laptop.studysets.setPrivate(id, private: false);

      await withClock(
        Clock.fixed(
          DateTime.now().toUtc().subtract(const Duration(seconds: 30)),
        ),
        () => laptop.studysets.setPrivate(id, private: true),
      );

      expect(await laptop.privacy.keyOfStudyset(id), isNotNull);
    });
  });

  group('the final reading of 22 Oct', () {
    Future<String> privateStudyset(_Device d, String title) =>
        d.studysets.insert(studysetPayload(title), DateTime.utc(2026, 10, 22));

    Future<protocol.CardRevision> newestOf(String card) async =>
        ((await revisionsOf(
          card,
        ))..sort((a, b) => a.id!.uuid.compareTo(b.id!.uuid))).last;

    Future<void> instanceRepoints(
      protocol.CardRevision revision,
      String card,
    ) => protocol.CardRevision.db.updateRow(
      db,
      revision.copyWith(cardId: protocol.UuidValue.withValidation(card)),
    );

    test('a sealed revision pointed at another card never gives that card '
        "its key, and making the other tree readable never opens the card's "
        'edits', () async {
      final laptop = await device(account: alice);
      final a = await privateStudyset(laptop, 'Diary');
      final b = await privateStudyset(laptop, 'Published');
      final bCard = await laptop.cards.insertCard(
        studysetId: b,
        position: 'a0',
        payload: cardPayload('b'),
      );
      final bRevision = (await revisionsOf(bCard)).single;
      // A card of the diary another device made: new to the laptop.
      final phone = await device(account: alice);
      final card = await phone.cards.insertCard(
        studysetId: a,
        position: 'a0',
        payload: cardPayload('from the phone'),
      );

      // The instance points B's older revision at it.
      await instanceRepoints(bRevision, card);
      await laptop.cards.revisionsOf({card});
      await laptop.cards.insertRevision(
        cardId: card,
        parents: const {},
        payload: cardPayload('A SECRET EDIT'),
      );
      final edit = await newestOf(card);
      expect(edit.keyId, await laptop.privacy.keyOfStudyset(a));

      // Then points the edit at B's card, and the person makes B readable.
      await instanceRepoints(edit, bCard);
      laptop.privacy.forgetTrees();
      await laptop.studysets.setPrivate(b, private: false);

      final after = (await protocol.CardRevision.db.findById(db, edit.id!))!;
      expect(after.keyId, isNotNull);
      expect(
        utf8.decode(Uint8List.sublistView(after.payload), allowMalformed: true),
        isNot(contains('A SECRET EDIT')),
      );
    });

    test('a revision pointed at another card reads as locked', () async {
      final laptop = await device(account: alice);
      final a = await privateStudyset(laptop, 'Diary');
      final first = await laptop.cards.insertCard(
        studysetId: a,
        position: 'a0',
        payload: cardPayload('first'),
      );
      final second = await laptop.cards.insertCard(
        studysetId: a,
        position: 'a1',
        payload: cardPayload('second'),
      );

      await instanceRepoints((await revisionsOf(first)).single, second);

      expect(
        [
          for (final r in await laptop.cards.revisionsOf({second}))
            if (r.payload.lengthInBytes > 0)
              utf8.decode(Uint8List.sublistView(r.payload)),
        ],
        [contains('second')],
      );
    });

    test('a device without the keys asks again: once a password is set '
        'elsewhere, it writes nothing readable', () async {
      var registerSays = false;
      final keyless = await device(registerHasKeys: () async => registerSays);
      // Nothing private yet: the account has no keys, its studysets are
      // readable (D8).
      await keyless.studysets.insert(
        studysetPayload('Before'),
        DateTime.utc(2026, 10, 22),
      );

      // A password set on another device, which makes keys and a private
      // studyset.
      registerSays = true;
      final laptop = await device(account: alice);
      await privateStudyset(laptop, 'Diary');
      await keyless.privacy.keys.refresh();

      await expectLater(
        keyless.studysets.insert(
          studysetPayload('After'),
          DateTime.utc(2026, 10, 22),
        ),
        throwsA(isA<PrivacyRefused>()),
      );
    });

    test('an instance answering that the account has no keys, while keys '
        'are kept, never makes a device write readable', () async {
      final laptop = await device(account: alice);
      await privateStudyset(laptop, 'Diary');
      final keyless = await device(registerHasKeys: () async => false);

      await expectLater(
        keyless.studysets.insert(
          studysetPayload('After'),
          DateTime.utc(2026, 10, 22),
        ),
        throwsA(isA<PrivacyRefused>()),
      );
    });

    test("a device without the keys writes no card into a tree it can't "
        'tell is private', () async {
      final laptop = await device(account: alice);
      final id = await privateStudyset(laptop, 'Diary');
      final keyless = await device();

      await expectLater(
        keyless.cards.insertCard(
          studysetId: id,
          position: 'a0',
          payload: cardPayload('SECRET from the keyless device'),
        ),
        throwsA(isA<PrivacyRefused>()),
      );
    });

    test('a device without the keys that once saw key rows keeps refusing '
        'when the instance withholds them all and answers no', () async {
      final laptop = await device(account: alice);
      await privateStudyset(laptop, 'Diary');
      final seen = MemoryPrivacyLedgerStore();
      final keyless = await device(
        seen: seen,
        registerHasKeys: () async => false,
      );
      await keyless.privacy.ledger.flush();

      await protocol.ContentKey.db.deleteWhere(
        db,
        where: (t) => t.id.notEquals(null),
      );
      final again = await device(
        seen: seen,
        registerHasKeys: () async => false,
      );

      await expectLater(
        again.studysets.insert(
          studysetPayload('After'),
          DateTime.utc(2026, 10, 22),
        ),
        throwsA(isA<PrivacyRefused>()),
      );
    });

    test('a sweep left owed by a file never takes in edits nobody signed '
        'when it is finished', () async {
      final files = _FailingFiles();
      final laptop = await device(account: alice, files: files);
      final id = await privateStudyset(laptop, 'Diary');
      final card = await laptop.cards.insertCard(
        studysetId: id,
        position: 'a0',
        payload: cardPayload('mine'),
      );
      // A readable revision a stale device signed names a file that won't
      // move, so the sweep stays owed.
      final signedId = Privacy.newId();
      final signed = laptop.privacy.seal(
        json({
          'schemaVersion': 1,
          'type': 'basic',
          'front': 'asset:${files.asset}',
          'back': 'back',
        }),
        keyId: null,
        table: 'card_revision',
        id: signedId.uuid,
        bound: 'card:$card',
      );
      await instanceWrites(
        protocol.CardRevision(
          id: signedId,
          cardId: protocol.UuidValue.withValidation(card),
          parents: const [],
          authorId: const protocol.Uuid().v7obj(),
          nonce: signed.nonce,
          payload: signed.payload,
        ),
      );
      // And one nobody signed.
      final planted = Privacy.newId();
      await instanceWrites(
        protocol.CardRevision(
          id: planted,
          cardId: protocol.UuidValue.withValidation(card),
          parents: const [],
          authorId: const protocol.Uuid().v7obj(),
          payload: cardPayload('planted'),
        ),
      );

      await laptop.privacy.maintain();
      expect(laptop.privacy.ledger.pending, hasLength(1));
      await laptop.privacy.maintain();

      final row = (await protocol.CardRevision.db.findById(db, planted))!;
      expect(row.keyId, isNull, reason: 'nobody asked the person');
    });

    test('a settings row folded away and handed back is never read again: '
        'Count me stays off', () async {
      final laptop = await device(account: alice);
      final phone = await device(account: alice);
      final kept = await laptop.settings.insert(
        json({'countLearning': false}),
      );
      final folded = await phone.settings.insert(
        json({'countLearning': true}),
      );
      final asItWas = (await protocol.PersonSettings.db.findById(
        db,
        protocol.UuidValue.withValidation(folded),
      ))!;
      expect(await laptop.settings.rows(), hasLength(2));
      // The laptop folds it away, as the repository does, and the person
      // turns Count me off.
      await laptop.settings.updatePayload(folded, redactedPayload);
      await laptop.settings.delete(folded);
      await laptop.settings.updatePayload(
        kept,
        json({'countLearning': false}),
      );

      // The instance hands it back as it was.
      await protocol.PersonSettings.db.insertRow(db, asItWas);

      expect([for (final r in await laptop.settings.rows()) r.id], [kept]);
    });

    test('a settings row the instance withheld and hands back after a '
        'newer one is never read again', () async {
      final laptop = await device(account: alice);
      final older = await laptop.settings.insert(
        json({'countLearning': true}),
      );
      final asItWas = (await protocol.PersonSettings.db.findById(
        db,
        protocol.UuidValue.withValidation(older),
      ))!;
      // The instance withholds it; the person turns Count me off, in a row
      // of its own as none is there.
      await protocol.PersonSettings.db.deleteRow(db, asItWas);
      final newer = await laptop.settings.insert(
        json({'countLearning': false}),
      );

      await protocol.PersonSettings.db.insertRow(db, asItWas);

      expect([for (final r in await laptop.settings.rows()) r.id], [newer]);
    });

    test("a device's own settings row deleted by the instance leaves out the "
        "rows it doesn't cover, so another device's older on isn't read "
        'alone', () async {
      final phone = await device(account: alice);
      final mine = await phone.settings.insert(json({'countLearning': false}));
      // The laptop, which never heard of it, turns Count me on in a row of
      // its own.
      final laptop = await device(account: alice);
      await protocol.PersonSettings.db.deleteWhere(
        db,
        where: (t) => t.id.equals(protocol.UuidValue.withValidation(mine)),
      );
      final theirs = await laptop.settings.insert(
        json({'countLearning': true}),
      );
      final row = (await protocol.PersonSettings.db.findById(
        db,
        protocol.UuidValue.withValidation(theirs),
      ))!;
      // The instance hands the phone the laptop's row, withholding the
      // phone's own.
      expect(await protocol.PersonSettings.db.findById(db, row.id!), isNotNull);

      expect([for (final r in await phone.settings.rows()) r.id], isEmpty);
    });

    test('a settings row folded away on another device, its keeper covering '
        'it, is no gap', () async {
      final phone = await device(account: alice);
      final mine = await phone.settings.insert(json({'countLearning': false}));
      final laptop = await device(account: alice);
      final theirs = await laptop.settings.insert(
        json({'countLearning': true}),
      );
      // The laptop folds the phone's into its own, as the repository does.
      final rows = [...await laptop.settings.rows()]
        ..sort((a, b) => a.id.compareTo(b.id));
      expect(rows, hasLength(2));
      final keeper = rows.first.id;
      final other = rows.last.id;
      await laptop.settings.updatePayload(other, redactedPayload);
      await laptop.settings.delete(other);
      await laptop.settings.updatePayload(
        keeper,
        json({'countLearning': false}),
      );

      expect([for (final r in await phone.settings.rows()) r.id], [keeper]);
      expect({mine, theirs}, contains(keeper));
    });

    test('a settings row this device never saw is read only if it brings '
        'news', () async {
      final laptop = await device(account: alice);
      final kept = await laptop.settings.insert(
        json({'countLearning': false}),
      );
      expect(await laptop.settings.rows(), hasLength(1));
      // The phone, before it heard of the laptop's, writes a row of its own;
      // then folds the two, as the repository does, Count me off.
      final phone = await device(account: alice);
      final other = await phone.settings.insert(
        json({'countLearning': true}),
      );
      final asItWas = (await protocol.PersonSettings.db.findById(
        db,
        protocol.UuidValue.withValidation(other),
      ))!;
      expect(await phone.settings.rows(), hasLength(2));
      await phone.settings.updatePayload(other, redactedPayload);
      await phone.settings.delete(other);
      await phone.settings.updatePayload(kept, json({'countLearning': false}));
      expect(await laptop.settings.rows(), hasLength(1));

      // The instance hands the laptop the row it never saw.
      await protocol.PersonSettings.db.insertRow(db, asItWas);

      expect([for (final r in await laptop.settings.rows()) r.id], [kept]);
    });

    test(
      'a write into another tree goes on while a tree is rewritten',
      () async {
        final files = _WaitingFiles();
        final laptop = await device(account: alice, files: files);
        final slow = await laptop.studysets.insert(
          studysetPayload('Kitchen German'),
          DateTime.utc(2026, 10, 22),
        );
        await laptop.studysets.setPrivate(slow, private: false);
        await laptop.cards.insertCard(
          studysetId: slow,
          position: 'a0',
          payload: json({
            'schemaVersion': 1,
            'type': 'basic',
            'front': 'asset:${files.asset}',
            'back': 'back',
          }),
        );
        final other = await privateStudyset(laptop, 'Diary');

        // Making it private waits on its file.
        final rewriting = laptop.studysets.setPrivate(slow, private: true);
        await files.started.future;
        final card = await laptop.cards
            .insertCard(
              studysetId: other,
              position: 'a0',
              payload: cardPayload('written meanwhile'),
            )
            .timeout(const Duration(seconds: 5));

        expect(await sealed(card), isTrue);
        files.go.complete();
        await rewriting;
      },
    );

    group('found by the hostile instance', () {
      test('a write right after another device made the studyset is sealed '
          'with its tree, though this device read nothing since', () async {
        final laptop = await device(account: alice);
        final phone = await device(account: alice);
        final top = await privateStudyset(laptop, 'Japanese');
        final topic = await laptop.studysets.insert(
          studysetPayload('N3'),
          DateTime.utc(2026, 10, 22),
          parentId: top,
        );

        final path = await phone.paths.insertPath(
          studysetId: topic,
          position: 'a0',
          payload: json({'schemaVersion': 1, 'title': 'SECRET'}),
        );

        final row = (await protocol.LearningPath.db.findById(
          db,
          protocol.UuidValue.withValidation(path),
        ))!;
        expect(row.keyId, isNotNull);
      });

      test('a private topic the instance moves to the top level stays '
          'private on a device that never read its row', () async {
        final laptop = await device(account: alice);
        final top = await privateStudyset(laptop, 'Japanese');
        final topic = await laptop.studysets.insert(
          studysetPayload('N3'),
          DateTime.utc(2026, 10, 22),
          parentId: top,
        );
        final phone = await device(account: alice);
        final row = (await protocol.Studyset.db.findById(
          db,
          protocol.UuidValue.withValidation(topic),
        ))!;

        await protocol.Studyset.db.updateRow(
          db,
          // The generated copyWith sets a null given.
          row.copyWith(parentId: null),
        );
        final card = await phone.cards.insertCard(
          studysetId: topic,
          position: 'a0',
          payload: cardPayload('SECRET'),
        );

        expect(await sealed(card), isTrue);
      });

      test('a device that never saw a studyset private, its key record '
          'withheld, writes nothing into it: its row is sealed', () async {
        final phone = await device(account: alice);
        final laptop = await device(account: alice);
        final top = await privateStudyset(laptop, 'Diary');
        await protocol.ContentKey.db.deleteWhere(
          db,
          where: (t) => t.dataKeyId.like('s1.$top.%'),
        );

        await expectLater(
          phone.cards.insertCard(
            studysetId: top,
            position: 'a0',
            payload: cardPayload('SECRET'),
          ),
          throwsA(isA<PrivacyRefused>()),
        );
      });

      test('a studyset made readable by its own record stays readable where '
          "the instance moves it: a private card isn't moved in, and making "
          'the other readable never opens it', () async {
        final laptop = await device(account: alice);
        final open = await privateStudyset(laptop, 'Kitchen German');
        await laptop.studysets.setPrivate(open, private: false);
        final secret = await privateStudyset(laptop, 'Diary');
        final card = await laptop.cards.insertCard(
          studysetId: secret,
          position: 'a0',
          payload: cardPayload('SECRET'),
        );
        final row = (await protocol.Studyset.db.findById(
          db,
          protocol.UuidValue.withValidation(open),
        ))!;
        await protocol.Studyset.db.updateRow(
          db,
          row.copyWith(parentId: protocol.UuidValue.withValidation(secret)),
        );
        // As after the merge that brought it.
        laptop.privacy.forgetTrees();

        await expectLater(
          laptop.cards.updateStudyset(card, open, 'a1'),
          throwsA(isA<PrivacyRefused>()),
        );
        expect(await laptop.privacy.keyOfStudyset(open), isNull);
        expect(await sealed(card), isTrue);
      });

      test("a path's steps and answers are read back", () async {
        final laptop = await device(account: alice);
        final id = await privateStudyset(laptop, 'Diary');
        final path = await laptop.paths.insertPath(
          studysetId: id,
          position: 'a0',
          payload: json({'schemaVersion': 1, 'title': 'Week 1'}),
        );
        final step = await laptop.paths.insertStep(
          pathId: path,
          position: 'a0',
          kind: 'read',
          payload: json({'schemaVersion': 1, 'title': 'Read'}),
        );
        await laptop.answers.insert([
          (
            stepId: step.stepId,
            answeredAt: DateTime.utc(2026, 10, 22),
            outcome: 'done',
            answer: 'mine',
          ),
        ]);

        expect(await laptop.paths.revisions({step.stepId}), hasLength(1));
        expect(
          await laptop.answers.answers(stepIds: {step.stepId}),
          hasLength(1),
        );
      });
    });

    test('a tree stays partly readable while rows in it stay locked', () async {
      final laptop = await device(account: alice);
      final id = await privateStudyset(laptop, 'Diary');
      final card = await laptop.cards.insertCard(
        studysetId: id,
        position: 'a0',
        payload: cardPayload('mine'),
      );
      await instanceWrites(
        protocol.CardRevision(
          id: Privacy.newId(),
          cardId: protocol.UuidValue.withValidation(card),
          parents: const [],
          authorId: const protocol.Uuid().v7obj(),
          payload: cardPayload('planted'),
        ),
      );

      await laptop.privacy.maintain();
      expect(laptop.privacy.partlyReadable(id), isTrue);
      await laptop.privacy.maintain();
      expect(laptop.privacy.partlyReadable(id), isTrue);
    });
  });
}

/// A device's gateways over the shared database.
final class const _Device(
  final Privacy privacy,
  final SyncStudysetGateway studysets,
  final SyncCardGateway cards,
  final SyncTagGateway tags,
  final SyncSettingsGateway settings,
  final SyncLearningPathGateway paths,
  final SyncPathAnswerGateway answers,
);

/// The person's files, one of which won't move while [failing].
final class _FailingFiles() implements TreeFiles {
  /// The one file.
  final String asset = const protocol.Uuid().v7();

  /// Whether moving it fails.
  bool failing = true;

  /// The keys of the files, by their rows.
  final keys = <String, String?>{};

  /// The keys files were added under, in order.
  final addedUnder = <String?>[];

  @override
  Future<bool> exists(String id) async => id == asset || keys.containsKey(id);

  @override
  Future<String?> keyIdOf(String id) async => keys[id];

  @override
  Future<({Uint8List bytes, String fileName, String mimeType})?> plainOf(
    String id,
  ) async => (bytes: Uint8List(4), fileName: 'a.png', mimeType: 'image/png');

  @override
  Future<String> addWithKey(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String? keyId,
  }) async {
    if (failing) {
      throw StateError('No connection');
    }
    addedUnder.add(keyId);
    final id = const protocol.Uuid().v7();
    keys[id] = keyId;
    return id;
  }

  @override
  Future<void> delete(String id) async {}
}

/// The person's files, whose one file moves only once [go] completes.
final class _WaitingFiles() implements TreeFiles {
  /// The one file.
  final String asset = const protocol.Uuid().v7();

  /// Completes once a move began.
  final started = Completer<void>();

  /// Lets the move go on.
  final go = Completer<void>();

  @override
  Future<bool> exists(String id) async => id == asset;

  @override
  Future<String?> keyIdOf(String id) async => null;

  @override
  Future<({Uint8List bytes, String fileName, String mimeType})?> plainOf(
    String id,
  ) async => (bytes: Uint8List(4), fileName: 'a.png', mimeType: 'image/png');

  @override
  Future<String> addWithKey(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String? keyId,
  }) async {
    if (!started.isCompleted) {
      started.complete();
    }
    await go.future;
    return const protocol.Uuid().v7();
  }

  @override
  Future<void> delete(String id) async {}
}
