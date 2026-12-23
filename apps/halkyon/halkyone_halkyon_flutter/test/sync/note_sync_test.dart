// Notes synced over the network, against a separately started server (ADR
// 0001, rule 9), their revisions merged title and body apart (ADR 0003).
//
// Needs `serverpod start` running; tool/check.sh skips these tests. Run them in
// this package with `flutter test -t requires-server`. Each run makes one new
// person on the development database (`signInNewPerson`).
@Tags(['requires-server'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';

import 'support/sync_devices.dart';

RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

NoteContent note(String title, String body) =>
    NoteContent(title: title, body: text(body));

void main() {
  late AuthSuccess person;
  late Directory folder;
  final devices = <SyncDevice>[];

  setUpAll(() async {
    person = await signInNewPerson();
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('note_sync_');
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

  /// A studyset with one note, made on [phone] and synced to [laptop];
  /// returns their ids and the note's first revision.
  Future<(String, String, String)> shared(
    SyncDevice phone,
    SyncDevice laptop,
  ) async {
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final created = await phone.notes.create(
      studyset,
      note('Particles', 'は marks the topic'),
    );
    await phone.sync();
    await laptop.sync();
    return (studyset, created.noteId, created.revisionId);
  }

  /// Syncs both devices so each has the other's changes.
  Future<void> syncBoth(SyncDevice phone, SyncDevice laptop) async {
    await phone.sync();
    await laptop.sync();
    await phone.sync();
  }

  test('a note written on one device reaches the other, with its '
      'tags', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id, _) = await shared(phone, laptop);
    final grammar = await phone.tags.create('grammar');
    await phone.tags.setTagsOfNote(id, {grammar});
    await syncBoth(phone, laptop);

    final arrived = (await laptop.note(studyset, id))!;
    expect(arrived.content, note('Particles', 'は marks the topic'));
    expect(arrived.editedAt, isNotNull);
    expect((await laptop.tags.read()).notesWith(grammar), {id});
  });

  test('a title changed on one device and the body on another both '
      'survive', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id, first) = await shared(phone, laptop);

    await phone.notes.saveEdit(
      id,
      note('は and が', 'は marks the topic'),
      basedOn: {first},
    );
    await laptop.notes.saveEdit(
      id,
      note('Particles', 'は: topic, が: subject'),
      basedOn: {first},
    );
    await syncBoth(phone, laptop);

    for (final device in [phone, laptop]) {
      final merged = (await device.note(studyset, id))!;
      expect(merged.content, note('は and が', 'は: topic, が: subject'));
      expect(merged.hasConflict, isFalse);
    }
  });

  test('a body changed differently is a conflict on both devices; settling '
      'it on one settles it everywhere', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id, first) = await shared(phone, laptop);

    await phone.notes.saveEdit(
      id,
      note('Particles', 'は: topic'),
      basedOn: {first},
    );
    await laptop.notes.saveEdit(
      id,
      note('Particles', 'が: subject'),
      basedOn: {first},
    );
    await syncBoth(phone, laptop);
    for (final device in [phone, laptop]) {
      expect((await device.note(studyset, id))!.conflicts.keys, [
        NoteField.body,
      ]);
    }

    final conflicted = (await phone.note(studyset, id))!;
    await phone.notes.saveEdit(
      id,
      note('Particles', 'は: topic'),
      basedOn: conflicted.heads,
    );
    await syncBoth(phone, laptop);

    final settled = (await laptop.note(studyset, id))!;
    expect(settled.hasConflict, isFalse);
    expect(settled.content.body, text('は: topic'));
  });

  test("a deleted note's revisions are blank on the server, and its tags "
      'go', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (studyset, id, _) = await shared(phone, laptop);
    // A name of its own: the person's tags from the tests before sync too.
    final topic = await phone.tags.create('topic');
    await phone.tags.setTagsOfNote(id, {topic});
    await syncBoth(phone, laptop);
    expect((await laptop.tags.read()).notesWith(topic), {id});

    await phone.notes.delete(id);
    await phone.sync();
    await laptop.sync();

    expect(await laptop.note(studyset, id), isNull);
    expect((await laptop.tags.read()).notesWith(topic), isEmpty);
    // The engine keeps deleted rows until the space is deleted, so their
    // content has to be gone (ADR 0002, rule 2).
    // SELECT "payload" FROM "note_revision" WHERE "noteId" = $1
    final rows = await queryServer(
      'SELECT "payload" FROM "note_revision" WHERE "noteId" = @id:uuid',
      {'id': id},
    );
    expect(rows, isNotEmpty);
    expect([for (final row in rows) row.single], everyElement(isEmpty));
  });
}
