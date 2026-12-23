import 'package:halkyone_myrmex_flutter/src/feature/own/model/own_setting.dart';

/// What the person keeps for themselves of the shared projects and tasks,
/// by project's and by task's ID.
typedef OwnSettings = ({
  Map<String, ProjectOwn> projects,
  Map<String, TaskOwn> tasks,
});

/// Where what the person keeps of projects and tasks for themselves is kept
/// (ADR 0052, D5): sealed rows synced with Serverpod's engine
/// (`SealedOwnSettingGateway`), in the person's own space, one a project or
/// task.
abstract interface class OwnSettingGateway() {
  /// Every one the person keeps; one that doesn't open here, or opens under
  /// another row than its own, left out.
  Future<OwnSettings> all();

  /// Keeps each of [settings], in place of what was kept for its project or
  /// task.
  Future<void> putAll(Iterable<OwnSetting> settings);

  /// Forgets what the person kept of the projects [projectIds] and the tasks
  /// [taskIds], which are gone.
  Future<void> forget({
    Iterable<String> projectIds = const [],
    Iterable<String> taskIds = const [],
  });

  /// Fires when they changed, here or on the person's other devices.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
