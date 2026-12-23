import 'package:meta/meta.dart';

/// Base type for events published across Halkyon apps.
///
/// Sealed: all subtypes must be declared in this file. Adding a new event
/// type is a deliberate cross-app contract change, not something that should
/// happen incidentally inside a feature.
@immutable
sealed class const HalkyonEvent({
  /// When the event occurred. Use the app's injected `Clock` to set this,
  /// not `DateTime.now()` directly, so tests can control time.
  required final DateTime occurredAt,
});

/// Emitted when a Halkyon Learn review becomes due for the user.
///
/// Consuming apps (e.g., Halkyon ToDo) can subscribe to surface this as a
/// task or notification.
final class const ReviewDueEvent({
  required super.occurredAt,

  /// Identifier of the studyset whose cards are due.
  required final String studysetId,

  /// Number of cards in this studyset currently due for review.
  required final int dueCount,
}) extends HalkyonEvent {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReviewDueEvent &&
          runtimeType == other.runtimeType &&
          occurredAt == other.occurredAt &&
          studysetId == other.studysetId &&
          dueCount == other.dueCount;

  @override
  int get hashCode => Object.hash(occurredAt, studysetId, dueCount);

  @override
  String toString() =>
      'ReviewDueEvent(studyset=$studysetId, due=$dueCount, at=$occurredAt)';
}
