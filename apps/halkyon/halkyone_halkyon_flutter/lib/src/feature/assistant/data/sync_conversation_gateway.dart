import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/assistant/data/conversation_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [ConversationGateway] on the person's local database, which the sync
/// engine keeps in step with their other devices. Everything is sealed with
/// the person's key ([Privacy], ADR 0021, D13), a turn bound to its
/// conversation, so the instance can't move it to another; a row that isn't
/// sealed is never read, as nothing here writes one (D52).
class SyncConversationGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
  final Privacy _privacy,
) implements ConversationGateway {
  static const _conversations = 'assistant_conversation';
  static const _turns = 'assistant_turn';

  @override
  Future<List<ConversationRow>> conversations() async {
    await _privacy.keys.refresh();
    return [
      for (final row in await protocol.AssistantConversation.db.find(_db))
        if (_opened(
              (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
              table: _conversations,
              id: row.id!.uuid,
              bound: '',
            )
            case final payload?)
          (
            id: row.id!.uuid,
            payload: payload,
            startedAt: uuidV7Time(row.id!.uuid),
          ),
    ];
  }

  @override
  Future<List<TurnRow>> turnsOf(String conversationId) async {
    await _privacy.keys.refresh();
    return [
      for (final row in await protocol.AssistantTurn.db.find(
        _db,
        where: (t) => t.conversationId.equals(_uuid(conversationId)),
      ))
        if (_opened(
              (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
              table: _turns,
              id: row.id!.uuid,
              bound: 'conversation:$conversationId',
            )
            case final payload?)
          (
            id: row.id!.uuid,
            payload: payload,
            writtenAt: uuidV7Time(row.id!.uuid),
          ),
    ];
  }

  /// [envelope]'s payload where it is sealed and opens here; null for one
  /// that is readable (nothing here writes one: the instance made it up),
  /// blank (being deleted), or doesn't open.
  ByteData? _opened(
    Envelope envelope, {
    required String table,
    required String id,
    required String bound,
  }) {
    if (envelope.keyId == null) {
      return null;
    }
    return switch (_privacy.open(
      envelope,
      table: table,
      id: id,
      bound: bound,
    )) {
      Readable(:final payload) when payload.lengthInBytes > 0 => payload,
      _ => null,
    };
  }

  @override
  Future<bool> seals() async {
    try {
      return await _privacy.personalKey() != null;
    } on PrivacyRefused {
      return false;
    }
  }

  /// The person's key, which everything here is sealed with; refused where
  /// this device has none (the repository asks [seals] first).
  Future<String> _key() async =>
      await _privacy.personalKey() ??
      (throw const PrivacyRefused(PrivacyRefusal.keysMissing));

  @override
  Future<String> insertConversation(ByteData payload) async {
    final id = Privacy.newId();
    final sealed = _privacy.seal(
      payload,
      keyId: await _key(),
      table: _conversations,
      id: id.uuid,
      bound: '',
    );
    await protocol.AssistantConversation.db.insertRow(
      _db,
      protocol.AssistantConversation(
        id: id,
        keyId: sealed.keyId,
        nonce: sealed.nonce,
        payload: sealed.payload,
      ),
    );
    _sync.requestSync();
    return id.uuid;
  }

  @override
  Future<String> insertTurn(String conversationId, ByteData payload) async {
    final id = Privacy.newId();
    final sealed = _privacy.seal(
      payload,
      keyId: await _key(),
      table: _turns,
      id: id.uuid,
      bound: 'conversation:$conversationId',
    );
    await protocol.AssistantTurn.db.insertRow(
      _db,
      protocol.AssistantTurn(
        id: id,
        conversationId: _uuid(conversationId),
        keyId: sealed.keyId,
        nonce: sealed.nonce,
        payload: sealed.payload,
      ),
    );
    _sync.requestSync();
    return id.uuid;
  }

  @override
  Future<void> blankConversation(String conversationId) async {
    final id = _uuid(conversationId);
    // Column-scoped updates, which sync like any other edit (ADR 0002,
    // rule 2).
    await protocol.AssistantTurn.db.update(
      _db,
      [
        for (final turn in await protocol.AssistantTurn.db.find(
          _db,
          where: (t) => t.conversationId.equals(id),
        ))
          turn.copyWith(payload: redactedPayload),
      ],
      columns: (t) => [t.payload],
    );
    if (await protocol.AssistantConversation.db.findById(_db, id)
        case final conversation?) {
      await protocol.AssistantConversation.db.updateRow(
        _db,
        conversation.copyWith(payload: redactedPayload),
        columns: (t) => [t.payload],
      );
    }
    _sync.requestSync();
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    final id = _uuid(conversationId);
    await protocol.AssistantTurn.db.deleteWhere(
      _db,
      where: (t) => t.conversationId.equals(id),
    );
    await protocol.AssistantConversation.db.deleteWhere(
      _db,
      where: (t) => t.id.equals(id),
    );
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;

  static protocol.UuidValue _uuid(String id) =>
      protocol.UuidValue.withValidation(id);
}
