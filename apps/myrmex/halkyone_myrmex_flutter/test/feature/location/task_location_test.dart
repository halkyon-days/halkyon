import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:test/test.dart';

/// A task's locations (ADR 0033, D32).
void main() {
  const edeka = TaskLocation(
    name: 'EDEKA',
    lat: 47.55,
    lon: 9.70,
    address: 'Ludwig-Kick-Straße 1, Aeschach, Lindau',
    osmType: 'W',
    osmId: 42,
    trigger: LocationTrigger.arrive,
  );
  const lidl = TaskLocation(name: 'Lidl', lat: 47.56, lon: 9.71);

  group('in the sealed payload', () {
    test('every field comes back, a location without a reminder too', () {
      const task = TaskContent(
        title: 'Shop',
        projectId: 'p',
        locations: [edeka, lidl],
      );
      expect(decodeTask(encodeTask(task)), task);
    });

    test('its schema stays 1', () {
      const task = TaskContent(
        title: 'Shop',
        projectId: 'p',
        locations: [edeka],
      );
      expect(decodeTask(encodeTask(task))!.unknown, isEmpty);
      expect(taskSchemaVersion, 1);
    });

    test('other fields changing keep them', () {
      const task = TaskContent(
        title: 'Shop',
        projectId: 'p',
        locations: [edeka],
      );
      expect(task.copyWith(title: 'B').locations, [edeka]);
      expect(task.copyWith(locations: const []).locations, isEmpty);
    });
  });

  group('recent locations', () {
    test('each place once, reminding of nothing, the first first', () {
      expect(
        recentLocations([edeka, lidl, edeka.reminding(LocationTrigger.leave)]),
        [edeka.reminding(LocationTrigger.none), lidl],
      );
    });

    test('no more than the limit', () {
      expect(recentLocations([edeka, lidl], limit: 1), hasLength(1));
    });

    test('two of a name at different places stay two', () {
      const other = TaskLocation(name: 'EDEKA', lat: 47.60, lon: 9.65);
      expect(recentLocations([edeka, other]), hasLength(2));
    });
  });

  test('adding a place again replaces it', () {
    expect(
      withLocation(const [
        edeka,
        lidl,
      ], edeka.reminding(LocationTrigger.leave)),
      [lidl, edeka.reminding(LocationTrigger.leave)],
    );
  });

  test("a task's row names the first and how many more", () {
    expect(locationsText(const []), isNull);
    expect(locationsText(const [lidl]), 'Lidl');
    expect(locationsText(const [edeka, lidl]), 'EDEKA +1');
  });
}
