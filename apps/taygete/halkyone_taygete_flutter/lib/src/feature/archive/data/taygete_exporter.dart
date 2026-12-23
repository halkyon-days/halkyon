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

/// Writes everything a person keeps in Taygete out as an archive (ADR 0075,
/// D3): a backup, and the way from one instance to another (D1).
class TaygeteExporter({
  required final ProfileRepository profile,
  required final WorkoutRepository workouts,
  required final DayRepository days,
  required final WeightRepository weights,
  required final PlanRepository plans,
  required final RouteRepository routes,
  required final PlaceRepository places,
  required final StrengthPlanRepository strengthPlans,
}) {
  /// Everything that opens on this device, each kind by its records' IDs or
  /// dates, and how many records were left out as they don't open here
  /// (D6). A profile nothing was written in is none.
  Future<({TaygeteArchive archive, int leftOut})> export() async {
    var leftOut = 0;
    // Those of [stored] that open here, by their IDs; the others counted.
    List<Archived<T>> opened<S, T>(
      Iterable<S> stored,
      String Function(S) idOf,
      T? Function(S) contentOf,
    ) {
      final kept = <Archived<T>>[];
      for (final each in stored) {
        if (contentOf(each) case final content?) {
          kept.add((id: idOf(each), content: content));
        } else {
          leftOut++;
        }
      }
      return kept..sort((a, b) => a.id.compareTo(b.id));
    }

    final written = await profile.read();
    final dates = (await days.all())..sort((a, b) => a.date.compareTo(b.date));
    final archive = (
      profile: written == const ProfileContent() ? null : written,
      workouts: [
        for (final (:id, :content) in opened(
          await workouts.all(),
          (w) => w.id,
          (w) => w.content,
        ))
          (id: id, content: content, series: await workouts.series(id)),
      ],
      days: [
        for (final stored in dates)
          if (stored.day case final day?)
            (day: day, heart: await days.heart(stored.date)),
      ],
      nights: [for (final stored in dates) ?stored.night],
      weights: opened(await weights.all(), (w) => w.id, (w) => w.content),
      plans: opened(await plans.all(), (p) => p.id, (p) => p.content),
      routes: opened(await routes.all(), (r) => r.id, (r) => r.content),
      places: opened(await places.all(), (p) => p.id, (p) => p.content),
      strengthPlans: opened(
        await strengthPlans.all(),
        (p) => p.id,
        (p) => p.content,
      ),
    );
    return (archive: archive, leftOut: leftOut);
  }
}
