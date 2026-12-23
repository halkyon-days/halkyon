import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';

/// The person's deletions of kept conversations (ADR 0021, D48), which can
/// be undone for a moment (see [DelayedDeletions]), as a card's or a note's:
/// the conversation leaves the history at once, and is blanked and deleted
/// with its turns once the time to undo is over.
class ConversationDeletions(
  ConversationRepository conversations, {
  super.undoWindow,
}) extends DelayedDeletions {
  this : super(conversations.delete, logName: 'Conversations');
}
