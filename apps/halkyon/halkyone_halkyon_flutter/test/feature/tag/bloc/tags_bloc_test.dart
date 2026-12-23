import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/tags_bloc.dart';

void main() {
  late FakeTagGateway gateway;
  late TagRepository tags;
  late TagsBloc bloc;

  setUp(() {
    gateway = FakeTagGateway();
    tags = TagRepository(gateway);
    bloc = TagsBloc(tags)..add(const TagsEventStarted());
  });
  tearDown(() async {
    await bloc.close();
    await tags.dispose();
  });

  /// The next state whose tags are [expected], as (name, colour).
  Future<TagsStateLoaded> showing(List<(String, String)> expected) async {
    bool matches(TagsState state) =>
        state is TagsStateLoaded &&
        state.tagging.all.map((tag) => (tag.name, tag.colorName)).join('|') ==
            expected.join('|');
    if (matches(bloc.state)) {
      return bloc.state as TagsStateLoaded;
    }
    return await bloc.stream.firstWhere(matches) as TagsStateLoaded;
  }

  test('creates, renames and recolours tags', () async {
    await showing([]);

    bloc.add(
      const TagsEventCreateRequested((name: 'Verb', colorName: 'fern')),
    );
    final created = await showing([('Verb', 'fern')]);
    bloc.add(
      TagsEventUpdateRequested(
        created.tagging.all.single.id,
        (name: 'verbs', colorName: 'plum'),
      ),
    );

    await showing([('verbs', 'plum')]);
  });

  test('deletes a tag, and an undo brings it back on its cards', () async {
    final verb = await tags.create('verb', colorName: 'fern');
    await tags.setTagsOf('card-1', {verb});
    await showing([('verb', 'fern')]);

    bloc.add(TagsEventDeleteRequested(verb));
    await showing([]);
    bloc.add(const TagsEventUndoDeleteRequested());

    final restored = await showing([('verb', 'fern')]);
    expect(restored.tagging.of('card-1').map((tag) => tag.name), ['verb']);
  });

  test('an undo right after deleting waits for the deletion', () async {
    final verb = await tags.create('verb');
    await showing([('verb', defaultTagColorName)]);

    bloc
      ..add(TagsEventDeleteRequested(verb))
      ..add(const TagsEventUndoDeleteRequested());

    await showing([]);
    await showing([('verb', defaultTagColorName)]);
  });

  test('a failed read shows as failed', () async {
    await bloc.close();
    gateway.failReads = Exception('disk');
    bloc = TagsBloc(tags)..add(const TagsEventStarted());

    await expectLater(
      bloc.stream,
      emits(const TagsStateFailed()),
    );
  });

  group("a studyset's tags count its notes and paths too (the developer's, "
      '19 Dec 2026)', () {
    Tag tag(String id) => Tag(id: id, name: id, colorName: 'blue');
    final tagging = Tagging(
      [tag('chapter'), tag('grammar'), tag('loose'), tag('elsewhere')],
      {
        'card-in': {'chapter'},
        'card-out': {'grammar', 'elsewhere'},
      },
      {
        'note-in': {'grammar'},
      },
      {
        'path-in': {'chapter'},
      },
    );
    final loaded = TagsStateLoaded(
      tagging,
      inScope: (
        cards: {'card-in'},
        notes: {'note-in'},
        paths: {'path-in'},
      ),
    );

    test('a tag of a note in scope shows, though a card elsewhere has it '
        'too; one on nothing shows; one only elsewhere does not', () {
      expect(loaded.shown.map((tag) => tag.id), [
        'chapter',
        'grammar',
        'loose',
      ]);
    });

    test('each counts the cards, notes and paths that have it', () {
      expect(loaded.countOf('chapter'), 2);
      expect(loaded.countOf('grammar'), 2);
      expect(loaded.countOf('loose'), 0);
    });
  });
}
