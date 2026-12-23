import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';

import '../../../support/fake_review_gateway.dart';

RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

CardContent card(String front, String back) =>
    CardContent(front: text(front), back: text(back));

void main() {
  late FakeCardGateway gateway;
  late CardRepository cards;
  late TagRepository tags;
  late CardDeletions deletions;
  late ReviewRepository reviews;

  setUp(() {
    gateway = FakeCardGateway();
    cards = CardRepository(gateway);
    tags = TagRepository(FakeTagGateway(), cardChanges: cards.changes);
    deletions = CardDeletions(cards, undoWindow: Duration.zero);
    reviews = ReviewRepository(FakeReviewGateway());
  });
  tearDown(() async {
    await reviews.dispose();
    await deletions.dispose();
    await tags.dispose();
    await cards.dispose();
  });

  group('CardListBloc', () {
    test(
      'a card reported or buried shows so, and either is taken back',
      () async {
        final id = await cards.create('japanese', card('猫', 'cat'));
        final bloc = CardListBloc(cards, tags, deletions, reviews, 'japanese')
          ..add(const CardListEventStarted());
        addTearDown(bloc.close);
        Future<CardListStateLoaded> next(
          bool Function(CardListStateLoaded) test,
        ) async => await bloc.stream.firstWhere(
          (state) => state is CardListStateLoaded && test(state),
        ) as CardListStateLoaded;
        final neko = (await next((_) => true)).cards.single;

        bloc.add(CardListEventBuryToggled(neko));
        await next((state) => state.buried.contains(id));
        bloc.add(CardListEventBuryToggled(neko));
        await next((state) => state.buried.isEmpty);

        final report = CardReport(
          category: ReportCategory.typo,
          at: DateTime.utc(2026, 10, 7),
        );
        bloc.add(CardListEventReported(neko, report));
        final reported = await next(
          (state) => state.cards.single.content.report == report,
        );
        bloc.add(CardListEventReported(reported.cards.single, null));
        await next((state) => state.cards.single.content.report == null);
      },
    );

    test('lists the cards and follows every change', () async {
      await cards.create('japanese', card('猫', 'cat'));
      final bloc = CardListBloc(cards, tags, deletions, reviews, 'japanese')
        ..add(const CardListEventStarted());
      addTearDown(bloc.close);

      await expectLater(
        bloc.stream,
        emits(
          isA<CardListStateLoaded>().having(
            (s) => s.cards,
            'cards',
            hasLength(1),
          ),
        ),
      );
      await cards.create('japanese', card('犬', 'dog'));
      await expectLater(
        bloc.stream,
        emits(
          isA<CardListStateLoaded>().having(
            (s) => s.cards,
            'cards',
            hasLength(2),
          ),
        ),
      );
    });
  });

  group('CardListBloc with tags', () {
    late CardListBloc bloc;
    late List<String> ids;

    setUp(() async {
      for (final front in ['猫', '犬', '食べる']) {
        await cards.create('japanese', card(front, ''));
      }
      ids = [for (final card in await cards.cardsOf('japanese')) card.id];
      final noun = await tags.create('noun');
      final verb = await tags.create('verb');
      await tags.create('unused');
      await tags.setTagsOf(ids[0], {noun});
      await tags.setTagsOf(ids[1], {noun});
      await tags.setTagsOf(ids[2], {verb});
      bloc = CardListBloc(cards, tags, deletions, reviews, 'japanese')
        ..add(const CardListEventStarted());
    });
    tearDown(() => bloc.close());

    /// The next state that has the tags read.
    Future<CardListStateLoaded> tagged() async => await bloc.stream.firstWhere(
      (state) => state is CardListStateLoaded && state.tagging.all.isNotEmpty,
    ) as CardListStateLoaded;

    test("shows each card's tags, and offers to filter by those the cards "
        'have', () async {
      final state = await tagged();

      expect(state.tagging.of(ids[2]).map((tag) => tag.name), ['verb']);
      expect(state.tagsInUse.map((tag) => tag.name), ['noun', 'verb']);
      expect(state.shown, hasLength(3));
    });

    test('a tag narrows the list to its cards, and clearing it shows them '
        'all again', () async {
      final noun = (await tagged()).tagging.named('noun')!;

      bloc.add(
        CardListEventFilterChanged((kind: null, tagId: noun.id, states: {})),
      );
      final narrowed = await bloc.stream.first as CardListStateLoaded;
      bloc.add(const CardListEventFilterChanged(noCardFilterChoice));
      final all = await bloc.stream.first as CardListStateLoaded;

      expect(narrowed.filter, noun);
      expect(narrowed.shown.map((card) => card.id), [ids[0], ids[1]]);
      expect(all.shown, hasLength(3));
    });

    test('a deleted tag no longer narrows the list', () async {
      final noun = (await tagged()).tagging.named('noun')!;
      bloc.add(
        CardListEventFilterChanged((kind: null, tagId: noun.id, states: {})),
      );
      await bloc.stream.first;

      await tags.delete(noun.id);
      final state = await bloc.stream.firstWhere(
        (state) =>
            state is CardListStateLoaded && state.tagging.named('noun') == null,
      ) as CardListStateLoaded;

      expect(state.filter, isNull);
      expect(state.shown, hasLength(3));
    });

    // The developer's feedback of 18 Dec 2026 (F23): the card browser's
    // filters.
    test('a kind and states narrow it as the card browser does', () async {
      await tagged();
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.character,
          front: text('食'),
          back: RichContent.empty(),
          meanings: const ['eat'],
        ),
      );
      bloc.add(
        const CardListEventFilterChanged((
          kind: CardBrowserKind.character,
          tagId: null,
          states: {},
        )),
      );
      final characters = await bloc.stream.firstWhere(
        (state) => state is CardListStateLoaded && state.cards.length == 4,
      ) as CardListStateLoaded;
      expect(characters.shown.map((card) => card.content.meanings), [
        ['eat'],
      ]);

      await reviews.record(
        cardId: ids[0],
        rating: Rating.good,
        reviewedAt: clock.now().toUtc(),
        duration: const Duration(seconds: 3),
      );
      bloc.add(
        const CardListEventFilterChanged((
          kind: null,
          tagId: null,
          states: {CardStatus.fresh},
        )),
      );
      final fresh = await bloc.stream.firstWhere(
        (state) => state is CardListStateLoaded && state.schedules.isNotEmpty,
      ) as CardListStateLoaded;
      expect(fresh.shown.map((card) => card.id), isNot(contains(ids[0])));
      expect(fresh.shown, hasLength(3));
    });
  });
}
