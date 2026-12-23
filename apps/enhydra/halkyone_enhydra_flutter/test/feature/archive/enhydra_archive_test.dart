import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/data/enhydra_archive_file.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/data/enhydra_exporter.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/data/enhydra_importer.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/model/enhydra_archive.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/lesson_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// A person's repositories on a Serverpod instance's device, in memory.
class _Person(final UnlockedAccountKeys? _account, final _Rows _rows) {
  late final EnhydraKeys keys = EnhydraKeys(
    _rows.keys,
    SodiumContentCipher(),
    () async => _account,
  );
  late final settings = SettingsRepository.sealed(_rows.settings, keys);
  late final sittings = SittingRepository.sealed(_rows.sittings, keys);
  late final dreams = DreamRepository.sealed(_rows.dreams, keys);
  late final lessons = LessonRepository.sealed(_rows.lessons, keys);

  late final exporter = EnhydraExporter(
    settings: settings,
    sittings: sittings,
    dreams: dreams,
    lessons: lessons,
  );
  late final importer = EnhydraImporter(
    settings: settings,
    sittings: sittings,
    dreams: dreams,
    lessons: lessons,
  );
}

/// An account's rows, as its devices share them.
class _Rows() {
  final keys = MemoryContentKeyGateway();
  final settings = MemorySealedRowGateway();
  final sittings = MemorySealedRowGateway();
  final dreams = MemorySealedRowGateway();
  final lessons = MemorySealedRowGateway();
}

Matcher _refused(ArchiveRefusal reason) => throwsA(
  isA<ArchiveRefused>().having((e) => e.reason, 'reason', reason),
);

/// Everything a person keeps in Enhydra as one file, and back (ADR 0075,
/// D3 to D6): the settings, sittings, dreams and lessons done, each under
/// the ID it had, taken whole or not at all.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  final opened = <_Person>[];

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  tearDown(() {
    for (final person in opened) {
      person.keys.dispose();
    }
    opened.clear();
  });

  Future<_Person> personOf(UnlockedAccountKeys? account, [_Rows? rows]) async {
    final person = _Person(account, rows ?? _Rows());
    opened.add(person);
    await person.keys.refresh();
    return person;
  }

  const settings = EnhydraSettings(timerMinutes: 20, showStreak: false);
  final morning = Sitting(
    practiceId: 'body-scan',
    startedAt: DateTime.utc(2026, 11, 3, 7),
    offsetMinutes: 60,
    plannedSeconds: 600,
    satSeconds: 600,
  );
  final evening = Sitting(
    startedAt: DateTime.utc(2026, 11, 3, 19),
    offsetMinutes: 60,
    plannedSeconds: 1200,
    satSeconds: 300,
  );
  final lighthouse = Dream(
    night: DateTime.utc(2026, 11, 3),
    title: 'The lighthouse',
    text: 'Stairs that went on, and the sea below.',
    marks: const {DreamMark.lucid},
    clarity: 4,
    mood: WakingMood.calm,
    labels: const ['sea'],
    writtenAt: DateTime.utc(2026, 11, 3, 6, 40),
  );
  const lesson = (course: 'basics', item: 'breath-1');
  final lessonAt = DateTime.utc(2026, 11, 2, 18);

  /// Everything of a kind kept on [person].
  Future<void> seed(_Person person) async {
    await person.settings.write(settings);
    await person.sittings.keep(morning);
    await person.sittings.keep(evening);
    await person.dreams.add(lighthouse);
    await person.lessons.markDone(lesson, lessonAt);
  }

  Future<Uint8List> fileOf(_Person person) async =>
      zipEnhydraArchive((await person.exporter.export()).archive);

  group('the file', () {
    test('keeps everything as it was, each record under its ID', () async {
      final person = await personOf(alice);
      await seed(person);

      final exported = await person.exporter.export();
      expect(exported.leftOut, 0);
      final read = readEnhydraArchive(zipEnhydraArchive(exported.archive));

      expect(read.settings, settings);
      expect(read.sittings, unorderedEquals(await person.sittings.all()));
      // by their IDs, so in the order they were kept
      expect(read.sittings.map((s) => s.sitting), [morning, evening]);
      expect(read.dreams, await person.dreams.all());
      expect(read.dreams.single.dream, lighthouse);
      expect(read.lessons, [(lesson: lesson, at: lessonAt)]);
    });

    test('of someone who set nothing has no settings', () async {
      final person = await personOf(alice);
      await person.sittings.keep(morning);

      expect(readEnhydraArchive(await fileOf(person)).settings, isNull);
    });

    test('leaves out what does not open on the device, and says how '
        'many', () async {
      final rows = _Rows();
      await seed(await personOf(alice, rows));
      // their rows on a device whose key opens none of them
      final other = await personOf(bob, rows);

      final exported = await other.exporter.export();

      expect(exported.leftOut, 4, reason: 'two sittings, a dream, a lesson');
      expect(exported.archive.sittings, isEmpty);
      expect(exported.archive.dreams, isEmpty);
      expect(exported.archive.lessons, isEmpty);
      expect(exported.archive.settings, isNull);
    });

    test('of something else is no archive', () {
      expect(
        () => readEnhydraArchive(Uint8List.fromList(utf8.encode('a text'))),
        _refused(ArchiveRefusal.notAnArchive),
      );
      expect(
        () => readEnhydraArchive(
          ZipEncoder().encodeBytes(
            Archive()..add(ArchiveFile.string('notes.txt', 'a text')),
          ),
        ),
        _refused(ArchiveRefusal.notAnArchive),
      );
      expect(
        () => readEnhydraArchive(
          ZipEncoder().encodeBytes(
            Archive()..add(
              ArchiveFile.string(
                'enhydra.json',
                jsonEncode({'format': 'myrmex.all', 'version': 1}),
              ),
            ),
          ),
        ),
        _refused(ArchiveRefusal.notAnArchive),
      );
    });

    test('of a newer version, or with a record of a newer schema or one '
        "that doesn't read, is not read", () async {
      final person = await personOf(alice);
      await seed(person);
      final contents = ZipDecoder().decodeBytes(await fileOf(person));
      final index = jsonDecode(
        utf8.decode(contents.findFile('enhydra.json')!.content),
      ) as Map<String, Object?>;
      Uint8List zipped(Map<String, Object?> index) => ZipEncoder().encodeBytes(
        Archive()..add(ArchiveFile.string('enhydra.json', jsonEncode(index))),
      );
      expect(readEnhydraArchive(zipped(index)).sittings, hasLength(2));

      expect(
        () => readEnhydraArchive(zipped({...index, 'version': 2})),
        _refused(ArchiveRefusal.unreadable),
      );
      final dream =
          (index['dreams']! as List<Object?>).single! as Map<String, Object?>;
      expect(
        () => readEnhydraArchive(
          zipped({
            ...index,
            'dreams': [
              {
                ...dream,
                'payload': {
                  ...dream['payload']! as Map<String, Object?>,
                  'schemaVersion': 99,
                },
              },
            ],
          }),
        ),
        _refused(ArchiveRefusal.unreadable),
      );
      expect(
        () => readEnhydraArchive(
          zipped({
            ...index,
            'sittings': [
              {
                'id': 'a',
                'payload': <String, Object?>{'schemaVersion': 1},
              },
            ],
          }),
        ),
        _refused(ArchiveRefusal.unreadable),
      );
      expect(
        () => readEnhydraArchive(zipped({...index, 'sittings': 'none'})),
        _refused(ArchiveRefusal.unreadable),
      );
    });
  });

  group('the import', () {
    test("writes everything under the IDs it had, into another account's "
        'empty Enhydra', () async {
      final before = await personOf(alice);
      await seed(before);
      final archive = readEnhydraArchive(await fileOf(before));
      final after = await personOf(bob);

      final added = await after.importer.import(archive);

      expect(added, 5, reason: 'the settings, two sittings, a dream, a lesson');
      expect(await after.settings.read(), settings);
      expect(await after.sittings.all(), await before.sittings.all());
      expect(await after.dreams.all(), await before.dreams.all());
      expect(await after.lessons.done(), {lesson});
    });

    test('a second time changes nothing, and what is there stays: a record '
        'changed since, the settings set here, a lesson done here', () async {
      final before = await personOf(alice);
      await seed(before);
      final archive = readEnhydraArchive(await fileOf(before));
      final after = await personOf(bob);
      await after.importer.import(archive);

      final dream = (await after.dreams.all()).single;
      final rewritten = Dream(
        night: lighthouse.night,
        text: 'Only the sea.',
        writtenAt: lighthouse.writtenAt,
      );
      await after.dreams.update(dream.id, rewritten);
      const mine = EnhydraSettings(timerMinutes: 5);
      await after.settings.write(mine);

      expect(await after.importer.import(archive), 0);

      expect((await after.dreams.all()).single.dream, rewritten);
      expect(await after.settings.read(), mine);
      expect(await after.sittings.all(), hasLength(2));
      expect(
        (await after.exporter.export()).archive.lessons,
        [(lesson: lesson, at: lessonAt)],
      );
    });

    test('adds what the account lacks beside what it has', () async {
      final before = await personOf(alice);
      await seed(before);
      final archive = readEnhydraArchive(await fileOf(before));
      final after = await personOf(bob);
      await after.sittings.keep(
        Sitting(
          startedAt: DateTime.utc(2026, 12),
          offsetMinutes: 0,
          plannedSeconds: 60,
          satSeconds: 60,
        ),
      );

      expect(await after.importer.import(archive), 5);

      expect(await after.sittings.all(), hasLength(3));
    });
  });
}
