import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/save_status.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/bloc/note_editor_bloc.dart';

RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

NoteContent note(String title, String body) =>
    NoteContent(title: title, body: text(body));

void main() {
  late FakeNoteGateway gateway;
  late NoteRepository notes;
  late TagRepository tags;
  NoteEditorBloc? bloc;

  setUp(() {
    gateway = FakeNoteGateway();
    notes = NoteRepository(gateway);
    tags = TagRepository(FakeTagGateway(), noteChanges: notes.changes);
  });
  tearDown(() async {
    await bloc?.close();
    bloc = null;
    await tags.dispose();
    await notes.dispose();
  });

  /// Opens the editor on the note [noteId], or on a new note; it saves
  /// after [idle] without typing.
  NoteEditorBloc open({
    String? noteId,
    Duration idle = const Duration(milliseconds: 20),
  }) => bloc = NoteEditorBloc(
    notes,
    tags,
    'japanese',
    noteId: noteId,
    idleSave: idle,
  )..add(const NoteEditorEventStarted());

  /// The next state (or the current one) [test] holds for.
  Future<NoteEditorState> until(bool Function(NoteEditorState) test) {
    if (test(bloc!.state)) {
      return Future.value(bloc!.state);
    }
    return bloc!.stream.firstWhere(test);
  }

  Future<String> stored(NoteContent content) async =>
      (await notes.create('japanese', content)).noteId;

  test('opens a stored note with its content and tags', () async {
    final id = await stored(note('Particles', 'は'));
    final grammar = await tags.create('grammar');
    await tags.setTagsOfNote(id, {grammar});
    open(noteId: id);

    final state = await until(
      (s) => s.loaded && s.savedTagIds.isNotEmpty,
    );

    expect(state.content, note('Particles', 'は'));
    expect(state.tagIds, {grammar});
    expect(state.status, EditorSaveStatus.clean);
  });

  group('A new note', () {
    test('is created by its first save, after a pause in typing', () async {
      open();
      await until((s) => s.loaded);

      bloc!.add(const NoteEditorEventTitleChanged('Particles'));
      final saved = await until((s) => s.status == EditorSaveStatus.saved);

      expect(saved.noteId, isNotNull);
      expect(
        (await notes.notesOf('japanese')).single.content.title,
        'Particles',
      );
    });

    test('left blank is never created', () async {
      open();
      await until((s) => s.loaded);
      bloc!
        ..add(const NoteEditorEventTitleChanged('  '))
        ..add(const NoteEditorEventSaveRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await bloc!.close();

      expect(await notes.notesOf('japanese'), isEmpty);
    });
  });

  test('saves after a pause in typing, each save on the one before', () async {
    final id = await stored(note('Particles', 'は'));
    open(noteId: id);
    await until((s) => s.loaded);

    bloc!.add(NoteEditorEventBodyChanged(text('は and')));
    await until((s) => s.status == EditorSaveStatus.saved);
    bloc!.add(NoteEditorEventBodyChanged(text('は and が')));
    await until(
      (s) =>
          s.status == EditorSaveStatus.saved && s.saved.body == text('は and が'),
    );

    final written = gateway.written;
    expect(written, hasLength(3));
    expect(written[1].parents, {written[0].id});
    expect(written[2].parents, {written[1].id});
    final current = (await notes.notesOf('japanese')).single;
    expect(current.heads, hasLength(1));
    expect(current.content.body, text('は and が'));
  });

  test('saves at once when asked, as when the app is hidden', () async {
    final id = await stored(note('Particles', 'は'));
    open(noteId: id, idle: const Duration(hours: 1));
    await until((s) => s.loaded);

    bloc!
      ..add(const NoteEditorEventTitleChanged('助詞'))
      ..add(const NoteEditorEventSaveRequested());
    await until((s) => s.status == EditorSaveStatus.saved);

    expect((await notes.notesOf('japanese')).single.content.title, '助詞');
  });

  test(
    'closing saves what is unsaved, without waiting for the pause',
    () async {
      final id = await stored(note('Particles', 'は'));
      open(noteId: id, idle: const Duration(hours: 1));
      await until((s) => s.loaded);
      bloc!.add(const NoteEditorEventTitleChanged('助詞'));
      await until((s) => s.status == EditorSaveStatus.editing);

      await bloc!.close();

      expect((await notes.notesOf('japanese')).single.content.title, '助詞');
    },
  );

  test("keeps a title's trailing space while typing, though stored "
      'trimmed', () async {
    final id = await stored(note('Particles', 'は'));
    open(noteId: id);
    await until((s) => s.loaded);

    bloc!.add(const NoteEditorEventTitleChanged('Particles and '));
    final saved = await until((s) => s.status == EditorSaveStatus.saved);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc!.state.content.title, 'Particles and ');
    expect(bloc!.state.revision, saved.revision);
    expect(
      (await notes.notesOf('japanese')).single.content.title,
      'Particles and',
    );
  });

  test('a change back to what is stored needs no save', () async {
    final id = await stored(note('Particles', 'は'));
    open(noteId: id);
    await until((s) => s.loaded);

    bloc!.add(const NoteEditorEventTitleChanged('Particles '));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc!.state.status, EditorSaveStatus.clean);
    expect(gateway.written, hasLength(1));
  });

  group('Another device', () {
    test("takes over a note with nothing unsaved, as the editor's new "
        'content', () async {
      final created = await notes.create('japanese', note('Particles', 'は'));
      open(noteId: created.noteId);
      final opened = await until((s) => s.loaded);

      gateway.receiveRemoteRevision(
        id: 'nrev-9000',
        noteId: created.noteId,
        parents: {created.revisionId},
        payload: encodeNotePayload(note('Particles', 'は and が')),
      );
      final changed = await until((s) => s.content.body == text('は and が'));

      expect(changed.revision, greaterThan(opened.revision));
      expect(changed.status, EditorSaveStatus.clean);
    });

    test("leaves the person's unsaved text alone, and the save merges "
        'with it', () async {
      final created = await notes.create('japanese', note('Particles', 'は'));
      open(noteId: created.noteId, idle: const Duration(hours: 1));
      await until((s) => s.loaded);
      bloc!.add(const NoteEditorEventTitleChanged('助詞'));
      await until((s) => s.status == EditorSaveStatus.editing);

      gateway.receiveRemoteRevision(
        id: 'nrev-9000',
        noteId: created.noteId,
        parents: {created.revisionId},
        payload: encodeNotePayload(note('Particles', 'は and が')),
      );
      await until((s) => s.saved.body == text('は and が'));
      expect(bloc!.state.content, note('助詞', 'は'));

      bloc!.add(const NoteEditorEventSaveRequested());
      await until((s) => s.content == note('助詞', 'は and が'));

      final merged = (await notes.notesOf('japanese')).single;
      expect(merged.content, note('助詞', 'は and が'));
      expect(merged.hasConflict, isFalse);
    });

    test('a body both changed is a conflict: nothing saves until a version '
        'is kept, which settles it', () async {
      final created = await notes.create('japanese', note('Particles', 'は'));
      open(noteId: created.noteId, idle: const Duration(hours: 1));
      await until((s) => s.loaded);
      bloc!.add(NoteEditorEventBodyChanged(text('は: topic')));
      await until((s) => s.status == EditorSaveStatus.editing);
      gateway.receiveRemoteRevision(
        id: 'nrev-9000',
        noteId: created.noteId,
        parents: {created.revisionId},
        payload: encodeNotePayload(note('Particles', 'が: subject')),
      );
      await until((s) => s.saved.body == text('が: subject'));

      bloc!.add(const NoteEditorEventSaveRequested());
      final conflicted = await until((s) => s.unresolved.isNotEmpty);
      expect(conflicted.conflicts[NoteField.body], [
        text('は: topic'),
        text('が: subject'),
      ]);
      final writes = gateway.written.length;
      bloc!
        ..add(NoteEditorEventBodyChanged(text('typed meanwhile')))
        ..add(const NoteEditorEventSaveRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(gateway.written, hasLength(writes));

      bloc!.add(NoteEditorEventVersionChosen(NoteField.body, text('は: topic')));
      final settled = await until(
        (s) => s.conflicts.isEmpty && s.status == EditorSaveStatus.saved,
      );

      expect(settled.content.body, text('は: topic'));
      expect(settled.revision, greaterThan(conflicted.revision));
      final stored = (await notes.notesOf('japanese')).single;
      expect(stored.hasConflict, isFalse);
      expect(stored.content.body, text('は: topic'));
    });

    test(
      'a note deleted elsewhere is gone, and nothing saves into it',
      () async {
        final id = await stored(note('Particles', 'は'));
        open(noteId: id);
        await until((s) => s.loaded);

        gateway.receiveRemoteDeletion(id);
        await until((s) => s.gone);
        final writes = gateway.written.length;
        bloc!.add(const NoteEditorEventTitleChanged('助詞'));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(gateway.written, hasLength(writes));
      },
    );
  });

  test('tags chosen for a stored note are stored at once', () async {
    final id = await stored(note('Particles', 'は'));
    final grammar = await tags.create('grammar');
    open(noteId: id);
    await until((s) => s.loaded);

    bloc!.add(NoteEditorEventTagsChanged({grammar}));
    await until((s) => s.savedTagIds.contains(grammar));

    expect((await tags.read()).notesWith(grammar), {id});
  });

  test('a failed save says so, and the next pause tries again', () async {
    final id = await stored(note('Particles', 'は'));
    open(noteId: id);
    await until((s) => s.loaded);
    gateway.failWrites = Exception('disk');

    bloc!.add(const NoteEditorEventTitleChanged('助詞'));
    await until((s) => s.status == EditorSaveStatus.failed);

    gateway.failWrites = null;
    bloc!.add(const NoteEditorEventTitleChanged('助詞!'));
    await until((s) => s.status == EditorSaveStatus.saved);
    expect((await notes.notesOf('japanese')).single.content.title, '助詞!');
  });
}
