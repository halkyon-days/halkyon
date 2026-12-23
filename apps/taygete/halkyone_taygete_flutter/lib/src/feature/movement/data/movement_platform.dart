import 'package:flutter/services.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The phone's side of reminders to move and suggested workouts (ADR 0037):
/// whether it counts steps, the job configured or stopped, and the
/// suggestions tapped.
abstract interface class MovementPlatform() {
  /// Whether the phone has a step counter.
  Future<bool> available();

  /// Runs the job with [config] (`settings`, `texts`), or stops it where it
  /// is null or turns both off.
  Future<void> configure(Map<String, Object?>? config);

  /// The activity of each suggestion tapped, one that opened the app
  /// included.
  Stream<Activity> openings();
}

/// [MovementPlatform] on Android's `MovementWorker`.
class AndroidMovementPlatform() implements MovementPlatform {
  static const _channel = MethodChannel('one.halky.taygete/movement');
  static const _opened = EventChannel('one.halky.taygete/movement/opened');

  @override
  Future<bool> available() async =>
      await _channel.invokeMethod<bool>('available') ?? false;

  @override
  Future<void> configure(Map<String, Object?>? config) =>
      _channel.invokeMethod<void>('configure', config);

  @override
  Stream<Activity> openings() => _opened.receiveBroadcastStream().expand(
    (name) => [?Activity.values.asNameMap()[name]],
  );
}
