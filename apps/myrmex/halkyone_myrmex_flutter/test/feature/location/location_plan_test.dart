import 'package:halkyone_myrmex_flutter/src/feature/location/model/location_plan.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:test/test.dart';

/// Which places the device watches (ADR 0033, D32).
void main() {
  const arrive = TaskLocation(
    name: 'EDEKA',
    lat: 47.55,
    lon: 9.70,
    trigger: LocationTrigger.arrive,
  );
  const leave = TaskLocation(
    name: 'Flat',
    lat: 47.54,
    lon: 9.69,
    trigger: LocationTrigger.leave,
  );
  const quiet = TaskLocation(name: 'Lidl', lat: 47.56, lon: 9.71);

  StoredTask task(
    String id, {
    List<TaskLocation> locations = const [arrive],
    DateTime? completedAt,
    String title = 'Shop',
    TaskDate? date,
  }) => StoredTask(
    id,
    TaskContent(
      title: title,
      projectId: 'p',
      locations: locations,
      completedAt: completedAt,
      date: date,
    ),
  );

  test('a place reminding, and none of those that do not', () {
    final plan = planLocationWatches([
      task('a', locations: const [quiet, arrive, leave]),
    ]);
    expect(plan.map((watch) => watch.name), ['EDEKA', 'Flat']);
    expect(plan.first.arrive, isTrue);
    expect(plan.last.arrive, isFalse);
  });

  test('nothing of a task done, or one that does not open', () {
    expect(
      planLocationWatches([
        task('a', completedAt: DateTime(2026)),
        const StoredTask('b', null),
      ]),
      isEmpty,
    );
  });

  test("a task's alternatives share its task", () {
    final plan = planLocationWatches([
      task('a', locations: const [arrive, leave]),
    ]);
    expect(plan.map((watch) => watch.taskId).toSet(), {'a'});
    expect(plan.map((watch) => watch.id).toSet(), hasLength(2));
  });

  test('an ID the same on every plan', () {
    expect(
      planLocationWatches([task('a')]).single.id,
      planLocationWatches([task('a')]).single.id,
    );
  });

  test('a place reminds from the day the task is for on, or any day '
      'without one', () {
    expect(
      planLocationWatches([
        task('a', date: const TaskDate(Day(2026, 11, 8), time: 9 * 60)),
      ]).single.from,
      const Day(2026, 11, 8),
    );
    expect(planLocationWatches([task('a')]).single.from, isNull);
    expect(
      planLocationWatches([
        task('a', date: const TaskDate(Day(2026, 11, 8))),
      ]).single.toJson()['from'],
      '2026-11-08',
    );
    expect(
      planLocationWatches([task('a')]).single.toJson(),
      isNot(contains('from')),
    );
  });

  test('a changed task reminds anew: its stamp changes with what it is', () {
    final stamp = planLocationWatches([task('a')]).single.stamp;
    expect(planLocationWatches([task('a')]).single.stamp, stamp);
    expect(
      planLocationWatches([task('a', title: 'Shop more')]).single.stamp,
      isNot(stamp),
    );
    expect(
      planLocationWatches([
        task('a', date: const TaskDate(Day(2026, 11, 6))),
      ]).single.stamp,
      isNot(stamp),
    );
    expect(
      planLocationWatches([
        task('a', locations: const [arrive, quiet]),
      ]).single.stamp,
      isNot(stamp),
    );
  });
}
