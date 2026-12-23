import 'dart:async';

import 'package:halkyone_app/src/sync/bloc/sync_status_bloc.dart';

/// Syncs now through [bloc] and completes once that sync is over, however it
/// went, or after [timeout]: what a pull to refresh shows its spinner for.
Future<void> syncAndWait(
  SyncStatusBloc bloc, {
  Duration timeout = const Duration(seconds: 30),
}) {
  final done = Completer<void>();
  var started = false;
  final subscription = bloc.stream.listen((status) {
    if (status.syncing) {
      started = true;
    } else if (started && !done.isCompleted) {
      done.complete();
    }
  });
  bloc.add(const SyncStatusEventSyncRequested());
  return done.future
      .timeout(timeout, onTimeout: () {})
      // Not waited for: a broadcast stream's cancel never completes under a
      // widget test's fake clock.
      .whenComplete(() => unawaited(subscription.cancel()));
}
