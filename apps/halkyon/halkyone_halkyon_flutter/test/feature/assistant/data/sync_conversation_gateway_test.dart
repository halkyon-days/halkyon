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
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/sync_conversation_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

// The conversations on the device's own database (ADR 0021, D13, D51, D52):
// sealed with the person's key, every row; nothing written where the device
// can't seal; and what an instance could make up or move left unread.

final _person = protocol.UuidValue.withValidation(
  '01a16000-0000-7000-8000-000000000001',
);

ByteData _text(String text) => ByteData.sublistView(utf8.encode(text));

/// [payload] as text; sealed bytes, which needn't be UTF-8, as far as they
/// read.
String _read(ByteData payload) =>
    utf8.decode(Uint8List.sublistView(payload), allowMalformed: true);

void main() {
  late Directory folder;
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  final opened = <({ContentKeys keys, Privacy privacy})>[];

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('conversations');
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/db.sqlite', persistentUserId: _person);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
  });
  tearDown(() async {
    for (final device in opened) {
      await device.privacy.dispose();
      await device.keys.dispose();
    }
    opened.clear();
    await sync.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  /// The gateway of a device holding the account's keys, or of one without
  /// them ([account] null) where the register says the account [hasKeys].
  Future<SyncConversationGateway> device({
    UnlockedAccountKeys? account,
    bool hasKeys = true,
  }) async {
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => account,
      seen: ledger,
      registerHasKeys: () async => hasKeys,
    );
    await keys.refresh();
    final privacy = Privacy(db, keys, SpaceWrites(db, _person));
    opened.add((keys: keys, privacy: privacy));
    return SyncConversationGateway(db, sync, privacy);
  }

  final alice = FakeAccountCrypto().keysNumbered(1);

  test('writes every row sealed, and reads it back', () async {
    final gateway = await device(account: alice);
    final id = await gateway.insertConversation(_text('Why て-form?'));
    await gateway.insertTurn(id, _text('Because.'));

    final row = (await protocol.AssistantConversation.db.find(db)).single;
    expect(row.keyId, isNotNull);
    expect(_read(row.payload), isNot(contains('て-form')));
    final turn = (await protocol.AssistantTurn.db.find(db)).single;
    expect(turn.keyId, isNotNull);

    expect(
      _read((await gateway.conversations()).single.payload),
      'Why て-form?',
    );
    expect(_read((await gateway.turnsOf(id)).single.payload), 'Because.');
    expect(await gateway.seals(), isTrue);
  });

  test("a device without the account's keys neither seals nor reads", () async {
    final laptop = await device(account: alice);
    final id = await laptop.insertConversation(_text('Mine'));
    final keyless = await device();

    expect(await keyless.seals(), isFalse);
    expect(await keyless.conversations(), isEmpty);
    await expectLater(
      keyless.insertConversation(_text('Unsealed')),
      throwsA(isA<PrivacyRefused>()),
    );
    await expectLater(
      keyless.insertTurn(id, _text('Unsealed')),
      throwsA(isA<PrivacyRefused>()),
    );
    expect(await protocol.AssistantConversation.db.count(db), 1);
    expect(await protocol.AssistantTurn.db.count(db), 0);
  });

  test('an account without keys keeps none (D52)', () async {
    final gateway = await device(hasKeys: false);

    expect(await gateway.seals(), isFalse);
    await expectLater(
      gateway.insertConversation(_text('Unsealed')),
      throwsA(isA<PrivacyRefused>()),
    );
  });

  test('a readable row, which only an instance could have made, is never '
      'read', () async {
    final gateway = await device(account: alice);
    final id = await gateway.insertConversation(_text('Mine'));
    await protocol.AssistantConversation.db.insertRow(
      db,
      protocol.AssistantConversation(payload: _text('Made up')),
    );
    await protocol.AssistantTurn.db.insertRow(
      db,
      protocol.AssistantTurn(
        conversationId: protocol.UuidValue.withValidation(id),
        payload: _text('Made up'),
      ),
    );

    expect(
      [
        for (final row in await gateway.conversations()) _read(row.payload),
      ],
      ['Mine'],
    );
    expect(await gateway.turnsOf(id), isEmpty);
  });

  test('a turn moved to another conversation no longer opens', () async {
    final gateway = await device(account: alice);
    final first = await gateway.insertConversation(_text('First'));
    final second = await gateway.insertConversation(_text('Second'));
    await gateway.insertTurn(first, _text('Of the first'));
    final turn = (await protocol.AssistantTurn.db.find(db)).single;
    await protocol.AssistantTurn.db.updateRow(
      db,
      turn.copyWith(conversationId: protocol.UuidValue.withValidation(second)),
      columns: (t) => [t.conversationId],
    );

    expect(await gateway.turnsOf(second), isEmpty);
    expect(await gateway.turnsOf(first), isEmpty);
  });

  test('blanks a conversation and its turns, then deletes them', () async {
    final gateway = await device(account: alice);
    final id = await gateway.insertConversation(_text('Gone'));
    await gateway.insertTurn(id, _text('Turn'));

    await gateway.blankConversation(id);
    expect(
      (await protocol.AssistantTurn.db.find(db)).single.payload.lengthInBytes,
      0,
    );
    expect(await gateway.conversations(), isEmpty);

    await gateway.deleteConversation(id);
    expect(await protocol.AssistantConversation.db.count(db), 0);
    expect(await protocol.AssistantTurn.db.count(db), 0);
  });
}
