import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/data/card_drafts.dart';

CardContent card(String front, String back) => CardContent(
  front: front.isEmpty ? RichContent.empty() : RichContent.plain(front),
  back: back.isEmpty ? RichContent.empty() : RichContent.plain(back),
);

// What the composer can't save yet is kept on the device (ADR 0064).
void main() {
  late FakeCardGateway gateway;
  late CardRepository cards;
  late TagRepository tags;
  late StoredDocument document;
  late CardDrafts drafts;
  late CardComposerBloc bloc;

  setUp(() async {
    gateway = FakeCardGateway();
    cards = CardRepository(gateway);
    tags = TagRepository(FakeTagGateway(), cardChanges: cards.changes);
    document = MemoryDocumentShelf().document('card_drafts.json');
    drafts = CardDrafts(document);
    await drafts.open();
  });
  tearDown(() async {
    await bloc.close();
    await tags.dispose();
    await cards.dispose();
  });

  Future<CardComposerState> until(bool Function(CardComposerState) test) =>
      test(bloc.state)
      ? Future.value(bloc.state)
      : bloc.stream.firstWhere(test);

  Future<CardComposerState> start([String studysetId = 'japanese']) {
    bloc = CardComposerBloc(cards, tags, studysetId, drafts: drafts)
      ..add(const CardComposerEventStarted());
    return until((s) => s.loaded);
  }

  /// The composer closed, and the app started again.
  Future<CardComposerState> again([String studysetId = 'japanese']) async {
    await bloc.close();
    await drafts.flush();
    drafts = CardDrafts(document);
    await drafts.open();
    return await start(studysetId);
  }

  Future<void> idle() => Future<void>.delayed(Duration.zero);

  test('an incomplete new card is there again, not finished, on top, with '
      'its tags; nothing of it is stored', () async {
    final noun = await tags.create('noun');
    await cards.create('japanese', card('猫', 'cat'));
    await start();
    bloc
      ..add(const CardComposerEventDraftAdded('new'))
      ..add(CardComposerEventChanged('new', card('犬', '')))
      ..add(CardComposerEventTagsChanged('new', {noun}))
      ..add(const CardComposerEventLeft('new'));
    await until((s) => s.byId('new')?.status == CardDraftStatus.unfinished);

    final state = await again();

    expect(state.items.first.content, card('犬', ''));
    expect(state.items.first.cardId, isNull);
    expect(state.items.first.tagIds, {noun});
    expect(state.items.first.status, CardDraftStatus.unfinished);
    expect(state.items, hasLength(2));
    expect(await cards.cardsOf('japanese'), hasLength(1));
    expect(await cards.allCards(), hasLength(1));
  });

  test("it isn't shown in another studyset", () async {
    await start();
    bloc
      ..add(const CardComposerEventDraftAdded('new'))
      ..add(CardComposerEventChanged('new', card('犬', '')));
    await until((s) => s.byId('new')?.status == CardDraftStatus.dirty);

    expect((await again('greek')).items, isEmpty);
  });

  test('finished, it is saved once, and kept no longer', () async {
    await start();
    bloc
      ..add(const CardComposerEventDraftAdded('new'))
      ..add(CardComposerEventChanged('new', card('犬', '')));
    await until((s) => s.byId('new')?.status == CardDraftStatus.dirty);
    final id = (await again()).items.single.id;

    bloc
      ..add(CardComposerEventChanged(id, card('犬', 'dog')))
      ..add(CardComposerEventLeft(id));
    await until((s) => s.byId(id)?.status == CardDraftStatus.saved);

    expect(drafts.isEmpty, isTrue);
    final state = await again();
    expect(state.items.single.content, card('犬', 'dog'));
    expect(state.items.single.status, CardDraftStatus.clean);
    expect(await cards.cardsOf('japanese'), hasLength(1));
  });

  test('deleted, emptied or discarded, it is kept no longer; a new card '
      'with nothing in it never is', () async {
    await start();
    for (final id in ['deleted', 'emptied', 'discarded', 'blank']) {
      bloc.add(CardComposerEventDraftAdded(id));
    }
    for (final id in ['deleted', 'emptied', 'discarded']) {
      bloc.add(CardComposerEventChanged(id, card('犬', '')));
    }
    await until(
      (s) => s.byId('discarded')?.status == CardDraftStatus.dirty,
    );
    expect(drafts.newIn('japanese'), hasLength(3));

    bloc
      ..add(const CardComposerEventDeleted('deleted'))
      ..add(const CardComposerEventCleared('emptied'))
      ..add(const CardComposerEventDiscarded('discarded'));
    await until((s) => s.byId('discarded') == null);

    expect(drafts.isEmpty, isTrue);
  });

  test('an incomplete edit of a stored card is there again; the stored card '
      'stays as it was until it is finished', () async {
    final neko = await cards.create('japanese', card('猫', 'cat'));
    await start();
    bloc
      ..add(CardComposerEventChanged(neko, card('猫', '')))
      ..add(CardComposerEventLeft(neko));
    await until((s) => s.byId(neko)?.status == CardDraftStatus.unfinished);

    final state = await again();

    expect(state.byId(neko)!.content, card('猫', ''));
    expect(state.byId(neko)!.status, CardDraftStatus.unfinished);
    expect(
      (await cards.cardsOf('japanese')).single.content,
      card('猫', 'cat'),
    );
    bloc
      ..add(CardComposerEventChanged(neko, card('猫', 'a cat')))
      ..add(CardComposerEventLeft(neko));
    await until((s) => s.byId(neko)?.status == CardDraftStatus.saved);
    expect((await cards.cardsOf('japanese')).single.heads, hasLength(1));
    expect(drafts.isEmpty, isTrue);
  });

  test('an unfinished edit merges with what another device wrote meanwhile, '
      'once finished', () async {
    final neko = await cards.create('japanese', card('猫', 'cat'));
    await start();
    bloc.add(CardComposerEventChanged(neko, card('', 'cat')));
    await until((s) => s.byId(neko)?.status == CardDraftStatus.dirty);
    await bloc.close();
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: neko,
      parents: (await cards.cardsOf('japanese')).single.heads,
      payload: encodeCardPayload(card('猫', 'kitty')),
    );

    await again();
    bloc
      ..add(CardComposerEventChanged(neko, card('ねこ', 'cat')))
      ..add(CardComposerEventLeft(neko));
    await until((s) => s.byId(neko)?.savedHere ?? false);

    final merged = (await cards.cardsOf('japanese')).single;
    expect(merged.content, card('ねこ', 'kitty'));
    expect(merged.hasConflict, isFalse);
  });

  test('an edit of a card deleted meanwhile is not brought back', () async {
    final neko = await cards.create('japanese', card('猫', 'cat'));
    await start();
    bloc.add(CardComposerEventChanged(neko, card('猫', '')));
    await until((s) => s.byId(neko)?.status == CardDraftStatus.dirty);
    await bloc.close();
    await cards.delete((await cards.cardsOf('japanese')).single);

    expect((await again()).items, isEmpty);
    drafts.forgetGone(
      studysets: {'japanese'},
      cards: await cards.allIds(),
    );
    expect(drafts.isEmpty, isTrue);
  });

  group('A card in conflict', () {
    late String neko;

    setUp(() async {
      neko = await cards.create('japanese', card('猫', 'cat'));
      final created = (await cards.cardsOf('japanese')).single;
      await cards.save(created, card('猫', 'a cat'));
      gateway.receiveRemoteRevision(
        id: 'rev-9000',
        cardId: neko,
        parents: created.heads,
        payload: encodeCardPayload(card('猫', 'the cat')),
      );
    });

    test('edited before a version is chosen, is there again with what was '
        'written, and still to settle', () async {
      await start();
      bloc
        ..add(CardComposerEventChanged(neko, card('猫', 'my cat')))
        ..add(CardComposerEventLeft(neko));
      final left = await until(
        (s) => s.byId(neko)?.status == CardDraftStatus.unfinished,
      );
      expect(left.byId(neko)!.unresolved, {CardField.back});

      final draft = (await again()).byId(neko)!;

      expect(draft.content.back, RichContent.plain('my cat'));
      expect(draft.unresolved, {CardField.back});
      expect(draft.written, {CardField.back: RichContent.plain('my cat')});
      expect(
        (await cards.cardsOf('japanese')).single.hasConflict,
        isTrue,
      );
    });

    test('is settled by keeping what the person wrote', () async {
      await start();
      bloc.add(CardComposerEventChanged(neko, card('猫', 'my cat')));
      final draft = (await until(
        (s) => s.byId(neko)?.written.isNotEmpty ?? false,
      )).byId(neko)!;
      bloc
        ..add(
          CardComposerEventVersionChosen(
            neko,
            CardField.back,
            draft.written[CardField.back],
          ),
        )
        ..add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.saved);

      final stored = (await cards.cardsOf('japanese')).single;
      expect(stored.content, card('猫', 'my cat'));
      expect(stored.hasConflict, isFalse);
      expect(drafts.isEmpty, isTrue);
    });

    test('offers nothing written where nothing was', () async {
      final state = await start();

      expect(state.byId(neko)!.unresolved, {CardField.back});
      expect(state.byId(neko)!.written, isEmpty);
      expect(drafts.isEmpty, isTrue);
    });

    test('settled elsewhere meanwhile, asks for no version any more; what '
        'was written merges with it', () async {
      await start();
      bloc.add(CardComposerEventChanged(neko, card('ねこ', 'the cat')));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.dirty);
      await bloc.close();
      final stored = (await cards.cardsOf('japanese')).single;
      await cards.save(stored, card('猫', 'a cat'));

      final draft = (await again()).byId(neko)!;
      expect(draft.unresolved, isEmpty);
      bloc.add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.savedHere ?? false);
      expect(
        (await cards.cardsOf('japanese')).single.content.front,
        RichContent.plain('ねこ'),
      );
    });
  });

  group('A complete card the composer never got to save', () {
    test('is saved as it opens again', () async {
      await start();
      bloc
        ..add(const CardComposerEventDraftAdded('new'))
        ..add(CardComposerEventChanged('new', card('犬', 'dog')));
      await until((s) => s.byId('new')?.status == CardDraftStatus.dirty);
      expect(await cards.cardsOf('japanese'), isEmpty);

      await again();
      await until((s) => s.items.single.status == CardDraftStatus.saved);

      expect(
        (await cards.cardsOf('japanese')).single.content,
        card('犬', 'dog'),
      );
      expect(drafts.isEmpty, isTrue);
    });

    test('is saved without tags deleted meanwhile', () async {
      final noun = await tags.create('noun');
      await start();
      bloc
        ..add(const CardComposerEventDraftAdded('new'))
        ..add(CardComposerEventChanged('new', card('犬', 'dog')))
        ..add(CardComposerEventTagsChanged('new', {noun}));
      await until((s) => s.byId('new')?.tagIds.isNotEmpty ?? false);
      await bloc.close();
      await tags.delete(noun);

      await again();
      await until((s) => s.items.single.status == CardDraftStatus.saved);

      expect((await tags.read()).of(bloc.state.items.single.cardId!), isEmpty);
    });

    test('as its save is still on its way, is neither offered again nor '
        'saved twice, and is kept until it is stored', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      await start();
      gateway.holdRevisions = Completer();
      bloc
        ..add(CardComposerEventChanged(neko, card('猫', 'a cat')))
        ..add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.saving);
      await bloc.close();

      // The composer opened again meanwhile.
      final state = await start();
      expect(state.byId(neko)!.status, CardDraftStatus.clean);
      expect(state.byId(neko)!.content, card('猫', 'a cat'));
      expect(drafts.isEmpty, isFalse);

      gateway.holdRevisions!.complete();
      while (!drafts.isEmpty) {
        await idle();
      }
      final stored = (await cards.cardsOf('japanese')).single;
      expect(stored.content, card('猫', 'a cat'));
      expect(stored.hasConflict, isFalse);
    });

    test('whose save failed is offered again', () async {
      final neko = await cards.create('japanese', card('猫', 'cat'));
      await start();
      gateway.failNextRevision = Exception('full');
      bloc
        ..add(CardComposerEventChanged(neko, card('猫', 'a cat')))
        ..add(CardComposerEventLeft(neko));
      await until((s) => s.byId(neko)?.status == CardDraftStatus.failed);

      await again();
      await until((s) => s.byId(neko)?.status == CardDraftStatus.saved);
      expect(
        (await cards.cardsOf('japanese')).single.content,
        card('猫', 'a cat'),
      );
    });
  });

  group('A new card whose saving the end of the app cut off', () {
    Future<void> cutOff(CardContent content) async {
      await start();
      final id = bloc.newDraftId();
      bloc
        ..add(CardComposerEventDraftAdded(id))
        ..add(CardComposerEventChanged(id, card('犬', 'dog')));
      await until((s) => s.byId(id)?.status == CardDraftStatus.dirty);
      if (content != card('犬', 'dog')) {
        bloc.add(CardComposerEventChanged(id, content));
        await until((s) => s.byId(id)?.content == content);
      }
      await bloc.close();
      // Stored, but the document never learnt of it.
      await cards.create('japanese', card('犬', 'dog'), id: id);
    }

    test('is there once, as stored', () async {
      await cutOff(card('犬', 'dog'));

      final state = await again();
      await idle();

      expect(state.items.single.content, card('犬', 'dog'));
      expect(bloc.state.items, hasLength(1));
      expect(await cards.allCards(), hasLength(1));
      expect(drafts.isEmpty, isTrue);
    });

    test('is there once, with what was written since', () async {
      await cutOff(card('犬', 'a dog'));

      await again();
      await until((s) => s.items.single.status == CardDraftStatus.saved);

      final stored = (await cards.cardsOf('japanese')).single;
      expect(stored.content, card('犬', 'a dog'));
      expect(stored.hasConflict, isFalse);
    });
  });

  test('a new card whose saving failed halfway is there once, also as it is '
      'saved again', () async {
    await start();
    final id = bloc.newDraftId();
    gateway.failNextRevision = Exception('full');
    bloc
      ..add(CardComposerEventDraftAdded(id))
      ..add(CardComposerEventChanged(id, card('犬', 'dog')))
      ..add(CardComposerEventLeft(id));
    await until((s) => s.byId(id)?.status == CardDraftStatus.failed);
    bloc.add(CardComposerEventLeft(id));
    await until((s) => s.byId(id)?.status == CardDraftStatus.saved);
    await idle();

    expect(bloc.state.items, hasLength(1));
    expect(await cards.allCards(), hasLength(1));
    expect((await cards.cardsOf('japanese')).single.id, id);
  });

  test('an unfinished card stays so while it is written on, and no longer '
      'once it has everything', () async {
    await start();
    bloc
      ..add(const CardComposerEventDraftAdded('new'))
      ..add(CardComposerEventChanged('new', card('犬', '')));
    await until((s) => s.byId('new')?.status == CardDraftStatus.dirty);
    bloc.add(const CardComposerEventLeft('new'));
    await until((s) => s.byId('new')?.status == CardDraftStatus.unfinished);
    expect(bloc.state.byId('new')!.content.gap, CardGap.back);

    bloc.add(CardComposerEventChanged('new', card('犬だ', '')));
    await until((s) => s.byId('new')?.content == card('犬だ', ''));
    expect(bloc.state.byId('new')!.status, CardDraftStatus.unfinished);
    bloc.add(CardComposerEventChanged('new', card('犬だ', 'dog')));
    await until((s) => s.byId('new')?.status == CardDraftStatus.dirty);
    await idle();
  });

  test('without a place to keep them, it says so', () async {
    bloc = CardComposerBloc(cards, tags, 'japanese')
      ..add(const CardComposerEventStarted());
    await until((s) => s.loaded);

    expect(await bloc.keepUnsaved(), isFalse);
  });
}
