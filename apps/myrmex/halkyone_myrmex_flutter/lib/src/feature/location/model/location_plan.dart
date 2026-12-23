import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/model/reminder_plan.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// A place the device is to watch for the task [taskId] (ADR 0033, D32): on
/// [arrive] or leaving it, it shows [title], once a day, from the day [from]
/// on (any day without one). [id] is the same on every plan; [stamp] changes
/// with the task, so a task that has reminded does again once it changes.
final class const LocationWatch({
  required final int id,
  required final String taskId,
  required final int stamp,
  required final String title,
  required final String name,
  required final double lat,
  required final double lon,
  required final bool arrive,

  /// The task's day: the first it reminds on. Null for a task without one.
  final Day? from,

  /// What its notification says below [title], in the app's language.
  final String body = '',
}) with Equatable {
  /// This watch, its notification saying [body].
  LocationWatch saying(String body) => LocationWatch(
    id: id,
    taskId: taskId,
    stamp: stamp,
    title: title,
    name: name,
    lat: lat,
    lon: lon,
    arrive: arrive,
    from: from,
    body: body,
  );

  /// As the device's half keeps it.
  Map<String, Object> toJson() => {
    'id': id,
    'taskId': taskId,
    'stamp': stamp,
    'title': title,
    'name': name,
    'lat': lat,
    'lon': lon,
    'arrive': arrive,
    'from': ?from?.toString(),
    'body': body,
  };

  @override
  List<Object?> get props => [
    id,
    taskId,
    stamp,
    title,
    name,
    lat,
    lon,
    arrive,
    from,
    body,
  ];
}

/// The places to watch: every location with a reminder of each open task,
/// from the task's day on (ADR 0033, D32's amendment of 7 Nov 2026).
List<LocationWatch> planLocationWatches(List<StoredTask> tasks) => [
  for (final StoredTask(:id, :content) in tasks)
    if (content case TaskContent(completed: false, :final locations))
      for (final location in locations)
        if (location.trigger != LocationTrigger.none)
          LocationWatch(
            id: reminderId(
              id,
              'place ${location.key} ${location.trigger.name}',
            ),
            taskId: id,
            stamp: reminderId(id, _stampOf(content)),
            title: content.title,
            name: location.name,
            lat: location.lat,
            lon: location.lon,
            arrive: location.trigger == LocationTrigger.arrive,
            from: content.date?.day,
          ),
];

String _stampOf(TaskContent content) => [
  content.title,
  content.date?.day,
  for (final at in content.locations) '${at.key} ${at.trigger.name}',
].join('/');
