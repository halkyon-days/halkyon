import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';

/// Today's practice at [now] (ADR 0082, D6): the scenarios due, earliest
/// first, whatever their number, then new ones in tree order, at most each
/// studyset's new scenarios a day, the studied one's holding for its topics
/// together, as [studyQueue] takes cards. [groups] holds each studied
/// studyset's scenarios in tree order, the studied one first, and [options]
/// their study options in the same order (none: the 2 every studyset starts
/// with); a scenario practised or started today counts against the day, and
/// those [done] in this session come no more.
List<String> practiceQueue({
  required List<List<String>> groups,
  required List<StudysetStudyOptions?> options,
  required Map<String, CardSchedule> schedules,
  required DateTime now,
  Set<String> done = const {},
}) => studyQueue(
  groups: groups,
  schedules: schedules,
  now: now,
  startOfToday: startOfLocalDay(now),
  options: [
    for (final each in options)
      StudysetStudyOptions(
        newPerDay:
            each?.newScenariosPerDay ??
            StudysetStudyOptions.defaultNewScenariosPerDay,
      ),
  ],
  setAside: done,
);
