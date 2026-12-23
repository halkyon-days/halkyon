import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';

/// A project as kept: its `id` and its content, null where it doesn't open.
typedef KeptProject = ({String id, ProjectContent? content});

/// Where the person's projects are kept (ADR 0033, D6): sealed rows
/// synced with Serverpod's engine (`SealedProjectGateway`).
abstract interface class ProjectGateway() {
  /// Every project, by when it was made.
  Future<List<KeptProject>> all();

  /// Whether a project [id] is kept, opened or not.
  Future<bool> has(String id);

  /// Keeps a new project, under [id] where given, in the shared [space] where
  /// given (the top of a project shared), and returns its ID.
  Future<String> insert(ProjectContent content, {String? id, String? space});

  /// Replaces the project [id]'s content.
  Future<void> update(String id, ProjectContent content);

  /// Deletes the projects [ids] together.
  Future<void> delete(Iterable<String> ids);

  /// The Inbox's ID; throws where this device can't know it yet (without the
  /// account's keys on Serverpod's engine).
  String get inboxId;

  /// Whether this device knows [inboxId].
  bool get knowsInbox;

  /// Reads what the gateway needs anew before an Inbox is made (the keys).
  Future<void> refresh();

  /// Fires when the projects changed, here or on the person's other devices.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
