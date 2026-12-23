import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations_de.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/announce_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/announce_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The announcements' words as the recorder takes them (ADR 0030, D49).
void main() {
  test('every km on foot, every 5 km by bike, never on a rower', () {
    expect(announceEvery(Activity.running), 1000);
    expect(announceEvery(Activity.walking), 1000);
    expect(announceEvery(Activity.hiking), 1000);
    expect(announceEvery(Activity.cycling), 5000);
    expect(announceEvery(Activity.indoorRowing), isNull);
    expect(announceEvery(Activity.other), isNull);
  });

  test("a run's words: its distances, the parts of a time, pace", () {
    final words = recorderAnnouncementsOf(
      AppLocalizationsEn(),
      'en',
      Activity.running,
    )!;
    expect(words['every'], 1000);
    expect(words['locale'], 'en');
    final distances = words['distances']! as List<Object?>;
    expect(distances.first, '1 kilometre');
    expect(distances[1], '2 kilometres');
    expect(distances, hasLength(100));
    expect((words['hours']! as List<Object?>)[1], '1 hour');
    expect((words['minutes']! as List<Object?>)[5], '5 minutes');
    expect((words['seconds']! as List<Object?>)[1], '1 second');
    expect(words['minutes'], hasLength(60));
    expect(words['time'], 'Time {time}');
    expect(words['pace'], 'Pace {pace} a kilometre');
    expect(words, isNot(contains('speed')));
    expect(words['heartRate'], 'Heart rate {bpm}');
  });

  test("a ride's: every 5 km, speed rather than pace, in German", () {
    final words = recorderAnnouncementsOf(
      AppLocalizationsDe(),
      'de',
      Activity.cycling,
    )!;
    expect(words['every'], 5000);
    final distances = words['distances']! as List<Object?>;
    expect(distances.first, '5 Kilometer');
    expect(distances[1], '10 Kilometer');
    expect(words['speed'], 'Tempo {speed} Kilometer pro Stunde');
    expect(words, isNot(contains('pace')));
  });

  test('none for a row', () {
    expect(
      recorderAnnouncementsOf(
        AppLocalizationsEn(),
        'en',
        Activity.indoorRowing,
      ),
      isNull,
    );
  });

  group('the activities announced are remembered', () {
    late Directory folder;

    setUp(() => folder = Directory.systemTemp.createTempSync('announce'));
    tearDown(() => folder.deleteSync(recursive: true));

    test('none at first, then as saved', () {
      final store = AnnounceStore(File('${folder.path}/announce.json'));
      expect(store.read(), isEmpty);
      store.save({Activity.running, Activity.cycling});
      expect(
        AnnounceStore(File('${folder.path}/announce.json')).read(),
        {Activity.running, Activity.cycling},
      );
    });

    test('a file it cannot read is none, an unknown activity left out', () {
      final file = File('${folder.path}/announce.json')
        ..writeAsStringSync('{"activities": ["running", "flying"]}');
      expect(AnnounceStore(file).read(), {Activity.running});
      file.writeAsStringSync('not json');
      expect(AnnounceStore(file).read(), isEmpty);
    });
  });
}
