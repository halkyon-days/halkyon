import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';

/// What the person can do with the timer from outside the app: the buttons
/// of its notification or top-bar indicator.
enum PomodoroAction() {
  pause,
  resume,
  skip,
  stop,
}

/// A phase of the timer's cycle, as the system shows the cycle: its kind and
/// length.
typedef PomodoroSegment = ({PomodoroPhase phase, Duration length});

/// What the system shows of a running or paused timer, in the app's
/// language: in Android's ongoing notification (on Android 16 a Live Update
/// with the cycle as segments), in GNOME's top bar.
final class const PomodoroNotice({
  /// The phase under way, as "Focus".
  required final String title,

  /// What else to say, as the profile's name, or "Paused".
  required final String text,

  /// Where the phase stands, for systems that can't count down: "Until
  /// 10:25", or "12:34 left" while paused.
  required final String status,

  /// The phase under way.
  required final PomodoroPhase phase,

  /// When the phase ends; null while paused.
  required final DateTime? endsAt,

  /// What is left of the phase while paused.
  required final Duration left,

  /// The phases of the cycle, in order.
  required final List<PomodoroSegment> cycle,

  /// Where in [cycle] the timer is.
  required final int indexInCycle,

  /// How much of [cycle] had passed when the notice was made.
  required final Duration elapsedInCycle,

  /// The alert when the phase ends, as "Time for a break".
  required final String alertTitle,

  /// What the alert says besides, as what comes next.
  required final String alertText,

  /// The buttons' labels.
  required final Map<PomodoroAction, String> actions,

  /// Whether the device keeps quiet now (Do Not Disturb while focusing).
  required final bool quiet,

  /// The timer's name in the system, as Android's notification settings
  /// list it.
  required final String timerName,

  /// The name of its alerts there.
  required final String alertsName,
}) with Equatable {
  /// Whether the phase is running.
  bool get isRunning => endsAt != null;

  @override
  List<Object?> get props => [
    title,
    text,
    status,
    phase,
    endsAt,
    left,
    cycle,
    indexInCycle,
    elapsedInCycle,
    alertTitle,
    alertText,
    actions,
    quiet,
    timerName,
    alertsName,
  ];
}

/// The system's side of the timer: showing it outside the app, alerting
/// when a phase ends (with sound and vibration, also while the app is in
/// the background), the buttons pressed there, and keeping the device quiet
/// while focusing.
abstract interface class PomodoroPlatform() {
  /// Shows [notice] in place of what was shown, and alerts when its phase
  /// ends unless another notice comes first.
  Future<void> show(PomodoroNotice notice);

  /// Takes the timer away from the system, and lets the device make noise
  /// again.
  Future<void> clear();

  /// The buttons pressed outside the app.
  Stream<PomodoroAction> get actions;

  /// The system telling that a phase ended (its alarm), which the app's own
  /// timers may have slept through with the device.
  Stream<void> get phaseEnds;

  /// Whether the timer was stopped outside the app while the app was gone
  /// (its notification's Stop); forgets it.
  Future<bool> takeStoppedOutside();

  /// Whether the person allowed the app to keep the device quiet; asks
  /// them (the system's settings may open) when [ask].
  Future<bool> mayKeepQuiet({bool ask = false});

  /// Whether the app can keep the device quiet here at all, given leave
  /// ([mayKeepQuiet]): not where the system lets no app turn Do Not
  /// Disturb or Focus on (Windows, macOS, iOS).
  bool get canKeepQuiet;

  /// Keeps the device quiet while a study session is open, where the
  /// person allowed it (the developer's list of 17 Dec 2026), or, once it
  /// isn't [quiet], gives back what was before, unless the timer's focus
  /// still keeps it quiet; the timer's ending its quiet leaves it while a
  /// session keeps it.
  Future<void> keepQuietWhileStudying({required bool quiet});

  /// Whether to suggest what lets the desktop's top bar show the timer, now
  /// and on every change: on a desktop whose top bar shows no icons, until
  /// the person dismisses the suggestion (decided 2026-10-07: a suggestion,
  /// no notification standing in).
  Stream<bool> get suggestsTopBar;

  /// Asks the desktop to install or switch on what shows the timer in the
  /// top bar (its own dialog follows), or opens where the person can.
  Future<void> setUpTopBar();

  /// Stops suggesting it on this device.
  Future<void> dismissTopBarSuggestion();
}

/// A platform without any of it: the timer shows in the app alone.
class const NoPomodoroPlatform() implements PomodoroPlatform {
  @override
  Future<void> show(PomodoroNotice notice) async {}

  @override
  Future<void> clear() async {}

  @override
  Stream<PomodoroAction> get actions => const Stream.empty();

  @override
  Stream<void> get phaseEnds => const Stream.empty();

  @override
  Future<bool> takeStoppedOutside() async => false;

  @override
  Future<bool> mayKeepQuiet({bool ask = false}) async => false;

  @override
  bool get canKeepQuiet => false;

  @override
  Future<void> keepQuietWhileStudying({required bool quiet}) async {}

  @override
  Stream<bool> get suggestsTopBar => Stream.value(false);

  @override
  Future<void> setUpTopBar() async {}

  @override
  Future<void> dismissTopBarSuggestion() async {}
}
