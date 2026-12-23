import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';

/// The Pomodoro timer on Android, through the app's own `PomodoroService`
/// (Kotlin, `android/app/src/main/kotlin/`): an ongoing notification with
/// its buttons, on Android 16 a Live Update, an exact alarm at the phase's
/// end, and Do Not Disturb while focusing and while studying.
class AndroidPomodoroPlatform() implements PomodoroPlatform {
  static const _channel = MethodChannel('one.halky.halkyon/pomodoro');
  static const _buttons = EventChannel('one.halky.halkyon/pomodoro/buttons');

  @override
  Future<void> show(PomodoroNotice notice) =>
      _channel.invokeMethod<void>('show', jsonEncode(noticeJson(notice)));

  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');

  late final Stream<String> _events = _buttons
      .receiveBroadcastStream()
      .cast<String>()
      .asBroadcastStream();

  @override
  late final Stream<PomodoroAction> actions = _events
      .where(PomodoroAction.values.asNameMap().containsKey)
      .map(PomodoroAction.values.byName);

  @override
  late final Stream<void> phaseEnds = _events.where(
    (event) => event == 'phaseEnded',
  );

  @override
  Future<bool> takeStoppedOutside() async =>
      await _channel.invokeMethod<bool>('takeStoppedOutside') ?? false;

  // Android's notification shows the timer; there is no top bar to set up.
  @override
  Stream<bool> get suggestsTopBar => Stream.value(false);

  @override
  Future<void> setUpTopBar() async {}

  @override
  Future<void> dismissTopBarSuggestion() async {}

  @override
  Future<bool> mayKeepQuiet({bool ask = false}) async =>
      await _channel.invokeMethod<bool>('mayKeepQuiet', ask) ?? false;

  @override
  bool get canKeepQuiet => true;

  @override
  Future<void> keepQuietWhileStudying({required bool quiet}) =>
      _channel.invokeMethod<void>('keepQuietWhileStudying', quiet);
}

/// [notice] as the service reads it: times in milliseconds, since 1970 for
/// a moment.
Map<String, Object?> noticeJson(PomodoroNotice notice) => {
  'title': notice.title,
  'text': notice.text,
  'phase': notice.phase.name,
  'endsAt': notice.endsAt?.millisecondsSinceEpoch,
  'leftMs': notice.left.inMilliseconds,
  'cycle': [
    for (final (:phase, :length) in notice.cycle)
      {'phase': phase.name, 'lengthMs': length.inMilliseconds},
  ],
  'index': notice.indexInCycle,
  'elapsedMs': notice.elapsedInCycle.inMilliseconds,
  'alertTitle': notice.alertTitle,
  'alertText': notice.alertText,
  'actions': {
    for (final MapEntry(:key, :value) in notice.actions.entries)
      key.name: value,
  },
  'quiet': notice.quiet,
  'timerName': notice.timerName,
  'alertsName': notice.alertsName,
};
