// Cards synced over the network, against a separately started server (ADR
// 0001, rule 9), their revisions merged per field (ADR 0003, amended).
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
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';

import 'support/sync_devices.dart';

RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

CardContent card(String front, String back) =>
    CardContent(front: text(front), back: text(back));

void main() {
  late AuthSuccess person;
  late Directory folder;
  final devices = <SyncDevice>[];

  setUpAll(() async {
    person = await signInNewPerson();
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('card_sync_');
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
    devices.clear();
    await folder.delete(recursive: true);
  });

  Future<SyncDevice> device(String name) async {
    final device = await SyncDevice.open(
      person,
      File('${folder.path}/$name.sqlite'),
      space: person.authUserId,
    );
    devices.add(device);
    return device;
  }

  /// A studyset with one card, made on [phone] and synced to [laptop];
  /// returns their ids.
  Future<(String, String)> shared(SyncDevice phone, SyncDevice laptop) async {
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final created = await phone.cards.create(studyset, card('猫', 'cat'));
    await phone.sync();
    await laptop.sync();
    return (studyset, created);
  }

  /// Syncs both devices so each has the other's changes.
  Future<void> syncBoth(SyncDevice phone, SyncDevice laptop) async {
    await phone.sync();
    await laptop.sync();
    await phone.sync();
  }

  test('edits of different sides on two devices both survive', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id) = await shared(phone, laptop);

    await phone.cards.save(
      (await phone.card(studyset, id))!,
      card('ねこ', 'cat'),
    );
    await laptop.cards.save(
      (await laptop.card(studyset, id))!,
      card('猫', 'a cat'),
    );
    await syncBoth(phone, laptop);

    for (final device in [phone, laptop]) {
      final merged = (await device.card(studyset, id))!;
      expect(merged.content, card('ねこ', 'a cat'));
      expect(merged.hasConflict, isFalse);
    }
  });

  test('the same side changed differently is a conflict on both devices; '
      'resolving it on one resolves it everywhere', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id) = await shared(phone, laptop);

    await phone.cards.save(
      (await phone.card(studyset, id))!,
      card('猫', 'a cat'),
    );
    await laptop.cards.save(
      (await laptop.card(studyset, id))!,
      card('猫', 'the cat'),
    );
    await syncBoth(phone, laptop);
    for (final device in [phone, laptop]) {
      expect((await device.card(studyset, id))!.conflicts.keys, [
        CardField.back,
      ]);
    }

    await phone.cards.save(
      (await phone.card(studyset, id))!,
      card('猫', 'a cat'),
    );
    await syncBoth(phone, laptop);

    final resolved = (await laptop.card(studyset, id))!;
    expect(resolved.hasConflict, isFalse);
    expect(resolved.content.back, text('a cat'));
  });

  test('ratings on two devices both count, and both devices compute the '
      'same schedule', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (_, id) = await shared(phone, laptop);
    final morning = DateTime.utc(2026, 10, 5, 8);

    await phone.reviews.record(
      cardId: id,
      rating: Rating.good,
      reviewedAt: morning,
      duration: const Duration(seconds: 3),
    );
    await laptop.reviews.record(
      cardId: id,
      rating: Rating.again,
      reviewedAt: morning.add(const Duration(hours: 1)),
      duration: const Duration(seconds: 9),
    );
    await syncBoth(phone, laptop);

    final onPhone = await phone.reviews.reviewsOf({id});
    final onLaptop = await laptop.reviews.reviewsOf({id});
    expect(onPhone, hasLength(2));
    expect(scheduleOf(id, onPhone), scheduleOf(id, onLaptop));
  });

  test('a card deleted on one device takes the ratings another made of it '
      'meanwhile with it, on both', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id) = await shared(phone, laptop);

    await phone.cards.delete((await phone.card(studyset, id))!);
    await laptop.reviews.record(
      cardId: id,
      rating: Rating.good,
      reviewedAt: DateTime.utc(2026, 10, 5, 8),
      duration: const Duration(seconds: 3),
    );
    await syncBoth(phone, laptop);

    for (final device in [phone, laptop]) {
      expect(await device.card(studyset, id), isNull);
      expect(await device.reviews.reviewsOf({id}), isEmpty);
    }
  });

  test("a word's reading changed on one device and its meanings on another "
      'both survive', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final word = CardContent(
      type: CardType.vocabulary,
      front: text('食べる'),
      back: RichContent.empty(),
      reading: 'たべる',
      meanings: const ['to eat'],
    );
    final id = await phone.cards.create(studyset, word);
    await phone.sync();
    await laptop.sync();

    await phone.cards.save(
      (await phone.card(studyset, id))!,
      word.copyWith(reading: 'タベル'),
    );
    await laptop.cards.save(
      (await laptop.card(studyset, id))!,
      word.copyWith(meanings: ['to eat', 'to live on']),
    );
    await syncBoth(phone, laptop);

    for (final device in [phone, laptop]) {
      final merged = (await device.card(studyset, id))!;
      expect(merged.hasConflict, isFalse);
      expect(
        merged.content,
        word.copyWith(reading: 'タベル', meanings: ['to eat', 'to live on']),
      );
    }
  });

  test('a review back to front syncs with its mode and moves only the '
      'schedule back to front; a fresh start syncs too', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (_, id) = await shared(phone, laptop);
    final morning = DateTime.utc(2026, 10, 5, 8);

    await phone.reviews.record(
      cardId: id,
      rating: Rating.good,
      reviewedAt: morning,
      duration: const Duration(seconds: 3),
      mode: StudyMode.reverse,
    );
    await syncBoth(phone, laptop);

    final forward = await laptop.reviews.schedulesOf([id]);
    final backward = await laptop.reviews.schedulesOf([
      id,
    ], mode: StudyMode.reverse);
    expect(forward[id]!.isNew, isTrue);
    expect(backward[id]!.reviewCount, 1);

    await laptop.reviews.reset([id], morning.add(const Duration(hours: 1)));
    await syncBoth(phone, laptop);
    expect(
      (await phone.reviews.schedulesOf([
        id,
      ], mode: StudyMode.reverse))[id]!.isNew,
      isTrue,
    );
  });

  test("a deleted card's revisions are blank on the server", () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id) = await shared(phone, laptop);

    await phone.cards.delete((await phone.card(studyset, id))!);
    await phone.sync();
    await laptop.sync();

    expect(await laptop.card(studyset, id), isNull);
    // The engine keeps deleted rows until the space is deleted, so their
    // content has to be gone (ADR 0002, rule 2).
    // SELECT "payload" FROM "card_revision" WHERE "cardId" = $1
    final rows = await queryServer(
      'SELECT "payload" FROM "card_revision" WHERE "cardId" = @id:uuid',
      {'id': id},
    );
    expect(rows, isNotEmpty);
    expect([for (final row in rows) row.single], everyElement(isEmpty));
  });
}
