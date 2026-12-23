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
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/sync_learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/sync_note_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/sync_pdf_source_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Serverpod's gateways store what an archive's import writes as the ids
/// given (decided 5 Dec 2026), so importing it again finds them. On the real
/// gateways, over a local database without a server.
void main() {
  final person = const protocol.Uuid().v7obj();
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late Privacy privacy;
  late SpaceWrites writes;
  late SyncStudysetGateway studysets;
  final author = const protocol.Uuid().v7();

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('sync_gateway_ids');
    addTearDown(() => folder.delete(recursive: true));
    final client = protocol.Client('http://127.0.0.1:9/');
    db = await client.createSyncSession(
      '${folder.path}/sync.sqlite',
      persistentUserId: person,
    );
    addTearDown(db.close);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    addTearDown(sync.dispose);
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => alice,
      seen: ledger,
    );
    await keys.refresh();
    writes = SpaceWrites(db, person);
    privacy = Privacy(db, keys, writes);
    addTearDown(() async {
      await privacy.dispose();
      await keys.dispose();
    });
    studysets = SyncStudysetGateway(db, sync, privacy, writes);
  });

  ByteData json(Map<String, Object?> value) =>
      ByteData.sublistView(utf8.encode(jsonEncode(value)));

  String id() => const protocol.Uuid().v7();

  Future<String> studyset() => studysets.insert(
    json({'schemaVersion': 1, 'title': 'Deutsch'}),
    DateTime.utc(2026, 12, 5),
  );

  test('cards, as the ids given', () async {
    final cards = SyncCardGateway(
      db,
      sync,
      author,
      privacy,
      writes,
    );
    final set = await studyset();
    final given = [id(), id()];
    expect(
      await cards.insertCards(set, [
        for (final front in ['eins', 'zwei'])
          (
            position: 'a0$front',
            payload: json({
              'schemaVersion': 1,
              'type': 'basic',
              'front': front,
              'back': '-',
            }),
          ),
      ], ids: given),
      given,
    );
    expect({for (final card in await cards.cardsOf(set)) card.id}, {...given});
  });

  // An archive imported again writes only what its studyset lacks (decided 5
  // Dec 2026): what was deleted from it since is there again.
  test(
    'a card deleted for good before, written again as the same id',
    () async {
      final cards = SyncCardGateway(db, sync, author, privacy, writes);
      final set = await studyset();
      final given = id();
      Future<void> write(String back) => cards.insertCards(
        set,
        [
          (
            position: 'a0',
            payload: json({
              'schemaVersion': 1,
              'type': 'basic',
              'front': 'eins',
              'back': back,
            }),
          ),
        ],
        ids: [given],
      );
      await write('one');
      await cards.blankRevisions(given);
      await cards.deleteCard(given);
      expect(await cards.cardsOf(set), isEmpty);

      await write('uno');

      expect((await cards.cardsOf(set)).single.id, given);
      expect(
        [
          for (final revision in await cards.revisionsOf({given}))
            if (revision.payload.lengthInBytes > 0)
              utf8.decode(Uint8List.sublistView(revision.payload)),
        ],
        [contains('uno')],
      );
    },
  );

  // The person moved it to another studyset since: it isn't in the
  // archive's, though its id is taken.
  test('a card moved elsewhere: writing its id again fails, so the import '
      'has to know it is there', () async {
    final cards = SyncCardGateway(db, sync, author, privacy, writes);
    final set = await studyset();
    final other = await studyset();
    final given = id();
    final card = (
      position: 'a0',
      payload: json({'schemaVersion': 1, 'type': 'basic', 'front': 'eins'}),
    );
    await cards.insertCards(set, [card], ids: [given]);
    await cards.updateStudysets(other, {given: 'a0'});

    await expectLater(
      cards.insertCards(set, [card], ids: [given]),
      throwsA(isA<Exception>()),
    );
    expect((await cards.cardsOf(other)).single.id, given);
  });

  test('a PDF, as the id given', () async {
    final pdfs = SyncPdfSourceGateway(db, sync, privacy, writes);
    final set = await studyset();
    final given = id();
    expect(
      await pdfs.insert(
        id: given,
        studysetId: set,
        position: 'a0',
        payload: json({'schemaVersion': 1, 'title': 'Grammatik'}),
      ),
      given,
    );
    expect(
      [for (final pdf in await pdfs.sources(studysetId: set)) pdf.id],
      [
        given,
      ],
    );
  });

  test('a note, as the id given', () async {
    final notes = SyncNoteGateway(db, sync, author, privacy, writes);
    final set = await studyset();
    final given = id();
    expect(
      (await notes.insertNote(
        id: given,
        studysetId: set,
        position: 'a0',
        payload: json({'schemaVersion': 1, 'title': 'Artikel'}),
      )).noteId,
      given,
    );
    expect([for (final note in await notes.notesOf(set)) note.id], [given]);
  });

  test('a path and its steps, as the ids given', () async {
    final paths = SyncLearningPathGateway(db, sync, author, privacy, writes);
    final set = await studyset();
    final path = id();
    final steps = [id(), id()];
    expect(
      await paths.insertPath(
        id: path,
        studysetId: set,
        position: 'a0',
        payload: json({'schemaVersion': 1, 'title': 'Erste Schritte'}),
      ),
      path,
    );
    expect(
      await paths.insertSteps(path, [
        for (final position in ['a0', 'a1'])
          (
            position: position,
            kind: 'reading',
            payload: json({'schemaVersion': 1}),
          ),
      ], ids: steps),
      steps,
    );
    expect(
      {
        for (final step in await paths.steps({path})) step.id,
      },
      {
        ...steps,
      },
    );
  });
}
