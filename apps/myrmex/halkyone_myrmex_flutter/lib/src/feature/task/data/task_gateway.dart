import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// A task as kept: its `id` and its content, null where it doesn't open.
typedef KeptTask = ({String id, TaskContent? content});

/// Where the person's tasks are kept (ADR 0033, D6): sealed rows synced
/// with Serverpod's engine (`SealedTaskGateway`), each in its project's space.
abstract interface class TaskGateway() {
  /// Every task, by when it was made.
  Future<List<KeptTask>> all();

  /// Keeps a new task, under [id] where given, in the shared [space] where
  /// given (its project's), and returns its ID.
  Future<String> insert(TaskContent content, {String? id, String? space});

  /// Replaces the content of each task [contents] names.
  Future<void> updateAll(Map<String, TaskContent> contents);

  /// Deletes the tasks [ids] together.
  Future<void> delete(Iterable<String> ids);

  /// Fires when the tasks changed, here or on the person's other devices.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
