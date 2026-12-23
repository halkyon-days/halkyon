import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:latlong2/latlong.dart';

/// How many of the newest workouts are looked into for a track.
const _looked = 5;

/// Where the newest of the person's workouts with a track started, at its
/// first fix (ADR 0030, D63): where a new route's map opens when the phone
/// can't say where it is; null where none of the newest has a track.
Future<LatLng?> lastWorkoutStart(WorkoutRepository workouts) async {
  final newest = [
    for (final stored in await workouts.all())
      if (stored.content case final content?) (stored.id, content.startedAt),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  for (final (id, _) in newest.take(_looked)) {
    for (final chunk in await workouts.series(id)) {
      if (chunk.kind != SeriesKind.position) {
        continue;
      }
      final lats = chunk.columns['lat'] ?? const [];
      final lons = chunk.columns['lon'] ?? const [];
      for (var i = 0; i < lats.length && i < lons.length; i++) {
        if ((lats[i], lons[i]) case (final lat?, final lon?)) {
          return LatLng(lat / 1e7, lon / 1e7);
        }
      }
    }
  }
  return null;
}
