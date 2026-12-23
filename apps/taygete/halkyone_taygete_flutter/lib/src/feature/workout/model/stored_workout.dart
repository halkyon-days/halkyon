import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// A workout as the person's devices keep it: its id and what it is, or
/// [content] null where it doesn't open here (sealed under a key this device
/// lacks, changed, or moved by the instance): shown as locked, never half.
final class const StoredWorkout(
  final String id,
  final WorkoutContent? content,
) with Equatable {
  @override
  List<Object?> get props => [id, content];
}
