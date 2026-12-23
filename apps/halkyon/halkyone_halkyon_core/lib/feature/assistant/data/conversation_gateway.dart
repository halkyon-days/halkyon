import 'dart:typed_data';

/// A conversation's row as it opened on this device, with when it was
/// started (from its UUID v7 id; null for an id that doesn't say).
typedef ConversationRow = ({String id, ByteData payload, DateTime? startedAt});

/// A turn's row as it opened on this device, with when it was kept (from
/// its UUID v7 id; null for an id that doesn't say).
typedef TurnRow = ({String id, ByteData payload, DateTime? writtenAt});

/// The boundary to the person's conversations with assistants in their
/// local, synced database (ADR 0021, D13, D51). Tests replace it with a
/// fake.
abstract interface class ConversationGateway() {
  /// The conversations that open here, unordered: one that isn't sealed
  /// with the person's key, or doesn't open here, is left out.
  Future<List<ConversationRow>> conversations();

  /// The turns of the conversation [conversationId] that open here,
  /// unordered, as [conversations] leaves them out.
  Future<List<TurnRow>> turnsOf(String conversationId);

  /// Whether this device seals what it writes with the person's key, as
  /// anything kept here must be (D52).
  Future<bool> seals();

  /// Stores a new conversation, sealed; returns its id.
  Future<String> insertConversation(ByteData payload);

  /// Appends a turn, sealed, to the conversation [conversationId]; returns
  /// its id.
  Future<String> insertTurn(String conversationId, ByteData payload);

  /// Blanks the payload of the conversation [conversationId] and of each of
  /// its turns (ADR 0002, rule 2).
  Future<void> blankConversation(String conversationId);

  /// Deletes the conversation [conversationId] and its turns.
  Future<void> deleteConversation(String conversationId);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
