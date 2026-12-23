import 'package:halkyone_app/src/sync/sync_service.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// This app and the server don't match: the server needs a newer app, or the
/// two disagree on the synced tables (one of them needs an update).
final class const AppServerMismatchException() implements Exception {
  @override
  String toString() =>
      "AppServerMismatchException: this app and the server don't match";
}

/// Whether the server still works with this app's build, asked once per
/// launch: published apps can't be made to update, so the server names the
/// oldest build it works with (`minimumAppBuild` in `instance.info()`).
class AppCompatibility({
  /// This app's build (the number after `+` in its version), or null when it
  /// has none, as in development: such a build is never refused.
  required final int? appBuild,

  /// Asks the server for the oldest build it works with; null for any.
  required final Future<int?> Function() minimumAppBuild,
}) {
  bool? _compatible;

  /// Throws [AppServerMismatchException] if the server no longer works with
  /// this build. A failure to ask passes on, and the next check asks again.
  Future<void> check() async {
    final build = appBuild;
    if (build == null) {
      return;
    }
    final compatible = _compatible ??= switch (await minimumAppBuild()) {
      null => true,
      final minimum => build >= minimum,
    };
    if (!compatible) {
      throw const AppServerMismatchException();
    }
  }
}

/// [sync], checked with [compatibility] first; a sync the engine refuses
/// because the synced tables differ from the server's also ends in
/// [AppServerMismatchException].
SyncOnce compatibleSync(SyncOnce sync, AppCompatibility compatibility) =>
    ({required onMerge}) async {
      await compatibility.check();
      try {
        await sync(onMerge: onMerge);
      } on OfflineSyncTablesHashMismatchException {
        throw const AppServerMismatchException();
      }
    };
