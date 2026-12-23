import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart'
    show DocumentStorageException, StoredDocument;
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';

/// Where this device keeps its Pomodoro timer while the app is closed: the
/// timer is the device's own, not the person's (decided 2026-10-07).
abstract interface class PomodoroRunStore() {
  /// The timer kept; null when there is none or it can't be read.
  Future<PomodoroRun?> read();

  /// Keeps [run], or forgets the timer when null.
  Future<void> write(PomodoroRun? run);
}

/// Keeps the timer as JSON in [_document], on the person's shelf, which
/// goes with them.
class DocumentPomodoroRunStore(final StoredDocument _document)
    implements PomodoroRunStore {
  @override
  Future<PomodoroRun?> read() async {
    try {
      final text = await _document.read();
      return text == null ? null : PomodoroRun.fromJson(jsonDecode(text));
    } on DocumentStorageException {
      return null;
    } on FormatException catch (error) {
      log('The Pomodoro timer is unreadable', name: 'Pomodoro', error: error);
      return null;
    }
  }

  @override
  Future<void> write(PomodoroRun? run) => run == null
      ? _document.delete()
      : _document.write(jsonEncode(run.toJson()));
}
