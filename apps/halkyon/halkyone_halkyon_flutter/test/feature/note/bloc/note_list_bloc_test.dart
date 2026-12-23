import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_deletions.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/bloc/note_list_bloc.dart';

void main() {
  late NoteRepository notes;
  late NoteDeletions deletions;
  late NoteListBloc bloc;

  setUp(() {
    notes = NoteRepository(FakeNoteGateway());
    deletions = NoteDeletions(notes, undoWindow: const Duration(hours: 1));
    bloc = NoteListBloc(notes, deletions, 'japanese')
      ..add(const NoteListEventStarted());
  });
  tearDown(() async {
    await bloc.close();
    await deletions.dispose();
    await notes.dispose();
  });

  Future<String> note(String title) async => (await notes.create(
    'japanese',
    NoteContent(title: title, body: RichContent.empty()),
  )).noteId;

  Future<List<String>> titles() async => [
    for (final note in (await bloc.stream.firstWhere(
      (s) => s.loaded && !s.failed,
    )).notes)
      note.content.title,
  ];

  test('lists the notes in order, and leaves out one whose deletion waits '
      'until undone', () async {
    await note('Particles');
    final verbs = await note('Verbs');
    await bloc.stream.firstWhere((s) => s.notes.length == 2);

    deletions.delete(verbs);
    final waiting = await bloc.stream.firstWhere((s) => s.notes.length == 1);
    expect(waiting.notes.single.content.title, 'Particles');

    deletions.undo(verbs);
    final back = await bloc.stream.firstWhere((s) => s.notes.length == 2);
    expect(
      [for (final n in back.notes) n.content.title],
      [
        'Particles',
        'Verbs',
      ],
    );
  });

  test('moves a note', () async {
    await note('Particles');
    final verbs = await note('Verbs');
    await bloc.stream.firstWhere((s) => s.notes.length == 2);

    bloc.add(NoteListEventMoveRequested(verbs, 0));

    final moved = await bloc.stream.firstWhere(
      (s) => s.notes.first.id == verbs,
    );
    expect(
      [for (final n in moved.notes) n.content.title],
      [
        'Verbs',
        'Particles',
      ],
    );
  });

  test('says when there are none', () async {
    expect(await titles(), isEmpty);
  });
}
