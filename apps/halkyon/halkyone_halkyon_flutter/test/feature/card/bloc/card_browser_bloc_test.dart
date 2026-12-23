import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_browser_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';

import '../../../support/fake_review_gateway.dart';

CardContent word(String front, String reading, String meaning) => CardContent(
  type: CardType.vocabulary,
  front: RichContent.plain(front),
  back: RichContent.empty(),
  reading: reading,
  meanings: [meaning],
);

CardContent card(String front, String back) =>
    CardContent(front: RichContent.plain(front), back: RichContent.plain(back));

void main() {
  late CardRepository cards;
  late TagRepository tags;
  late ReviewRepository reviews;
  late CardDeletions deletions;
  late CardBrowserBloc bloc;
  late FakeCardGateway cardGateway;

  setUp(() {
    cardGateway = FakeCardGateway();
    cards = CardRepository(cardGateway);
    tags = TagRepository(FakeTagGateway(), cardChanges: cards.changes);
    reviews = ReviewRepository(FakeReviewGateway());
    deletions = CardDeletions(cards);
  });
  tearDown(() async {
    await bloc.close();
    await deletions.dispose();
    await tags.dispose();
    await reviews.dispose();
    await cards.dispose();
  });

  void start([List<String> studysets = const ['japanese']]) =>
      bloc = CardBrowserBloc(cards, tags, reviews, deletions, studysets)
        ..add(const CardBrowserEventStarted());

  Future<CardBrowserState> until(bool Function(CardBrowserState) test) =>
      test(bloc.state)
      ? Future.value(bloc.state)
      : bloc.stream.firstWhere(test);

  List<String> fronts(CardBrowserState state) => [
    for (final each in state.shown) each.card.content.front.plainText.trim(),
  ];

  test('a search finds cards by their front, reading (katakana as '
      'hiragana, romaji for kana), meanings and tags', () async {
    final taberu = await cards.create('japanese', word('食べる', 'たべる', 'to eat'));
    await cards.create('japanese', word('テレビ', 'てれび', 'television'));
    await cards.create('japanese', card('hola', 'hello'));
    await tags.setTagsOf(taberu, {await tags.create('Verb')});
    start();
    await until((s) => s.loaded && s.cards.length == 3);

    Future<List<String>> search(String query) async {
      bloc.add(CardBrowserEventQueryChanged(query));
      return fronts(await until((s) => s.filter.query == query));
    }

    expect(await search('たべ'), ['食べる']);
    expect(await search('taberu'), ['食べる']);
    expect(await search('テレ'), ['テレビ']);
    expect(await search('TELEVISION'), ['テレビ']);
    expect(await search('verb'), ['食べる']);
    expect(await search('hello'), ['hola']);
    expect(await search(''), hasLength(3));
  });

  test('filters by kind and state, and sorts', () async {
    await cards.create('japanese', word('猫', 'ねこ', 'cat'));
    final studied = await cards.create('japanese', card('b', 'b'));
    await cards.create('japanese', word('犬', 'いぬ', 'dog'));
    await reviews.record(
      cardId: studied,
      rating: Rating.easy,
      reviewedAt: DateTime.utc(2026, 1, 2),
      duration: Duration.zero,
    );
    start();
    await until((s) => s.loaded && s.cards.length == 3);

    bloc.add(
      const CardBrowserEventFilterChanged(kind: CardBrowserKind.vocabulary),
    );
    expect(
      fronts(await until((s) => s.filter.kind == CardBrowserKind.vocabulary)),
      ['猫', '犬'],
    );
    bloc.add(const CardBrowserEventSortChanged(CardBrowserSort.alphabetical));
    expect(
      fronts(
        await until((s) => s.sort == CardBrowserSort.alphabetical),
      ),
      ['犬', '猫'],
    );

    bloc.add(const CardBrowserEventFilterChanged(states: {CardStatus.fresh}));
    final fresh = await until((s) => s.filter.states.isNotEmpty);
    expect(fronts(fresh), ['犬', '猫']);
    bloc.add(const CardBrowserEventFilterChanged(states: {CardStatus.due}));
    expect(
      fronts(await until((s) => s.filter.states.contains(CardStatus.due))),
      ['b'],
    );
    bloc.add(const CardBrowserEventFiltersCleared());
    expect(await until((s) => !s.isFiltered), isA<CardBrowserState>());
  });

  test('chooses cards one by one or as a range, and moves, tags, untags and '
      'starts them afresh all at once', () async {
    final ids = [
      for (final front in ['a', 'b', 'c', 'd'])
        await cards.create('japanese', card(front, front)),
    ];
    final lesson = await tags.create('Lesson 1');
    start();
    await until((s) => s.loaded && s.cards.length == 4);

    bloc
      ..add(const CardBrowserEventSelectingToggled())
      ..add(CardBrowserEventCardSelected(ids[0]))
      ..add(CardBrowserEventCardSelected(ids[2], range: true));
    final chosen = await until((s) => s.selected.length == 3);
    expect(chosen.selected, {ids[0], ids[1], ids[2]});

    bloc.add(CardBrowserEventTagsAdded({lesson}));
    await until(
      (s) => s.cards.where((each) => each.tags.isNotEmpty).length == 3,
    );
    bloc.add(CardBrowserEventTagsRemoved({lesson}));
    await until((s) => s.cards.every((each) => each.tags.isEmpty));

    await reviews.record(
      cardId: ids[1],
      rating: Rating.easy,
      reviewedAt: DateTime.utc(2026, 1, 2),
      duration: Duration.zero,
    );
    bloc.add(const CardBrowserEventProgressReset());
    await until(
      (s) => s.cards.every((each) => each.schedule?.isNew ?? true),
    );

    bloc.add(const CardBrowserEventMoved('kana'));
    final moved = await until((s) => s.cards.length == 1);
    expect(moved.selected, isEmpty);
    // Shown moved at once; written a moment after.
    await pumpEventQueue();
    expect(
      [for (final each in await cards.cardsOf('kana')) each.id],
      [ids[0], ids[1], ids[2]],
    );
  });

  group('cards moved', () {
    late List<String> ids;

    setUp(() async {
      ids = [
        for (final front in ['a', 'b', 'c'])
          await cards.create('japanese', card(front, 'x')),
      ];
    });

    void moveFirstTwo(String into) => bloc
      ..add(const CardBrowserEventSelectingToggled())
      ..add(CardBrowserEventCardSelected(ids[0]))
      ..add(CardBrowserEventCardSelected(ids[1]))
      ..add(CardBrowserEventMoved(into));

    test('elsewhere leave at once, before they are written, and are '
        'written together', () async {
      start();
      await until((s) => s.loaded && s.cards.length == 3);
      final hold = cardGateway.holdMoves = Completer<void>();

      moveFirstTwo('kana');
      final moving = await until((s) => s.cards.length == 1);
      expect(fronts(moving), ['c']);
      expect(cardGateway.moves, 0, reason: 'not written yet');

      hold.complete();
      await pumpEventQueue();
      expect(cardGateway.moves, 1);
      expect(
        [for (final each in await cards.cardsOf('kana')) each.id],
        [
          ids[0],
          ids[1],
        ],
      );
      expect(fronts(bloc.state), ['c']);
    });

    test('into a studyset the browser shows go there at once', () async {
      start(['japanese', 'kana']);
      await until((s) => s.loaded && s.cards.length == 3);
      cardGateway.holdMoves = Completer<void>();

      moveFirstTwo('kana');
      final moving = await until(
        (s) => s.cards.where((each) => each.studysetId == 'kana').length == 2,
      );
      expect(fronts(moving), ['c', 'a', 'b']);
    });

    test('that fail to move are where they were again, and the failure '
        'counted for the screen to say', () async {
      start();
      await until((s) => s.loaded && s.cards.length == 3);
      final hold = cardGateway.holdMoves = Completer<void>();
      cardGateway.failMoves = Exception('disk full');

      moveFirstTwo('kana');
      await until((s) => s.cards.length == 1);
      hold.complete();

      await until((s) => s.moveFailures == 1);
      await until((s) => s.cards.length == 3);
      expect(fronts(bloc.state), ['a', 'b', 'c']);
      expect(await cards.cardsOf('kana'), isEmpty);
    });
  });

  test('a studyset and those inside it are browsed together, in tree '
      'order', () async {
    await cards.create('japanese', card('top', 'x'));
    await cards.create('kana', card('inside', 'x'));
    start(['japanese', 'kana']);

    final state = await until((s) => s.loaded && s.cards.length == 2);
    expect(fronts(state), ['top', 'inside']);
    expect(state.shown.last.studysetId, 'kana');
  });

  test('a card whose deletion waits leaves the browser and the '
      'selection', () async {
    final gone = await cards.create('japanese', card('gone', 'x'));
    await cards.create('japanese', card('stays', 'x'));
    start();
    await until((s) => s.loaded && s.cards.length == 2);
    bloc
      ..add(const CardBrowserEventSelectingToggled())
      ..add(CardBrowserEventCardSelected(gone));
    await until((s) => s.selected.isNotEmpty);

    deletions.delete(gone);
    final state = await until((s) => s.cards.length == 1);

    expect(state.selected, isEmpty);
  });
}
