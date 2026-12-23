import 'dart:async';

import 'package:halkyone_taygete_flutter/src/feature/movement/data/movement_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The phone's side of Moving more as a test wants it (ADR 0037): whether
/// it counts steps, each configuration the job got, and suggestions tapped
/// by [tap].
class FakeMovementPlatform({var bool counts = true})
    implements MovementPlatform {
  final configured = <Map<String, Object?>?>[];
  final _openings = StreamController<Activity>.broadcast();

  /// A suggestion of [activity] tapped.
  void tap(Activity activity) => _openings.add(activity);

  @override
  Future<bool> available() async => counts;

  @override
  Future<void> configure(Map<String, Object?>? config) async =>
      configured.add(config);

  @override
  Stream<Activity> openings() => _openings.stream;
}
