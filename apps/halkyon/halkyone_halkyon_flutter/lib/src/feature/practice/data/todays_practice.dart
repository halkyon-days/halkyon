import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/model/practice_queue.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// Today's practice (ADR 0082, D6), as the Practice tab and Home read it:
/// over a studyset with its topics, from the person's practice, studysets
/// and reviews as they stand.
class TodaysPractice(
  final PracticeRepository _practice,
  final StudysetRepository _studysets,
  final ReviewRepository _reviews,
) {
  /// Fires after every change today's practice may follow: of the
  /// practice, the reviews or the studysets.
  Stream<void> get changes => Stream.multi((listener) {
    final subscriptions = [
      _practice.changes.listen(listener.add),
      _reviews.changes.listen(listener.add),
      _studysets.watchAll().listen((_) => listener.add(null)),
    ];
    listener.onCancel = () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    };
  });

  /// Today's practice over [studysetId] and its topics, in the order it
  /// comes, without those [done] in the session; [all] the studysets where
  /// they are read already.
  Future<List<PracticeScenario>> of(
    String studysetId, {
    Set<String> done = const {},
    List<Studyset>? all,
  }) async {
    final studysets = all ?? await _studysets.all();
    final byId = {for (final studyset in studysets) studyset.id: studyset};
    final studied = studiedIn(studysetId, studysets);
    final groups = [for (final id in studied) await _practice.scenariosOf(id)];
    final scenarios = {
      for (final group in groups)
        for (final scenario in group) scenario.id: scenario,
    };
    if (scenarios.isEmpty) {
      return const [];
    }
    final queue = practiceQueue(
      groups: [
        for (final group in groups) [for (final scenario in group) scenario.id],
      ],
      options: [for (final id in studied) byId[id]?.content.studyOptions],
      schedules: await _reviews.schedulesOf([
        ...scenarios.keys,
      ], mode: StudyMode.practice),
      now: clock.now(),
      done: done,
    );
    return [for (final id in queue) ?scenarios[id]];
  }

  /// The top-level studysets with practice left today, in the library's
  /// tree order, each with how many scenarios.
  Future<List<({Studyset studyset, int count})>> byTopLevel() async {
    final all = await _studysets.all();
    final counts = await _practice.scenarioCountsByStudyset();
    return [
      for (final top in topLevel(all))
        if (!top.isArchived && subtreeOf(top.id, all).any(counts.containsKey))
          if ((await of(top.id, all: all)).length case final count
              when count > 0)
            (studyset: top, count: count),
    ];
  }
}
