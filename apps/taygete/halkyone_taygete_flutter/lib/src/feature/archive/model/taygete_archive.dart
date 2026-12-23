import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// A record of an archive: the ID it had, and what it holds.
typedef Archived<T> = ({String id, T content});

/// A workout of an archive with its series.
typedef ArchivedWorkout = ({
  String id,
  WorkoutContent content,
  List<SeriesChunk> series,
});

/// Everything a person keeps in Taygete, as an export holds it (ADR 0075,
/// D3): the profile where they wrote one, the workouts with their series,
/// the days with their heart rate and the nights, which a device names by
/// their dates, and the weights, plans, routes, places and strength plans
/// under their IDs.
typedef TaygeteArchive = ({
  ProfileContent? profile,
  List<ArchivedWorkout> workouts,
  List<({DayContent day, List<HeartRun> heart})> days,
  List<NightContent> nights,
  List<Archived<WeightContent>> weights,
  List<Archived<PlanContent>> plans,
  List<Archived<RouteContent>> routes,
  List<Archived<PlaceContent>> places,
  List<Archived<StrengthPlanContent>> strengthPlans,
});

/// Why an archive isn't read.
enum ArchiveRefusal() {
  /// It is no archive of Taygete's: not a zip, or none of everything kept
  /// here.
  notAnArchive,

  /// A newer Taygete made it, or it is damaged: something in it doesn't
  /// read here, so none of it is taken (ADR 0075, D5).
  unreadable,

  /// A file it names (a workout's series, a day's heart rate) is missing
  /// from it.
  fileMissing,
}

/// An archive not read, for [reason].
final class const ArchiveRefused(final ArchiveRefusal reason)
    implements Exception {
  @override
  String toString() => 'ArchiveRefused(${reason.name})';
}
