import 'package:halkyone_taygete_flutter/src/feature/archive/model/taygete_archive.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';

/// Reads an archive of everything back into the person's Taygete (ADR 0075,
/// D4).
class TaygeteImporter({
  required final ProfileRepository profile,
  required final WorkoutRepository workouts,
  required final DayRepository days,
  required final WeightRepository weights,
  required final PlanRepository plans,
  required final RouteRepository routes,
  required final PlaceRepository places,
  required final StrengthPlanRepository strengthPlans,
}) {
  /// Keeps what [archive] holds and the account lacks, and returns how many
  /// records that were: each under the ID it had, the profile where none
  /// is written, a day and a night where none of its date is kept. What is
  /// there stays as it is, so a second import adds nothing. What a workout
  /// names comes first (a place, a route, a plan), the workouts last.
  /// Throws `KeysMissing` where this device can't seal.
  Future<int> import(TaygeteArchive archive) async {
    var added = 0;
    // Keeps those of [records] whose ID isn't among [there].
    Future<void> lacking<T>(
      List<Archived<T>> records,
      Iterable<String> there,
      Future<void> Function(String id, T content) restore,
    ) async {
      final ids = there.toSet();
      for (final (:id, :content) in records) {
        if (ids.add(id)) {
          await restore(id, content);
          added++;
        }
      }
    }

    if (archive.profile case final written?
        when await profile.read() == const ProfileContent()) {
      await profile.save(written);
      added++;
    }
    await lacking(
      archive.places,
      (await places.all()).map((p) => p.id),
      places.restore,
    );
    await lacking(
      archive.routes,
      (await routes.all()).map((r) => r.id),
      routes.restore,
    );
    await lacking(
      archive.plans,
      (await plans.all()).map((p) => p.id),
      plans.restore,
    );
    await lacking(
      archive.strengthPlans,
      (await strengthPlans.all()).map((p) => p.id),
      strengthPlans.restore,
    );
    await lacking(
      archive.weights,
      (await weights.all()).map((w) => w.id),
      weights.restore,
    );
    for (final (:day, :heart) in archive.days) {
      if (await days.restoreDay(day, heart)) {
        added++;
      }
    }
    for (final night in archive.nights) {
      if (await days.restoreNight(night)) {
        added++;
      }
    }
    final kept = {for (final workout in await workouts.all()) workout.id};
    for (final (:id, :content, :series) in archive.workouts) {
      if (kept.add(id)) {
        await workouts.restore(id, content, series);
        added++;
      }
    }
    return added;
  }
}
