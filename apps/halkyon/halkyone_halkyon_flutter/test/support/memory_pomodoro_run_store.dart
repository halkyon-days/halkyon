import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_run_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';

/// Keeps a device's Pomodoro timer in memory.
class MemoryPomodoroRunStore([PomodoroRun? initial])
    implements PomodoroRunStore {
  PomodoroRun? _run = initial;

  /// The timer kept now.
  PomodoroRun? get kept => _run;

  @override
  Future<PomodoroRun?> read() async => _run;

  @override
  Future<void> write(PomodoroRun? run) async => _run = run;
}
