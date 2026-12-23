import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_deletions.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';

import '../../../support/eventually.dart';

void main() {
  late FakeNoteGateway gateway;
  late NoteRepository notes;
  late NoteDeletions deletions;

  setUp(() {
    gateway = FakeNoteGateway();
    notes = NoteRepository(gateway);
    deletions = NoteDeletions(
      notes,
      undoWindow: const Duration(milliseconds: 50),
    );
  });
  tearDown(() async {
    await deletions.dispose();
    await notes.dispose();
  });

  Future<String> note() async => (await notes.create(
    'japanese',
    NoteContent(title: 'Particles', body: RichContent.plain('は')),
  )).noteId;

  test('a deletion waits for the time to undo, then blanks the note and '
      'deletes it', () async {
    final id = await note();

    deletions.delete(id);
    expect(deletions.pending, {id});
    expect(gateway.deletions, isEmpty);

    await eventually(() => deletions.pending.isEmpty);
    expect(gateway.deletions, ['blank $id', 'delete $id']);
    expect(await notes.notesOf('japanese'), isEmpty);
  });

  test('undoing in time keeps the note', () async {
    final id = await note();

    deletions
      ..delete(id)
      ..undo(id);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(deletions.pending, isEmpty);
    expect(gateway.deletions, isEmpty);
    expect(await notes.notesOf('japanese'), hasLength(1));
  });

  test('closing drops what still waits', () async {
    final id = await note();

    deletions.delete(id);
    await deletions.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(gateway.deletions, isEmpty);
    deletions = NoteDeletions(notes);
  });
}
