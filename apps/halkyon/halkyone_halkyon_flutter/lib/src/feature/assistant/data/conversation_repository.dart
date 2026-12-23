import 'dart:async';
import 'dart:developer';

import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/feature/assistant/data/conversation_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// A conversation not kept: this device can't seal it with the person's
/// key, and nothing is kept unsealed (ADR 0021, D52).
final class const ConversationNotKept() implements Exception;

/// The person's conversations with assistants (ADR 0021, D13, D51): sealed
/// with their key, synced to their devices, a turn appended for each
/// question and never changed, kept until they delete one.
class ConversationRepository(final ConversationGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen((_) => _changes.add(null));
  }

  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _remoteChanges;

  /// Every conversation, the newest first, now and after every change,
  /// local or synced. A read that fails arrives as an error; the next
  /// change reads again.
  Stream<List<AssistantConversation>> watch() =>
      watchReads(_changes.stream, all, what: 'conversations', logName: _log);

  /// The turns of the conversation [id] in order, now and after every
  /// change, as [watch].
  Stream<List<AssistantTurn>> watchTurns(String id) => watchReads(
    _changes.stream,
    () => turnsOf(id),
    what: 'turns',
    logName: _log,
  );

  /// Every conversation on this device now, the newest first.
  Future<List<AssistantConversation>> all() async => [
    for (final row in await _gateway.conversations()) ?_decodeConversation(row),
  ]..sort((a, b) => b.id.compareTo(a.id));

  /// The turns of the conversation [id] on this device now, in the order
  /// they were kept (their UUID v7 ids', ADR 0001, rule 7).
  Future<List<AssistantTurn>> turnsOf(String id) async => [
    for (final row in await _gateway.turnsOf(id)) ?_decodeTurn(row),
  ]..sort((a, b) => a.id.compareTo(b.id));

  /// Whether this device keeps conversations: only where it seals them.
  Future<bool> keeps() => _gateway.seals();

  /// Starts a conversation with [assistant] in [scope] for [task], titled
  /// by its first [question]; returns its id. Throws [ConversationNotKept]
  /// where this device can't seal it, having written nothing.
  Future<String> start({
    required String question,
    required AssistantRef assistant,
    required AssistantScope scope,
    AssistantTask task = AssistantTask.ask,
  }) async {
    await _refuseUnsealed();
    final id = await _gateway.insertConversation(
      encodeConversationPayload(
        title: AssistantConversation.titleOf(question),
        assistant: assistant,
        scope: scope,
        task: task,
      ),
    );
    _changes.add(null);
    return id;
  }

  /// Keeps a turn of the conversation [id]: its [messages], the question
  /// first, and what their requests counted; returns the turn's id. Throws
  /// [ConversationNotKept] as [start] does.
  Future<String> keep(
    String id,
    List<LlmMessage> messages,
    LlmUsage usage,
  ) async {
    await _refuseUnsealed();
    final turn = await _gateway.insertTurn(
      id,
      encodeTurnPayload(messages, usage),
    );
    _changes.add(null);
    return turn;
  }

  /// Deletes the conversation [id] with its turns, blanked first: the sync
  /// engine keeps deleted rows until their space goes (ADR 0002, rule 2).
  Future<void> delete(String id) async {
    await _gateway.blankConversation(id);
    await _gateway.deleteConversation(id);
    _changes.add(null);
  }

  /// Stops following remote changes.
  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _changes.close();
  }

  Future<void> _refuseUnsealed() async {
    if (!await _gateway.seals()) {
      throw const ConversationNotKept();
    }
  }

  static const _log = 'Conversations';

  AssistantConversation? _decodeConversation(ConversationRow row) {
    try {
      return decodeConversationPayload(
        row.id,
        row.payload,
        startedAt: row.startedAt ?? DateTime.utc(1970),
      );
    } on FormatException catch (error) {
      log('Skipped conversation ${row.id}: ${error.message}', name: _log);
      return null;
    }
  }

  AssistantTurn? _decodeTurn(TurnRow row) {
    try {
      return decodeTurnPayload(
        row.id,
        row.payload,
        writtenAt: row.writtenAt ?? DateTime.utc(1970),
      );
    } on FormatException catch (error) {
      log('Skipped turn ${row.id}: ${error.message}', name: _log);
      return null;
    }
  }
}
