import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/assistant/data/conversation_gateway.dart';

/// A [ConversationGateway] in memory: conversation ids are
/// `conversation-001`, …, turn ids `turn-001`, …, in the order of creation
/// as UUID v7s are, each started or written a minute after the one before.
class FakeConversationGateway() implements ConversationGateway {
  final _conversations = <String, ByteData>{};
  final _turns = <String, ({String conversationId, ByteData payload})>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _next = 1;

  /// Whether what it writes is sealed with the person's key, as on a device
  /// holding the account's keys.
  bool sealing = true;

  /// The ids of the conversations blanked, in order.
  final blanked = <String>[];

  /// Every payload written, by the row's id.
  final written = <String, ByteData>{};

  static final _start = DateTime.utc(2026, 10, 26, 9);

  DateTime _timeOf(String id) =>
      _start.add(Duration(minutes: int.parse(id.split('-').last)));

  String _id(String kind) => '$kind-${'${_next++}'.padLeft(3, '0')}';

  /// Stores a conversation as if another device had written it and a sync
  /// had brought it here.
  void receiveConversation(String id, ByteData payload) {
    _conversations[id] = payload;
    _remoteChanges.add(null);
  }

  @override
  Future<List<ConversationRow>> conversations() async => [
    for (final MapEntry(key: id, value: payload) in _conversations.entries)
      if (payload.lengthInBytes > 0)
        (id: id, payload: payload, startedAt: _timeOf(id)),
  ];

  @override
  Future<List<TurnRow>> turnsOf(String conversationId) async => [
    for (final MapEntry(key: id, value: turn) in _turns.entries)
      if (turn.conversationId == conversationId &&
          turn.payload.lengthInBytes > 0)
        (id: id, payload: turn.payload, writtenAt: _timeOf(id)),
  ];

  @override
  Future<bool> seals() async => sealing;

  @override
  Future<String> insertConversation(ByteData payload) async {
    _refuseUnsealed();
    final id = _id('conversation');
    _conversations[id] = payload;
    written[id] = payload;
    return id;
  }

  @override
  Future<String> insertTurn(String conversationId, ByteData payload) async {
    _refuseUnsealed();
    final id = _id('turn');
    _turns[id] = (conversationId: conversationId, payload: payload);
    written[id] = payload;
    return id;
  }

  void _refuseUnsealed() {
    if (!sealing) {
      throw StateError('Nothing is written unsealed.');
    }
  }

  @override
  Future<void> blankConversation(String conversationId) async {
    blanked.add(conversationId);
    if (_conversations.containsKey(conversationId)) {
      _conversations[conversationId] = ByteData(0);
    }
    for (final MapEntry(key: id, value: turn) in _turns.entries.toList()) {
      if (turn.conversationId == conversationId) {
        _turns[id] = (conversationId: conversationId, payload: ByteData(0));
      }
    }
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    _conversations.remove(conversationId);
    _turns.removeWhere((_, turn) => turn.conversationId == conversationId);
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;
}
