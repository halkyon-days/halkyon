import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';

RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

NoteContent note(String title, String body) =>
    NoteContent(title: title, body: text(body));

void main() {
  late FakeNoteGateway gateway;
  late NoteRepository repository;

  setUp(() {
    gateway = FakeNoteGateway();
    repository = NoteRepository(gateway);
  });
  tearDown(() => repository.dispose());

  Iterable<String> titles(List<Note> notes) => [
    for (final note in notes) note.content.title,
  ];

  test('a new note goes after the others, stored with its title '
      'trimmed', () async {
    await repository.create('japanese', note('Particles', 'は'));
    await repository.create('japanese', note('  Verbs ', '食べる'));
    await repository.create('german', note('Cases', 'der'));

    final notes = await repository.notesOf('japanese');

    expect(titles(notes), ['Particles', 'Verbs']);
    expect(notes.last.content, note('Verbs', '食べる'));
  });

  test(
    'moves a note between two others, to the start and to the end',
    () async {
      final ids = [
        for (final title in ['a', 'b', 'c'])
          (await repository.create('japanese', note(title, ''))).noteId,
      ];
      Future<Iterable<String>> order() async =>
          titles(await repository.notesOf('japanese'));

      await repository.move('japanese', ids[2], toIndex: 1);
      expect(await order(), ['a', 'c', 'b']);

      await repository.move('japanese', ids[1], toIndex: 0);
      expect(await order(), ['b', 'a', 'c']);

      await repository.move('japanese', ids[1], toIndex: 2);
      expect(await order(), ['a', 'c', 'b']);
    },
  );

  test('says when a note was last edited, here or elsewhere', () async {
    final created = await withClock(
      Clock.fixed(DateTime.utc(2026, 10, 2, 9)),
      () => repository.create('japanese', note('Particles', 'は')),
    );
    expect(
      (await repository.notesOf('japanese')).single.editedAt,
      DateTime.utc(2026, 10, 2, 9),
    );

    await withClock(
      Clock.fixed(DateTime.utc(2026, 10, 2, 10)),
      () => repository.saveEdit(
        created.noteId,
        note('Particles', 'は and が'),
        basedOn: {created.revisionId},
      ),
    );

    final edited = (await repository.notesOf('japanese')).single;
    expect(edited.content, note('Particles', 'は and が'));
    expect(edited.editedAt, DateTime.utc(2026, 10, 2, 10));
    expect(edited.heads, hasLength(1));
  });

  group('Edits on two devices', () {
    late ({String noteId, String revisionId}) created;

    setUp(() async {
      created = await repository.create(
        'japanese',
        note('Particles', 'は marks the topic'),
      );
    });

    void remoteEdit(NoteContent content) => gateway.receiveRemoteRevision(
      id: 'nrev-9000',
      noteId: created.noteId,
      parents: {created.revisionId},
      payload: encodeNotePayload(content),
    );

    test('an edit saved on what it started from merges with what came '
        'meanwhile', () async {
      remoteEdit(note('は and が', 'は marks the topic'));

      final id = await repository.saveEdit(
        created.noteId,
        note('Particles', 'は and が'),
        basedOn: {created.revisionId},
      );

      expect(gateway.written.last.parents, {created.revisionId});
      final merged = (await repository.notesOf('japanese')).single;
      expect(merged.content, note('は and が', 'は and が'));
      expect(merged.heads, {id, 'nrev-9000'});
      expect(merged.hasConflict, isFalse);
    });

    test('a body both changed is a conflict; saving on every head settles '
        'it', () async {
      remoteEdit(note('Particles', 'が marks the subject'));
      await repository.saveEdit(
        created.noteId,
        note('Particles', 'は: topic'),
        basedOn: {created.revisionId},
      );
      final conflicted = (await repository.notesOf('japanese')).single;
      expect(conflicted.conflicts.keys, [NoteField.body]);

      await repository.saveEdit(
        created.noteId,
        note('Particles', 'は: topic, が: subject'),
        basedOn: conflicted.heads,
      );

      final settled = (await repository.notesOf('japanese')).single;
      expect(settled.hasConflict, isFalse);
      expect(settled.content.body, text('は: topic, が: subject'));
    });
  });

  test('tells of every change, made here or synced from elsewhere', () async {
    var changes = 0;
    final subscription = repository.changes.listen((_) => changes++);
    addTearDown(subscription.cancel);

    final created = await repository.create('japanese', note('a', 'b'));
    gateway.receiveRemoteRevision(
      id: 'nrev-9000',
      noteId: created.noteId,
      parents: {created.revisionId},
      payload: encodeNotePayload(note('a', 'c')),
    );
    await Future<void>.delayed(Duration.zero);

    expect(changes, 2);
  });

  test("watches a studyset's notes through every change", () async {
    final seen = <List<String>>[];
    final subscription = repository
        .watch('japanese')
        .listen((notes) => seen.add([...titles(notes)]));
    addTearDown(subscription.cancel);
    await Future<void>.delayed(Duration.zero);

    await repository.create('japanese', note('Particles', 'は'));
    await Future<void>.delayed(Duration.zero);

    expect(seen, [
      <String>[],
      ['Particles'],
    ]);
  });

  test("skips a revision this app can't read", () async {
    final created = await repository.create('japanese', note('a', 'b'));
    gateway.receiveRemoteRevision(
      id: 'nrev-9000',
      noteId: created.noteId,
      parents: {created.revisionId},
      payload: encodePayload(noteSchemaVersion + 1, {'title': 'new'}),
    );

    expect(
      (await repository.notesOf('japanese')).single.content,
      note('a', 'b'),
    );
  });

  test('deleting blanks every revision before the note goes', () async {
    final created = await repository.create('japanese', note('秘密', 'secret'));

    await repository.delete(created.noteId);

    expect(gateway.deletions, [
      'blank ${created.noteId}',
      'delete ${created.noteId}',
    ]);
    expect(gateway.payloads.values, everyElement(redactedPayload));
    expect(await repository.notesOf('japanese'), isEmpty);
  });

  test("deletes a studyset's notes, each blanked first, and no other "
      "studyset's", () async {
    final first = await repository.create('japanese', note('a', 'b'));
    final second = await repository.create('japanese', note('c', 'd'));
    await repository.create('german', note('e', 'f'));

    await repository.deleteAllOf('japanese');

    expect(gateway.deletions, [
      'blank ${first.noteId}',
      'delete ${first.noteId}',
      'blank ${second.noteId}',
      'delete ${second.noteId}',
    ]);
    expect(await repository.notesOf('japanese'), isEmpty);
    expect(await repository.notesOf('german'), hasLength(1));
  });

  test('counts the notes of every studyset', () async {
    await repository.create('japanese', note('a', 'b'));
    await repository.create('japanese', note('c', 'd'));
    await repository.create('german', note('e', 'f'));

    expect(await repository.countsByStudyset(), {'japanese': 2, 'german': 1});
  });
}
