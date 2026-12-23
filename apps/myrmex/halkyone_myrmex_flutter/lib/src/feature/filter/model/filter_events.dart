import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/filter_query.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// Whether [query] takes [entry], an event of a calendar linked to a
/// project, on [day] (ADR 0033, D39): read as a task of its project on that
/// day, without a priority or labels, it answers, and only because of its
/// day: the same task without a date, or a century later, doesn't. A
/// filter of a project alone, or of tasks without a date, takes no events:
/// a calendar's are endless.
bool filterTakesEvent(
  FilterQuery query,
  FeedEvent entry,
  Day day,
  FilterWorld world,
) {
  OpenTask on(Day? day) => (
    id: 'event:${entry.event.uid}',
    content: TaskContent(
      title: entry.event.title,
      projectId: entry.projectId,
      date: switch (day) {
        final day? => TaskDate(day),
        null => null,
      },
    ),
  );
  return query.matches(on(day), world) &&
      !query.matches(on(null), world) &&
      !query.matches(on(day.plus(36500)), world);
}

/// The events of [days], a list a day from [first] on, that [query] takes,
/// each with its day.
List<(FeedEvent, Day)> eventsOfFilter(
  FilterQuery query,
  List<List<FeedEvent>> days,
  Day first,
  FilterWorld world,
) => [
  for (final (index, events) in days.indexed)
    for (final event in events)
      if (filterTakesEvent(query, event, first.plus(index), world))
        (event, first.plus(index)),
];
