import 'dart:async';

import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';

/// A [PomodoroPlatform] that notes what it was asked to show, and presses
/// its buttons when a test says so ([press]).
class FakePomodoroPlatform() implements PomodoroPlatform {
  final _actions = StreamController<PomodoroAction>.broadcast();

  /// The notices shown, in order; null where the timer was cleared.
  final shown = <PomodoroNotice?>[];

  /// Whether the person allowed keeping quiet, or does when asked.
  bool allowsQuiet = false;

  /// How often the person was asked to allow keeping quiet.
  int askedForQuiet = 0;

  /// Whether the device can be kept quiet from the app at all.
  @override
  bool canKeepQuiet = true;

  /// Whether a study session keeps the device quiet now.
  bool quietWhileStudying = false;

  @override
  Future<void> keepQuietWhileStudying({required bool quiet}) async =>
      quietWhileStudying = quiet && allowsQuiet;

  /// What the system shows now.
  PomodoroNotice? get showing => shown.lastOrNull;

  /// Presses [action] outside the app.
  void press(PomodoroAction action) => _actions.add(action);

  @override
  Future<void> show(PomodoroNotice notice) async => shown.add(notice);

  @override
  Future<void> clear() async => shown.add(null);

  @override
  Stream<PomodoroAction> get actions => _actions.stream;

  final _phaseEnds = StreamController<void>.broadcast();

  /// Tells, as the system's alarm does, that a phase ended.
  void endPhase() => _phaseEnds.add(null);

  @override
  Stream<void> get phaseEnds => _phaseEnds.stream;

  /// Whether the timer was stopped outside the app, as the next start asks.
  bool stoppedOutside = false;

  @override
  Future<bool> takeStoppedOutside() async {
    final stopped = stoppedOutside;
    stoppedOutside = false;
    return stopped;
  }

  final _suggestsTopBar = StreamController<bool>.broadcast();
  bool _suggesting = false;

  /// How often the person asked to set up the top bar.
  int topBarSetUps = 0;

  /// Suggests, or no longer suggests, setting up the top bar.
  void suggestTopBar({required bool suggest}) {
    _suggesting = suggest;
    _suggestsTopBar.add(suggest);
  }

  @override
  Stream<bool> get suggestsTopBar async* {
    yield _suggesting;
    yield* _suggestsTopBar.stream;
  }

  @override
  Future<void> setUpTopBar() async => topBarSetUps++;

  @override
  Future<void> dismissTopBarSuggestion() async => suggestTopBar(suggest: false);

  @override
  Future<bool> mayKeepQuiet({bool ask = false}) async {
    if (ask) {
      askedForQuiet++;
    }
    return allowsQuiet;
  }
}
