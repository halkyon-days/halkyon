import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_core/testing.dart';

void main() {
  late FakeTagGateway gateway;
  late StreamController<void> cardChanges;
  late StreamController<void> noteChanges;
  late StreamController<void> pathChanges;
  late TagRepository repository;

  setUp(() {
    gateway = FakeTagGateway();
    cardChanges = StreamController<void>.broadcast();
    noteChanges = StreamController<void>.broadcast();
    pathChanges = StreamController<void>.broadcast();
    repository = TagRepository(
      gateway,
      cardChanges: cardChanges.stream,
      noteChanges: noteChanges.stream,
      pathChanges: pathChanges.stream,
    );
  });
  tearDown(() async {
    await repository.dispose();
    await cardChanges.close();
    await noteChanges.close();
    await pathChanges.close();
  });

  Iterable<String> names(Tagging tagging) => tagging.all.map((tag) => tag.name);

  group('Creating', () {
    test('stores the name in its case with its colour', () async {
      final id = await repository.create('  Verb ', colorName: 'fern');

      expect((await repository.read()).all, [
        Tag(id: id, name: 'Verb', colorName: 'fern'),
      ]);
    });

    test('gives a new tag the default colour', () async {
      await repository.create('verb');

      expect((await repository.read()).all.single.colorName, 'cobalt');
    });

    test('a name that exists already, in any case, is that tag: nothing '
        'new is stored, and it keeps its case', () async {
      final id = await repository.create('verb');

      expect(await repository.create('VERB'), id);
      expect(gateway.writes, hasLength(1));
      expect(names(await repository.read()), ['verb']);
    });

    test('refuses a blank name', () async {
      await expectLater(repository.create('  '), throwsArgumentError);
      expect(gateway.writes, isEmpty);
    });
  });

  test('a tag made for Jellyfin says so, also once renamed; one of that '
      'name made by hand stays as it was', () async {
    final episode = await repository.create(
      'あかね噺 S1 E1',
      colorName: 'fern',
      fromJellyfin: true,
    );
    expect((await repository.read()).byId(episode)?.fromJellyfin, isTrue);
    await repository.update(episode, name: 'あかね噺 1-1', colorName: 'plum');
    expect(
      (await repository.read()).byId(episode),
      Tag(
        id: episode,
        name: 'あかね噺 1-1',
        colorName: 'plum',
        fromJellyfin: true,
      ),
    );

    final own = await repository.create('Akane');
    expect(await repository.create('akane', fromJellyfin: true), own);
    expect((await repository.read()).byId(own)?.fromJellyfin, isFalse);
  });

  test('tags cards by name in one go: the tags missing are made, those '
      'named for Jellyfin as made for it, a name in any case is the tag it '
      'names, and the tags are read once for it and once after', () async {
    final level = await repository.create('JLPT-N5');
    final reads = gateway.cardTagReads;

    final ids = await repository.addTagsNamed(
      {
        'card-1': {'jlpt-n5', 'Noun', 'あかね噺'},
        'card-2': {'Noun', 'あかね噺 S1 E1'},
      },
      fromJellyfin: {'あかね噺', 'あかね噺 S1 E1'},
    );

    expect(gateway.cardTagReads - reads, lessThanOrEqualTo(2));
    expect(ids['jlpt-n5'], level);
    expect(ids.keys, containsAll(['Noun', 'あかね噺', 'あかね噺 S1 E1']));
    final tagging = await repository.read();
    expect(
      {for (final tag in tagging.of('card-1')) tag.name},
      {'JLPT-N5', 'Noun', 'あかね噺'},
    );
    expect(
      {for (final tag in tagging.of('card-2')) tag.name},
      {'Noun', 'あかね噺 S1 E1'},
    );
    expect(
      [
        for (final tag in tagging.all)
          if (tag.fromJellyfin) tag.name,
      ],
      unorderedEquals(['あかね噺', 'あかね噺 S1 E1']),
    );
  });

  test('tagging by name gives a card a tag it has once, and refuses a '
      'blank name before writing anything', () async {
    await repository.addTagsNamed({
      'card-1': {'Noun'},
    });
    await repository.addTagsNamed({
      'card-1': {'noun'},
    });
    expect(gateway.cardTagCount, 1);

    await expectLater(
      repository.addTagsNamed({
        'card-2': {'Verb', '  '},
      }),
      throwsArgumentError,
    );
    expect((await repository.read()).named('Verb'), isNull);
  });

  group('A tag made for Jellyfin, by what it stands for', () {
    const akane = JellyfinTagId(
      ids: {'tmdb': '219109', 'jellyfin:server-1': 'series-1'},
    );

    test('is the one a show has whatever it is called now: renamed by '
        'hand, or named otherwise by the server, in another language or on '
        'another server', () async {
      final show = await repository.create(
        'あかね噺',
        fromJellyfin: true,
        jellyfinId: akane,
      );
      await repository.update(show, name: 'Akane', colorName: 'plum');

      expect(
        await repository.create(
          'Akane-banashi',
          fromJellyfin: true,
          jellyfinId: const JellyfinTagId(ids: {'tmdb': '219109'}),
        ),
        show,
      );
      final ids = await repository.addTagsNamed(
        {
          'card-1': {'Akane-banashi', 'Akane-banashi S1 E1'},
        },
        fromJellyfin: {'Akane-banashi', 'Akane-banashi S1 E1'},
        jellyfinIds: {
          'Akane-banashi': const JellyfinTagId(
            ids: {'tvdb': '445566', 'jellyfin:server-1': 'series-1'},
          ),
          'Akane-banashi S1 E1': JellyfinTagId(ids: akane.ids, part: 'S1E1'),
        },
      );

      expect(ids['Akane-banashi'], show);
      final tagging = await repository.read();
      expect(
        {for (final tag in tagging.of('card-1')) tag.name},
        {
          'Akane',
          'Akane-banashi S1 E1',
        },
      );
      expect(tagging.byId(show)?.jellyfinId, akane);
      // Another show, or another part of one, is a tag of its own.
      expect(
        await repository.create(
          'ダンジョン飯',
          fromJellyfin: true,
          jellyfinId: const JellyfinTagId(ids: {'tmdb': '1'}),
        ),
        isNot(show),
      );
      expect(ids['Akane-banashi S1 E1'], isNot(show));
    });

    test('one made before tags kept ids, found by its name, takes them, and '
        'a rename then keeps them', () async {
      final old = await repository.create('あかね噺', fromJellyfin: true);

      expect(
        await repository.create('あかね噺', fromJellyfin: true, jellyfinId: akane),
        old,
      );
      expect((await repository.read()).byId(old)?.jellyfinId, akane);
      await repository.update(old, name: 'Akane', colorName: 'plum');
      expect(
        await repository.create(
          'Akane-banashi',
          fromJellyfin: true,
          jellyfinId: akane,
        ),
        old,
      );
    });

    test("the person's own tag of that name is taken as it is, and never "
        'takes ids', () async {
      final own = await repository.create('あかね噺');

      expect(
        await repository.create('あかね噺', fromJellyfin: true, jellyfinId: akane),
        own,
      );
      expect((await repository.read()).byId(own)?.jellyfinId, isNull);
    });
  });

  test('lists the tags by name, whatever their case', () async {
    await repository.create('verb');
    await repository.create('adjective');
    await repository.create('Noun');
    await repository.create('JLPT-N5');

    expect(names(await repository.read()), [
      'adjective',
      'JLPT-N5',
      'Noun',
      'verb',
    ]);
  });

  test('gives a card the tags chosen and takes away the others', () async {
    final verb = await repository.create('verb');
    final noun = await repository.create('noun');
    final common = await repository.create('common');
    await repository.setTagsOf('card-1', {verb, common});

    await repository.setTagsOf('card-1', {noun, common});

    final tags = await repository.read();
    expect(tags.of('card-1').map((tag) => tag.id), [common, noun]);
    expect(tags.cardsWith(verb), isEmpty);
  });

  test("tagging a card reads that card's tags alone and the whole tagging "
      'once, which it hands back: a tap in the picker during a session had '
      "read everything three times (the developer's, 1 Dec 2026)", () async {
    final verb = await repository.create('verb');
    final noun = await repository.create('noun');
    final following = repository.watch().listen((_) {});
    addTearDown(following.cancel);
    await repository.read();
    final before = gateway.cardTagReads;

    final tagging = await repository.setTagsOf('card-1', {verb, noun});

    expect(gateway.cardTagReads - before, 1, reason: 'the tagging, once');
    expect(tagging.of('card-1').map((tag) => tag.id), {verb, noun});
  });

  test('tagging a card leaves out a tag gone meanwhile', () async {
    final verb = await repository.create('verb');

    await repository.setTagsOf('card-1', {verb, 'gone'});

    final tags = await repository.read();
    expect(tags.of('card-1').map((tag) => tag.id), [verb]);
    expect(gateway.cardTagCount, 1);
  });

  test('takes tags from many cards at once, leaving their other tags and '
      "the cards not named, reading the cards' tags once", () async {
    final verb = await repository.create('verb');
    final common = await repository.create('common');
    await repository.addTags({
      for (final card in ['card-1', 'card-2', 'card-3']) card: {verb, common},
    });
    final following = repository.watch().listen((_) {});
    addTearDown(following.cancel);
    await pumpEventQueue();
    final reads = gateway.cardTagReads;

    await repository.removeTags({'card-1', 'card-2'}, {verb});

    // Once to find what to take, once to hand everyone following the tags.
    expect(gateway.cardTagReads - reads, 2);
    final tags = await repository.read();
    expect(tags.cardsWith(verb), {'card-3'});
    expect(tags.cardsWith(common), {'card-1', 'card-2', 'card-3'});
  });

  test('renames and recolours a tag', () async {
    final id = await repository.create('verb');

    await repository.update(id, name: 'Verbs', colorName: 'plum');

    expect((await repository.read()).all, [
      Tag(id: id, name: 'Verbs', colorName: 'plum'),
    ]);
  });

  group('Same names', () {
    test('renaming a tag to the name of another merges them into the older '
        'one, which keeps its colour', () async {
      final verb = await repository.create('verb', colorName: 'fern');
      final verbs = await repository.create('verbs', colorName: 'plum');
      await repository.setTagsOf('card-1', {verb});
      await repository.setTagsOf('card-2', {verbs});
      await repository.setTagsOf('card-3', {verb, verbs});

      await repository.update(verbs, name: 'verb', colorName: 'plum');

      final tags = await repository.read();
      expect(tags.all, [Tag(id: verb, name: 'verb', colorName: 'fern')]);
      expect(tags.cardsWith(verb), {'card-1', 'card-2', 'card-3'});
      expect(gateway.deleted, [verbs]);
    });

    test('two tags of one name from two devices fold into the one with the '
        'smaller id, on every device alike', () async {
      final mine = await repository.create('verb');
      await repository.setTagsOf('card-1', {mine});
      // Made on the other device a moment earlier: its id is smaller.
      gateway
        ..receiveRemoteTag(
          'tag-000',
          encodeTagPayload((name: 'verb', colorName: 'plum')),
        )
        ..receiveRemoteCardTag('remote-1', 'card-2', 'tag-000');

      final tags = await repository.read();

      expect(tags.all, [
        const Tag(id: 'tag-000', name: 'verb', colorName: 'plum'),
      ]);
      expect(tags.cardsWith('tag-000'), {'card-1', 'card-2'});
      expect(gateway.deleted, [mine]);
    });

    test('names that differ only in case are one name: the tag with the '
        'smaller id keeps its case', () async {
      final mine = await repository.create('noun');
      gateway.receiveRemoteTag(
        'tag-000',
        encodeTagPayload((name: 'Noun', colorName: 'plum')),
      );

      expect((await repository.read()).all, [
        const Tag(id: 'tag-000', name: 'Noun', colorName: 'plum'),
      ]);
      expect(gateway.deleted, [mine]);
    });

    test('changing only the case of a name renames the tag', () async {
      final id = await repository.create('noun');

      await repository.update(id, name: 'Noun', colorName: 'cobalt');

      expect((await repository.read()).all, [
        Tag(id: id, name: 'Noun', colorName: 'cobalt'),
      ]);
      expect(gateway.deleted, isEmpty);
    });

    test('a folded tag is blanked before it is deleted', () async {
      final mine = await repository.create('verb');
      gateway.receiveRemoteTag(
        'tag-000',
        encodeTagPayload((name: 'verb', colorName: 'plum')),
      );

      await repository.read();

      expect(gateway.writes.last, (mine, redactedPayload));
    });
  });

  group('Deleting', () {
    test('blanks the tag first, then deletes it from every card', () async {
      final verb = await repository.create('verb');
      await repository.setTagsOf('card-1', {verb});

      await repository.delete(verb);

      expect(gateway.writes.last, (verb, redactedPayload));
      expect(gateway.deleted, [verb]);
      final tags = await repository.read();
      expect(tags.all, isEmpty);
      expect(tags.of('card-1'), isEmpty);
    });

    test('can be undone: the name, colour and cards come back', () async {
      final verb = await repository.create('verb', colorName: 'fern');
      await repository.setTagsOf('card-1', {verb});
      await repository.setTagsOf('card-2', {verb});

      final deleted = await repository.delete(verb);
      await repository.restore(deleted);

      final tags = await repository.read();
      final restored = tags.all.single;
      expect((restored.name, restored.colorName), ('verb', 'fern'));
      expect(tags.cardsWith(restored.id), {'card-1', 'card-2'});
    });
  });

  group('Notes', () {
    test('a note gets the tags chosen and loses the others, apart from the '
        'cards', () async {
      final verb = await repository.create('verb');
      final grammar = await repository.create('grammar');
      await repository.setTagsOf('card-1', {verb});
      await repository.setTagsOfNote('note-1', {verb, grammar});

      await repository.setTagsOfNote('note-1', {grammar});

      final tags = await repository.read();
      expect(tags.ofNote('note-1').map((tag) => tag.id), [grammar]);
      expect(tags.notesWith(verb), isEmpty);
      expect(tags.cardsWith(verb), {'card-1'});
      expect(tags.of('note-1'), isEmpty);
    });

    test('a tag folded into another of its name keeps its notes', () async {
      final mine = await repository.create('grammar');
      await repository.setTagsOfNote('note-1', {mine});
      gateway
        ..receiveRemoteTag(
          'tag-000',
          encodeTagPayload((name: 'grammar', colorName: 'plum')),
        )
        ..receiveRemoteNoteTag('remote-1', 'note-2', 'tag-000');

      final tags = await repository.read();

      expect(tags.notesWith('tag-000'), {'note-1', 'note-2'});
      expect(gateway.deleted, [mine]);
    });

    test('deleting a tag takes it from the notes too; undoing brings them '
        'back', () async {
      final grammar = await repository.create('grammar', colorName: 'fern');
      await repository.setTagsOf('card-1', {grammar});
      await repository.setTagsOfNote('note-1', {grammar});

      final deleted = await repository.delete(grammar);
      expect((await repository.read()).ofNote('note-1'), isEmpty);
      await repository.restore(deleted);

      final tags = await repository.read();
      final restored = tags.all.single;
      expect(tags.notesWith(restored.id), {'note-1'});
      expect(tags.cardsWith(restored.id), {'card-1'});
    });

    test('reads again when notes change, as a deleted note takes its tags '
        'along', () async {
      final grammar = await repository.create('grammar');
      await repository.setTagsOfNote('note-1', {grammar});
      final expectation = expectLater(
        repository.watch().map((tags) => tags.notesWith(grammar)),
        emitsInOrder([
          {'note-1'},
          <String>{},
        ]),
      );
      await Future<void>.delayed(Duration.zero);

      // As the note gateway does when it deletes the note.
      await gateway.deleteNoteTags({
        for (final row in await gateway.noteTags()) row.id,
      });
      noteChanges.add(null);

      await expectation;
    });
  });

  group('Paths', () {
    test('a path gets the tags chosen and loses the others, apart from cards '
        'and notes', () async {
      final grammar = await repository.create('grammar');
      final kana = await repository.create('kana');
      await repository.setTagsOfNote('note-1', {grammar});
      await repository.setTagsOfPath('path-1', {grammar, kana});

      await repository.setTagsOfPath('path-1', {kana});

      final tags = await repository.read();
      expect(tags.ofPath('path-1').map((tag) => tag.id), [kana]);
      expect(tags.pathsWith(grammar), isEmpty);
      expect(tags.notesWith(grammar), {'note-1'});
    });

    test('a folded tag keeps its paths; a deleted one takes them along, and '
        'undoing brings them back', () async {
      final mine = await repository.create('grammar');
      await repository.setTagsOfPath('path-1', {mine});
      gateway
        ..receiveRemoteTag(
          'tag-000',
          encodeTagPayload((name: 'grammar', colorName: 'plum')),
        )
        ..receiveRemotePathTag('remote-1', 'path-2', 'tag-000');
      expect((await repository.read()).pathsWith('tag-000'), {
        'path-1',
        'path-2',
      });

      final deleted = await repository.delete('tag-000');
      expect((await repository.read()).ofPath('path-1'), isEmpty);
      await repository.restore(deleted);

      final tags = await repository.read();
      expect(tags.pathsWith(tags.all.single.id), {'path-1', 'path-2'});
    });

    test('reads again when paths change, as a deleted path takes its tags '
        'along', () async {
      final grammar = await repository.create('grammar');
      await repository.setTagsOfPath('path-1', {grammar});
      final expectation = expectLater(
        repository.watch().map((tags) => tags.pathsWith(grammar)),
        emitsInOrder([
          {'path-1'},
          <String>{},
        ]),
      );
      await Future<void>.delayed(Duration.zero);

      await gateway.deletePathTags({
        for (final row in await gateway.pathTags()) row.id,
      });
      pathChanges.add(null);

      await expectation;
    });
  });

  test('skips a tag this app cannot read, and never folds it', () async {
    gateway.receiveRemoteTag(
      'tag-000',
      encodePayload(tagSchemaVersion + 1, {'name': 'verb', 'color': 'fern'}),
    );
    await repository.create('verb');

    expect(names(await repository.read()), ['verb']);
    expect(gateway.deleted, isEmpty);
  });

  group('Watching', () {
    test('follows changes on this device and from others', () async {
      final watched = repository.watch().map(names);

      final expectation = expectLater(
        watched,
        emitsInOrder([
          <String>[],
          ['verb'],
          ['noun', 'verb'],
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await repository.create('verb');
      gateway.receiveRemoteTag(
        'remote',
        encodeTagPayload((name: 'noun', colorName: 'fern')),
      );
      await expectation;
    });

    test('reads again when cards change, as a deleted card takes its tags '
        'along', () async {
      final verb = await repository.create('verb');
      await repository.setTagsOf('card-1', {verb});
      final watched = repository.watch();
      final expectation = expectLater(
        watched.map((tags) => tags.cardsWith(verb)),
        emitsInOrder([
          {'card-1'},
          <String>{},
        ]),
      );
      await Future<void>.delayed(Duration.zero);

      // As the card gateway does when it deletes the card.
      await gateway.deleteCardTags({
        for (final row in await gateway.cardTags()) row.id,
      });
      cardChanges.add(null);

      await expectation;
    });

    test('a failed read arrives as an error; the next change reads '
        'again', () async {
      gateway.failReads = Exception('disk');
      final watched = repository.watch();
      final expectation = expectLater(
        watched.map(names),
        emitsInOrder([
          emitsError(isException),
          ['verb'],
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      gateway
        ..failReads = null
        ..receiveRemoteTag(
          'remote',
          encodeTagPayload((name: 'verb', colorName: 'fern')),
        );
      await expectation;
    });
  });
}
