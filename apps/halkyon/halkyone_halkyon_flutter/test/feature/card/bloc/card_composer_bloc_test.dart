import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';

RichContent text(String text) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {'insert': text},
          ],
        },
      },
    ],
  },
});

CardContent card(String front, String back) =>
    CardContent(front: text(front), back: text(back));

void main() {
  late FakeCardGateway gateway;
  late CardRepository cards;
  late TagRepository tags;
  late CardComposerBloc bloc;

  setUp(() {
    gateway = FakeCardGateway();
    cards = CardRepository(gateway);
    tags = TagRepository(FakeTagGateway(), cardChanges: cards.changes);
  });
  tearDown(() async {
    await bloc.close();
    await tags.dispose();
    await cards.dispose();
  });

  void start() =>
      bloc = CardComposerBloc(cards, tags, 'japanese')
        ..add(const CardComposerEventStarted());

  /// The next state (or the current one) [test] holds for.
  Future<CardComposerState> until(bool Function(CardComposerState) test) {
    if (test(bloc.state)) {
      return Future.value(bloc.state);
    }
    return bloc.stream.firstWhere(test);
  }

  Future<CardComposerState> loaded() => until((s) => s.loaded);

  test('holds the stored cards in order, with their tags', () async {
    final neko = await cards.create('japanese', card('猫', 'cat'));
    await cards.create('japanese', card('犬', 'dog'));
    final noun = await tags.create('noun');
    await tags.setTagsOf(neko, {noun});
    start();

    final state = await until(
      (s) => s.loaded && (s.byId(neko)?.tagIds.isNotEmpty ?? false),
    );

    expect(
      [for (final draft in state.items) draft.content.front],
      [
        text('猫'),
        text('犬'),
      ],
    );
    expect(state.byId(neko)!.tagIds, {noun});
    expect(state.byId(neko)!.status, CardDraftStatus.clean);
  });

  group('A new card', () {
    test('goes on top, and is saved once left complete, then held only '
        'once', () async {
      await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();

      bloc
        ..add(const CardComposerEventDraftAdded('new'))
        ..add(CardComposerEventChanged('new', card('犬', '')));
      final incomplete = await until(
        (s) => s.byId('new')?.status == CardDraftStatus.dirty,
      );
      expect(incomplete.items.first.id, 'new');
      bloc.add(const CardComposerEventLeft('new'));
      expect(gateway.written, hasLength(1));

      bloc
        ..add(CardComposerEventChanged('new', card('犬', 'dog')))
        ..add(const CardComposerEventLeft('new'));
      final saved = await until(
        (s) =>
            s.byId('new')?.status == CardDraftStatus.saved &&
            s.existing.length == 1,
      );

      expect(gateway.written, hasLength(2));
      expect(saved.items, hasLength(2));
      expect(saved.saving, CardComposerSaving.saved);
      expect((await cards.cardsOf('japanese')).last.content, card('犬', 'dog'));
    });

    test('keeps only the fields of its type when saved', () async {
      start();
      await loaded();

      bloc
        ..add(const CardComposerEventDraftAdded('new'))
        ..add(
          CardComposerEventChanged(
            'new',
            card('食べる', 'leftover back').copyWith(
              type: CardType.vocabulary,
              meanings: const ['to eat'],
            ),
          ),
        )
        ..add(const CardComposerEventLeft('new'));
      await until((s) => s.byId('new')?.status == CardDraftStatus.saved);

      final stored = decodeCardPayload(gateway.written.single.payload);
      expect(stored.back, RichContent.empty());
      expect(stored.meanings, ['to eat']);
    });

    test('takes the type of the card before it, and what is pinned', () async {
      final noun = await tags.create('noun');
      start();
      await loaded();
      bloc
        ..add(const CardComposerEventDraftAdded('first'))
        ..add(
          CardComposerEventChanged(
            'first',
            card('食べる', 'to eat').copyWith(type: CardType.vocabulary),
          ),
        )
        ..add(CardComposerEventTagsChanged('first', {noun}))
        ..add(const CardComposerEventPinToggled(CardPin.tags))
        ..add(const CardComposerEventDraftAdded('second', after: 'first'));

      final state = await until((s) => s.byId('second') != null);

      final second = state.byId('second')!;
      expect(second.content.type, CardType.vocabulary);
      expect(second.content.front, RichContent.empty());
      expect(second.tagIds, {noun});
      expect(state.items.first.id, 'second');
    });

    test(
      'an untouched one is clean and nothing to lose, of any type',
      () async {
        start();
        await loaded();

        bloc
          ..add(const CardComposerEventDraftAdded('new'))
          ..add(
            CardComposerEventChanged(
              'new',
              CardContent.empty().copyWith(type: CardType.vocabulary),
            ),
          );
        final state = await until(
          (s) => s.byId('new')?.content.type == CardType.vocabulary,
        );

        expect(state.byId('new')!.status, CardDraftStatus.clean);
        expect(state.unsaved, 0);
      },
    );
  });

  group('A stored card', () {
    test('saves an edit as a new revision once left', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();

      bloc
        ..add(CardComposerEventChanged(neko, card('猫', 'a cat')))
        ..add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.saved);

      expect(gateway.written, hasLength(2));
      expect(
        (await cards.cardsOf('japanese')).single.content,
        card('猫', 'a cat'),
      );
    });

    test('left unchanged, stores nothing', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();

      bloc.add(CardComposerEventLeft(neko));
      await Future<void>.delayed(Duration.zero);

      expect(gateway.written, hasLength(1));
    });

    test('with only its tags changed, stores them and no revision', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      final noun = await tags.create('noun');
      start();
      await loaded();

      bloc
        ..add(CardComposerEventTagsChanged(neko, {noun}))
        ..add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.saved);

      expect(gateway.written, hasLength(1));
      expect((await tags.read()).cardsWith(noun), {neko});
    });

    test('an incomplete one still saves its tags, and only them', () async {
      final neko = await cards.create('japanese', card('猫', ''));
      final noun = await tags.create('noun');
      start();
      await loaded();

      bloc
        ..add(CardComposerEventTagsChanged(neko, {noun}))
        ..add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.saved);

      expect(gateway.written, hasLength(1));
      expect((await tags.read()).cardsWith(noun), {neko});
    });

    test('a failed save says so, and leaving again tries anew', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();
      gateway.failWrites = Exception('disk');

      bloc
        ..add(CardComposerEventChanged(neko, card('猫', 'a cat')))
        ..add(CardComposerEventLeft(neko));
      final failed = await until(
        (s) => s.byId(neko)?.status == CardDraftStatus.failed,
      );
      expect(failed.saving, CardComposerSaving.failed);
      expect(failed.unsaved, 1);

      gateway.failWrites = null;
      bloc.add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.saved);
    });

    test('changed differently on two devices waits for a version of every '
        'field in conflict, and saving settles it', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      final stored = (await cards.cardsOf('japanese')).single;
      await cards.save(stored, card('猫', 'a cat'));
      gateway.receiveRemoteRevision(
        id: 'rev-9000',
        cardId: neko,
        parents: stored.heads,
        payload: encodeCardPayload(card('猫', 'the cat')),
      );
      start();
      final conflicted = await until(
        (s) => s.byId(neko)?.conflicts.isNotEmpty ?? false,
      );
      expect(conflicted.byId(neko)!.unresolved, {CardField.back});
      expect(conflicted.byId(neko)!.canSave, isFalse);

      bloc
        ..add(
          CardComposerEventVersionChosen(neko, CardField.back, text('a cat')),
        )
        ..add(CardComposerEventLeft(neko));
      await until(
        (s) =>
            s.byId(neko)?.status == CardDraftStatus.saved &&
            s.byId(neko)!.conflicts.isEmpty,
      );

      final resolved = (await cards.cardsOf('japanese')).single;
      expect(resolved.hasConflict, isFalse);
      expect(resolved.content.back, text('a cat'));
    });

    test('takes changes from another device unless the person changed '
        'it', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();
      final stored = (await cards.cardsOf('japanese')).single;

      gateway.receiveRemoteRevision(
        id: 'rev-9000',
        cardId: neko,
        parents: stored.heads,
        payload: encodeCardPayload(card('猫', 'kitty')),
      );

      final state = await until(
        (s) => s.byId(neko)?.content == card('猫', 'kitty'),
      );
      expect(state.byId(neko)!.status, CardDraftStatus.clean);
    });

    test('keeps an explanation and a hint just added, still empty, while '
        'the stored card comes again (the window left and come back to, '
        "another device's change; the developer's, 1 Dec 2026)", () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();
      final stored = (await cards.cardsOf('japanese')).single;
      final added = card('猫', 'cat')
          .withField(CardField.explanation, RichContent.empty())
          .copyWith(hints: [RichContent.empty()]);

      bloc
        ..add(CardComposerEventChanged(neko, added))
        ..add(CardComposerEventLeft(neko));
      await Future<void>.delayed(Duration.zero);
      gateway.receiveRemoteRevision(
        id: 'rev-9000',
        cardId: neko,
        parents: stored.heads,
        payload: encodeCardPayload(card('猫', 'kitty')),
      );

      final state = await until(
        (s) => s.byId(neko)?.content.back == text('kitty'),
      );
      final content = state.byId(neko)!.content;
      expect(content.explanation, RichContent.empty());
      expect(content.hints, [RichContent.empty()]);
      expect(gateway.written, hasLength(1), reason: 'nothing blank saved');
    });

    test('keeps what another device changed meanwhile in a side the person '
        'left alone', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();
      final stored = (await cards.cardsOf('japanese')).single;

      bloc.add(CardComposerEventChanged(neko, card('ねこ', 'cat')));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.dirty);
      gateway.receiveRemoteRevision(
        id: 'rev-9000',
        cardId: neko,
        parents: stored.heads,
        payload: encodeCardPayload(card('猫', 'kitty')),
      );
      await until((s) => s.byId(neko)?.saved == card('猫', 'kitty'));
      bloc.add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.content == card('ねこ', 'kitty'));

      final merged = (await cards.cardsOf('japanese')).single;
      expect(merged.content, card('ねこ', 'kitty'));
      expect(merged.hasConflict, isFalse);
    });

    test('a side both changed meanwhile becomes a conflict, never '
        'overwritten', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();
      final stored = (await cards.cardsOf('japanese')).single;

      bloc.add(CardComposerEventChanged(neko, card('猫', 'a cat')));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.dirty);
      gateway.receiveRemoteRevision(
        id: 'rev-9000',
        cardId: neko,
        parents: stored.heads,
        payload: encodeCardPayload(card('猫', 'kitty')),
      );
      await until((s) => s.byId(neko)?.saved == card('猫', 'kitty'));
      bloc.add(CardComposerEventLeft(neko));
      final conflicted = await until(
        (s) => s.byId(neko)?.conflicts.isNotEmpty ?? false,
      );

      expect(conflicted.byId(neko)!.conflicts, {
        CardField.back: [text('a cat'), text('kitty')],
      });
      expect(
        (await cards.cardsOf('japanese')).single.conflicts[CardField.back],
        [text('a cat'), text('kitty')],
      );
    });

    test('builds an edit made while saving on that save, not beside '
        'it', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      start();
      await loaded();

      bloc
        ..add(CardComposerEventChanged(neko, card('猫', 'a cat')))
        ..add(CardComposerEventLeft(neko))
        ..add(CardComposerEventChanged(neko, card('猫', 'the cat')));
      await until(
        (s) =>
            s.byId(neko)?.savedHere == true &&
            s.byId(neko)?.status == CardDraftStatus.dirty,
      );
      bloc.add(CardComposerEventLeft(neko));
      await until(
        (s) =>
            s.byId(neko)?.status == CardDraftStatus.saved &&
            s.byId(neko)?.saved == card('猫', 'the cat'),
      );

      final stored = (await cards.cardsOf('japanese')).single;
      expect(stored.hasConflict, isFalse);
      expect(stored.heads, hasLength(1));
      expect(stored.content, card('猫', 'the cat'));
    });

    test('builds an edit made while a new card is created on that '
        'card', () async {
      start();
      await loaded();

      bloc
        ..add(const CardComposerEventDraftAdded('new'))
        ..add(CardComposerEventChanged('new', card('犬', 'dog')))
        ..add(const CardComposerEventLeft('new'))
        ..add(CardComposerEventChanged('new', card('犬', 'a dog')));
      await until(
        (s) =>
            s.byId('new')?.savedHere == true &&
            s.byId('new')?.status == CardDraftStatus.dirty,
      );
      bloc.add(const CardComposerEventLeft('new'));
      await until(
        (s) =>
            s.byId('new')?.status == CardDraftStatus.saved &&
            s.byId('new')?.saved == card('犬', 'a dog'),
      );

      final stored = (await cards.cardsOf('japanese')).single;
      expect(stored.hasConflict, isFalse);
      expect(stored.heads, hasLength(1));
      expect(stored.content, card('犬', 'a dog'));
    });
  });

  test('a duplicate copies content and tags as a new card', () async {
    final neko = await cards.create('japanese', card('猫', 'cat'));
    start();
    await loaded();

    bloc.add(CardComposerEventDuplicated(neko, 'copy'));
    final state = await until((s) => s.byId('copy') != null);

    expect(state.items.first.id, 'copy');
    expect(state.byId('copy')!.content, card('猫', 'cat'));
    expect(state.byId('copy')!.status, CardDraftStatus.dirty);
  });

  group('A word looked up', () {
    CardContent word(String headword) => card(
      headword,
      '',
    ).copyWith(type: CardType.vocabulary, meanings: const ['a meaning']);

    Future<Set<String>> namesOf(CardDraft draft) async {
      final tagging = await tags.read();
      return {
        for (final id in draft.tagIds) tagging.byId(id)!.name,
        ...draft.newTagNames,
      };
    }

    test("fills the card and gives it the word's tags: those that exist at "
        'once, the others made when it is saved', () async {
      final noun = await tags.create('Noun');
      start();
      await loaded();

      bloc
        ..add(const CardComposerEventDraftAdded('new'))
        ..add(
          CardComposerEventLookedUp('new', word('食べる'), const [
            'JLPT-N5',
            'Verb',
            'Noun',
          ]),
        );
      // Once the tags are read, the one that exists is the card's own.
      final state = await until(
        (s) =>
            s.byId('new')?.content.front == text('食べる') &&
            s.byId('new')!.tagIds.isNotEmpty,
      );

      final draft = state.byId('new')!;
      expect(draft.tagIds, {noun});
      expect(draft.newTagNames, ['JLPT-N5', 'Verb']);
      expect((await tags.read()).named('Verb'), isNull);

      bloc.add(const CardComposerEventLeft('new'));
      final saved = await until(
        (s) => s.byId('new')?.status == CardDraftStatus.saved,
      );
      final tagging = await tags.read();
      expect(
        {for (final tag in tagging.of(saved.byId('new')!.cardId!)) tag.name},
        {'JLPT-N5', 'Verb', 'Noun'},
      );
      expect(saved.byId('new')!.newTagNames, isEmpty);
    });

    test("again replaces the tags a word brings and keeps the person's "
        'own; the word replaced leaves no tag behind', () async {
      final mine = await tags.create('Food');
      final verb = await tags.create('Verb');
      start();
      await loaded();
      bloc
        ..add(const CardComposerEventDraftAdded('new'))
        ..add(CardComposerEventTagsChanged('new', {mine}))
        ..add(
          CardComposerEventLookedUp('new', word('食べる'), const [
            'JLPT-N5',
            'Verb',
          ]),
        )
        ..add(CardComposerEventLookedUp('new', word('寿司'), const ['Noun']));
      final state = await until(
        (s) =>
            s.byId('new')?.content.front == text('寿司') &&
            s.tagging.all.length == 2,
      );

      expect(state.byId('new')!.tagIds, {mine});
      expect(await namesOf(state.byId('new')!), {'Food', 'Noun'});
      expect((await tags.read()).named('JLPT-N5'), isNull);
      expect(state.byId('new')!.tagIds, isNot(contains(verb)));
    });

    test('with tags pinned, the next card keeps the tags but takes the '
        "next word's level and class", () async {
      final mine = await tags.create('Lesson 3');
      start();
      await loaded();
      bloc
        ..add(const CardComposerEventDraftAdded('first'))
        ..add(CardComposerEventTagsChanged('first', {mine}))
        ..add(
          CardComposerEventLookedUp('first', word('寿司'), const [
            'JLPT-N5',
            'Noun',
          ]),
        )
        ..add(const CardComposerEventPinToggled(CardPin.tags))
        ..add(const CardComposerEventDraftAdded('second', after: 'first'))
        ..add(
          CardComposerEventLookedUp('second', word('走る'), const [
            'JLPT-N3',
            'Verb',
          ]),
        );
      final state = await until(
        (s) =>
            s.byId('second')?.content.front == text('走る') &&
            s.tagging.all.isNotEmpty,
      );

      expect(await namesOf(state.byId('second')!), {
        'Lesson 3',
        'JLPT-N3',
        'Verb',
      });
    });
  });

  test('clearing empties the fields and keeps the type', () async {
    start();
    await loaded();
    bloc
      ..add(const CardComposerEventDraftAdded('new'))
      ..add(
        CardComposerEventChanged(
          'new',
          card('食べる', '').copyWith(type: CardType.vocabulary),
        ),
      )
      ..add(const CardComposerEventCleared('new'));

    final state = await until(
      (s) =>
          s.byId('new')?.content.type == CardType.vocabulary &&
          s.byId('new')!.content.front == RichContent.empty(),
    );

    expect(state.byId('new')!.status, CardDraftStatus.clean);
  });

  test('deleting drops a new card, and deletes a stored one', () async {
    final neko = await cards.create('japanese', card('猫', 'cat'));
    start();
    await loaded();

    bloc
      ..add(const CardComposerEventDraftAdded('new'))
      ..add(const CardComposerEventDeleted('new'))
      ..add(CardComposerEventDeleted(neko));
    await until((s) => s.items.isEmpty);
    // The list empties at once; the stored card goes after.
    await pumpEventQueue();

    expect(await cards.cardsOf('japanese'), isEmpty);
    expect(gateway.deletions, ['blank $neko', 'delete $neko']);
  });

  test('a card written from a PDF knows its page, waits for its chapter '
      'tag by name, and takes text sent to its front and answer', () async {
    start();
    await loaded();

    bloc
      ..add(
        const CardComposerEventDraftAdded(
          'new',
          source: (pdfId: 'grammar', page: 5),
          tagNames: ['Particles'],
        ),
      )
      ..add(
        const CardComposerEventTextAdded(
          'new',
          text: 'は marks',
          toAnswer: false,
        ),
      )
      ..add(
        const CardComposerEventTextAdded(
          'new',
          text: 'the topic',
          toAnswer: true,
        ),
      );
    final draft = (await until(
      (s) => s.byId('new')?.content.back.plainText == 'the topic',
    )).byId('new')!;
    expect(draft.content.front.plainText, 'は marks');
    expect(draft.content.source, (pdfId: 'grammar', page: 5));
    expect(draft.newTagNames, ['Particles']);

    bloc.add(const CardComposerEventLeft('new'));
    final saved = await until(
      (s) => s.byId('new')?.status == CardDraftStatus.saved,
    );
    final stored = (await cards.cardsOf('japanese')).single;
    expect(stored.content.source, (pdfId: 'grammar', page: 5));
    expect((await tags.read()).of(stored.id).single.name, 'Particles');
    // Held by its draft alone, never also among the stored cards.
    expect(saved.items.where((d) => d.cardId == stored.id), hasLength(1));
  });

  test('text for the answer goes where the kind of card keeps it', () {
    final base = card('猫', '');
    expect(
      base.withTextAdded('cat', toAnswer: true).back.plainText,
      'cat',
    );
    final word = CardContent(
      front: text('猫'),
      back: RichContent.empty(),
      type: CardType.vocabulary,
      meanings: const ['cat'],
    );
    expect(
      word.withTextAdded('feline\nanimal', toAnswer: true).meanings,
      ['cat', 'feline animal'],
    );
    final choice = CardContent(
      front: text('猫'),
      back: RichContent.empty(),
      type: CardType.multipleChoice,
      answers: [
        CardAnswer(content: text('dog')),
        CardAnswer(content: RichContent.empty(), correct: true),
      ],
    );
    expect(
      choice.withTextAdded('cat', toAnswer: true).answers[1].content.plainText,
      'cat',
    );
  });

  test('discarding drops a new card, and takes a stored one back to how '
      'it is stored', () async {
    final neko = await cards.create('japanese', card('猫', 'cat'));
    start();
    await loaded();

    bloc
      ..add(const CardComposerEventDraftAdded('new'))
      ..add(CardComposerEventChanged(neko, card('猫', 'kitten')))
      ..add(const CardComposerEventDiscarded('new'))
      ..add(CardComposerEventDiscarded(neko));
    final state = await until(
      (s) =>
          s.byId('new') == null &&
          s.byId(neko)?.content.back.plainText == 'cat',
    );

    expect(state.byId(neko)!.isDirty, isFalse);
    expect(await cards.cardsOf('japanese'), hasLength(1));
  });
}
