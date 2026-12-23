// Tags and settings synced over the network, against a separately started
// server (ADR 0001, rule 9). Every device is its own client and local database
// with the app's real gateways and repositories on top, and syncs only when a
// test says so.
//
// Needs `serverpod start` running; tool/check.sh skips these tests. Run them in
// this package with `flutter test -t requires-server`. Each run makes one new
// person on the development database (`signInNewPerson`).
@Tags(['requires-server'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';

import 'support/sync_devices.dart';

void main() {
  late AuthSuccess alice;
  late Directory folder;
  final devices = <SyncDevice>[];

  setUpAll(() async {
    alice = await signInNewPerson();
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('tag_sync_');
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
    devices.clear();
    await folder.delete(recursive: true);
  });

  /// A device of Alice's.
  Future<SyncDevice> device(String name) async {
    final device = await SyncDevice.open(
      alice,
      File('${folder.path}/$name.sqlite'),
      space: alice.authUserId,
    );
    devices.add(device);
    return device;
  }

  final empty = CardContent(
    front: RichContent.empty(),
    back: RichContent.empty(),
  );

  test('a tag made on two devices offline ends up as one, on the cards of '
      'both, and the other is blank on the server', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final neko = await phone.cards.create(studyset, empty);
    final inu = await phone.cards.create(studyset, empty);
    await phone.sync();
    await laptop.sync();

    // Both offline: each makes the tag and gives it a card.
    final onPhone = await phone.tags.create('noun');
    await phone.tags.setTagsOf(neko, {onPhone});
    final onLaptop = await laptop.tags.create('Noun');
    await laptop.tags.setTagsOf(inu, {onLaptop});
    await phone.sync();
    await laptop.sync();
    // Reading folds; the next sync carries that.
    await laptop.tags.read();
    await laptop.sync();
    await phone.sync();

    final kept = [onPhone, onLaptop]..sort();
    for (final device in [phone, laptop]) {
      final tagging = await device.tags.read();
      expect(tagging.all.map((tag) => tag.id), [kept.first]);
      expect(tagging.cardsWith(kept.first), {neko, inu});
    }
    // SELECT "payload" FROM "tag" WHERE "id" = $1
    final rows = await queryServer(
      'SELECT "payload" FROM "tag" WHERE "id" = @id:uuid',
      {'id': kept.last},
    );
    expect(rows.single.single, isEmpty);
  });

  test("a deleted card's tags leave the other devices too", () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final neko = await phone.cards.create(studyset, empty);
    // A name of its own: the person's tags from the tests before sync too.
    final animal = await phone.tags.create('animal');
    await phone.tags.setTagsOf(neko, {animal});
    await phone.sync();
    await laptop.sync();
    expect((await laptop.tags.read()).cardsWith(animal), {neko});

    await phone.cards.delete((await phone.card(studyset, neko))!);
    await phone.sync();
    await laptop.sync();

    expect((await laptop.tags.read()).cardsWith(animal), isEmpty);
  });

  test('a tag taken off cards, one at a time and many at once, leaves the '
      'other devices too', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final neko = await phone.cards.create(studyset, empty);
    final inu = await phone.cards.create(studyset, empty);
    final tori = await phone.cards.create(studyset, empty);
    // A name of its own: the person's tags from the tests before sync too.
    final pet = await phone.tags.create('pet');
    await phone.tags.addTags({
      for (final card in [neko, inu, tori]) card: {pet},
    });
    await phone.sync();
    await laptop.sync();
    expect((await laptop.tags.read()).cardsWith(pet), {neko, inu, tori});

    await phone.tags.setTagsOf(neko, {});
    await phone.tags.removeTags({inu, tori}, {pet});
    await phone.sync();
    await laptop.sync();

    expect((await laptop.tags.read()).cardsWith(pet), isEmpty);
  });

  test('settings made on two devices offline end up as one row holding '
      'both', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    const verb = (id: 'tag-verb', name: 'verb');
    const noun = (id: 'tag-noun', name: 'noun');

    await phone.settings.update((s) => s.withStudyTags('japanese', [verb]));
    await laptop.settings.update((s) => s.withStudyTags('german', [noun]));
    await phone.sync();
    await laptop.sync();
    await laptop.settings.read();
    await laptop.sync();
    await phone.sync();

    for (final device in [phone, laptop]) {
      expect(
        await device.settings.read(),
        const PersonSettings(
          studyTags: {
            'japanese': [verb],
            'german': [noun],
          },
        ),
      );
    }
  });

  test('rest days chosen on two devices offline both count, and the goal '
      'set on one comes to the other', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');

    await phone.settings.update(
      (s) => s.copyWith(
        restDays: {DateTime(2026, 10, 5)},
        goal: const StudyGoal(period: GoalPeriod.day, target: 30),
      ),
    );
    await laptop.settings.update(
      (s) => s.copyWith(restDays: {DateTime(2026, 10, 6)}),
    );
    await phone.sync();
    await laptop.sync();
    await laptop.settings.read();
    await laptop.sync();
    await phone.sync();

    for (final device in [phone, laptop]) {
      final settings = await device.settings.read();
      expect(settings.restDays, {DateTime(2026, 10, 5), DateTime(2026, 10, 6)});
      expect(settings.goal?.target, 30);
    }
  });
}
