import 'package:meta/meta.dart';

/// A minimal cross-app representation of a task.
///
/// This is the contract for surfacing one app's actionable items in another
/// app's task views. Halkyon Learn might surface "review 12 cards in Spanish"
/// as a [TaskShape] that Halkyon ToDo displays alongside native todos.
///
/// Kept deliberately minimal. Apps consuming a [TaskShape] should treat it
/// as opaque metadata; deep-linking back to the originating app is via
/// [deepLink], not by interpreting [sourceAppId] or [externalId].
@immutable
class const TaskShape({
  /// Identifier of the app that owns this task. Conventionally a reverse-DNS
  /// string like `eu.halkyon.learn`.
  required final String sourceAppId,

  /// The originating app's stable identifier for this task. Opaque to
  /// consumers; used together with [sourceAppId] for deduplication.
  required final String externalId,

  /// Human-readable title displayed in the consuming app's task list.
  required final String title,

  /// A URI the consuming app can open to hand off back to the originating
  /// app. Format is app-specific (custom scheme or universal link).
  required final Uri deepLink,

  /// When the task becomes actionable or overdue. Null means "no due date."
  final DateTime? dueAt,

  /// Optional secondary line. Keep short — consumers may truncate.
  final String? subtitle,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskShape &&
          runtimeType == other.runtimeType &&
          sourceAppId == other.sourceAppId &&
          externalId == other.externalId &&
          title == other.title &&
          subtitle == other.subtitle &&
          dueAt == other.dueAt &&
          deepLink == other.deepLink;

  @override
  int get hashCode =>
      Object.hash(sourceAppId, externalId, title, subtitle, dueAt, deepLink);

  @override
  String toString() => 'TaskShape($sourceAppId/$externalId: $title)';
}
