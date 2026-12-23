import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// A [FakeCardGateway] counting how often it reads a studyset's cards.
class _CountingCardGateway() extends FakeCardGateway {
  int reads = 0;
  int wholeReads = 0;

  @override
  Future<List<CardRow>> cardsOf(String studysetId) {
    reads++;
    return super.cardsOf(studysetId);
  }

  @override
  Future<List<CardStampRow>> allCards() {
    wholeReads++;
    return super.allCards();
  }
}

RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

CardContent card(String front, String back) =>
    CardContent(front: text(front), back: text(back));

void main() {
  late FakeCardGateway gateway;
  late CardRepository repository;

  setUp(() {
    gateway = FakeCardGateway();
    repository = CardRepository(gateway);
  });
  tearDown(() => repository.dispose());

  Iterable<String> fronts(List<Card> cards) => [
    for (final card in cards)
      (card.content.front.editorJson['document']! as Map)['note']! as String,
  ];

  test('tells of every change, made here or synced from elsewhere', () async {
    var changes = 0;
    final subscription = repository.changes.listen((_) => changes++);
    addTearDown(subscription.cancel);

    final id = await repository.create('japanese', card('猫', 'cat'));
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: id,
      parents: (await repository.cardsOf('japanese')).single.heads,
      payload: encodeCardPayload(card('猫', 'a cat')),
    );
    await Future<void>.delayed(Duration.zero);

    expect(changes, 2);
  });

  test('creates cards at the end of their studyset, in order', () async {
    await repository.create('japanese', card('猫', 'cat'));
    await repository.create('japanese', card('犬', 'dog'));
    await repository.create('kanji', card('日', 'sun'));

    expect(fronts(await repository.cardsOf('japanese')), ['猫', '犬']);
    expect(fronts(await repository.cardsOf('kanji')), ['日']);
  });

  test('a card created again under its id is the one card, changed', () async {
    final id = repository.newId();
    expect(await repository.create('japanese', card('猫', 'cat'), id: id), id);
    expect(await repository.create('japanese', card('猫', 'a cat'), id: id), id);

    final stored = (await repository.cardsOf('japanese')).single;
    expect(stored.content, card('猫', 'a cat'));
    expect(stored.hasConflict, isFalse);
  });

  test('a card whose revision failed to be stored gets it as it is created '
      'again', () async {
    final id = repository.newId();
    gateway.failNextRevision = Exception('full');
    await expectLater(
      repository.create('japanese', card('猫', 'cat'), id: id),
      throwsException,
    );
    await repository.create('japanese', card('猫', 'cat'), id: id);

    expect((await repository.cardsOf('japanese')).single.id, id);
    expect(await repository.allIds(), {id});
  });

  test('creates many cards at once, after the others, in order', () async {
    await repository.create('japanese', card('猫', 'cat'));

    final ids = await repository.createAll('japanese', [
      card('犬', 'dog'),
      card('鳥', 'bird'),
    ]);

    final cards = await repository.cardsOf('japanese');
    expect(fronts(cards), ['猫', '犬', '鳥']);
    expect([for (final card in cards.skip(1)) card.id], ids);
  });

  test('a card buried is set aside from then until the next local day; '
      'unburied, no longer', () async {
    final id = await repository.create('japanese', card('猫', 'cat'));
    final at = DateTime.utc(2026, 10, 7, 9);
    var changes = 0;
    final subscription = repository.changes.listen((_) => changes++);
    addTearDown(subscription.cancel);

    await repository.bury(id, at);
    final buried = (await repository.cardsOf('japanese')).single;
    expect(buried.buriedAt, at);
    expect(buried.isBuried(DateTime.utc(2026, 10, 7)), isTrue);
    expect(buried.isBuried(DateTime.utc(2026, 10, 8)), isFalse);

    await repository.unbury(id);
    final unburied = (await repository.cardsOf('japanese')).single;
    expect(unburied.buriedAt, isNull);
    expect(unburied.isBuried(DateTime.utc(2026, 10, 7)), isFalse);
    expect(changes, 2);
  });

  test('tells imported cards from written ones', () async {
    final written = await repository.create('japanese', card('猫', 'cat'));
    final [imported] = await repository.createAll('japanese', [
      card('犬', 'dog'),
    ], origin: 'anki');
    // An edit keeps a card imported: its first revision says so.
    final importedCard = (await repository.cardsOf('japanese')).last;
    await repository.save(importedCard, card('犬', 'a dog'));

    expect(
      {
        for (final stamp in await repository.allCards())
          stamp.id: stamp.imported,
      },
      {written: false, imported: true},
    );
  });

  test("an assistant's or the agent's card is marked as made by one until "
      "edited (the developer's, 18 Nov 2026), and no other", () async {
    final written = await repository.create('japanese', card('猫', 'cat'));
    final [proposed, edited] = await repository.createAll('japanese', [
      card('犬', 'dog'),
      card('鳥', 'bird'),
    ], origin: assistantCardOrigin);
    final suggested = await repository.create(
      'japanese',
      card('魚', 'fish'),
      origin: agentCardOrigin,
    );
    final imported = await repository.create(
      'japanese',
      card('馬', 'horse'),
      origin: 'anki',
    );
    final fromPerson = await repository.create(
      'japanese',
      card('牛', 'cow'),
      origin: suggestedCardOrigin,
    );
    final toEdit = (await repository.cardsOf('japanese')).firstWhere(
      (each) => each.id == edited,
    );
    await repository.save(toEdit, card('鳥', 'a bird'));

    expect(
      {
        for (final each in await repository.cardsOf('japanese'))
          each.id: each.madeByAssistant,
      },
      {
        written: false,
        proposed: true,
        edited: false,
        suggested: true,
        imported: false,
        fromPerson: false,
      },
    );
  });

  test('saving appends a revision that replaces the current one', () async {
    final id = await repository.create('japanese', card('猫', 'cat'));
    final created = (await repository.cardsOf('japanese')).single;

    await repository.save(created, card('猫', 'a cat'));

    final saved = (await repository.cardsOf('japanese')).single;
    expect(saved.id, id);
    expect(saved.content, card('猫', 'a cat'));
    expect(gateway.written.last.parents, created.heads);
  });

  test('saving what is already stored writes nothing', () async {
    await repository.create('japanese', card('猫', 'cat'));
    final created = (await repository.cardsOf('japanese')).single;

    await repository.save(created, card('猫', 'cat'));

    expect(gateway.written, hasLength(1));
  });

  group('with an edit from another device', () {
    late Card created;

    setUp(() async {
      await repository.create('japanese', card('猫', 'cat'));
      created = (await repository.cardsOf('japanese')).single;
    });

    void remoteEdit(CardContent content) => gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: created.id,
      parents: created.heads,
      payload: encodeCardPayload(content),
    );

    test('different sides merge', () async {
      await repository.save(created, card('ねこ', 'cat'));
      remoteEdit(card('猫', 'a cat'));

      final merged = (await repository.cardsOf('japanese')).single;
      expect(merged.content, card('ねこ', 'a cat'));
      expect(merged.hasConflict, isFalse);
    });

    test('the same side changed differently is a conflict; saving resolves '
        'it', () async {
      await repository.save(created, card('猫', 'a cat'));
      remoteEdit(card('猫', 'the cat'));
      final conflicted = (await repository.cardsOf('japanese')).single;
      expect(conflicted.conflicts.keys, [CardField.back]);

      await repository.save(conflicted, card('猫', 'cat'));

      final resolved = (await repository.cardsOf('japanese')).single;
      expect(resolved.hasConflict, isFalse);
      expect(resolved.content, card('猫', 'cat'));
      expect(gateway.written.last.parents, conflicted.heads);
      expect(conflicted.heads, hasLength(2));
    });

    test('an edit saved on what it started from stands beside what came '
        'meanwhile, and merges with it', () async {
      remoteEdit(card('猫', 'a cat'));

      final id = await repository.saveEdit(
        created.id,
        card('ねこ', 'cat'),
        basedOn: created.heads,
      );

      expect(gateway.written.last.id, id);
      expect(gateway.written.last.parents, created.heads);
      final merged = (await repository.cardsOf('japanese')).single;
      expect(merged.content, card('ねこ', 'a cat'));
      expect(merged.heads, {id, 'rev-9000'});
      expect(await repository.headsOf(created.id), {id, 'rev-9000'});
    });
  });

  group("A dictionary's correction", () {
    /// The word 食べる, made from JMdict's entry at [version], meaning
    /// [glosses].
    CardContent taberu(String version, List<String> glosses) => CardContent(
      type: CardType.vocabulary,
      front: RichContent.plain('食べる'),
      back: RichContent.empty(),
      reading: 'たべる',
      senses: [VocabularySense(glosses: glosses)],
      entry: (source: 'jmdict', id: '1358280'),
      entryVersion: version,
    ).normalized;

    /// The correction: the senses and version of [taberu].
    CardContent Function(CardContent) corrected(List<String> glosses) =>
        (base) => base
            .copyWith(
              senses: [VocabularySense(glosses: glosses)],
              entryVersion: 'v2',
            )
            .normalized;

    test('goes whole into a card nobody changed since', () async {
      final id = await repository.create('japanese', taberu('v1', ['to eat']));

      expect(
        await repository.takeDictionaryUpdate(
          id,
          corrected(['to eat', 'to consume']),
        ),
        UpdateTaken.taken,
      );

      final now = (await repository.cardsOf('japanese')).single;
      expect(now.content.meanings, ['to eat', 'to consume']);
      expect(now.content.entryVersion, 'v2');
      expect(now.heads, hasLength(1));
    });

    test('merges with what the person changed on another side', () async {
      final id = await repository.create('japanese', taberu('v1', ['to eat']));
      final made = (await repository.cardsOf('japanese')).single;
      await repository.save(
        made,
        made.content.copyWith(hints: [RichContent.plain('ichidan')]),
      );

      expect(
        await repository.takeDictionaryUpdate(
          id,
          corrected(['to eat', 'to consume']),
        ),
        UpdateTaken.taken,
      );

      final now = (await repository.cardsOf('japanese')).single;
      expect(now.content.meanings, ['to eat', 'to consume']);
      expect(now.content.hints, [RichContent.plain('ichidan')]);
      expect(now.hasConflict, isFalse);
    });

    test(
      'is a conflict to settle where the person changed the same side',
      () async {
        final id = await repository.create(
          'japanese',
          taberu('v1', ['to eat']),
        );
        final made = (await repository.cardsOf('japanese')).single;
        await repository.save(
          made,
          made.content
              .copyWith(
                senses: [
                  const VocabularySense(glosses: ['to dine']),
                ],
              )
              .normalized,
        );

        expect(
          await repository.takeDictionaryUpdate(
            id,
            corrected(['to eat', 'to consume']),
          ),
          UpdateTaken.toSettle,
        );
        expect(
          (await repository.cardsOf('japanese')).single.conflicts.keys,
          contains(CardField.senses),
        );
      },
    );

    test('goes into many cards at once, 200 to a write and told of once '
        "(the developer's, 27 Nov 2026: thousands of words froze the "
        'window)', () async {
      final ids = [
        for (var i = 0; i < 450; i++)
          await repository.create('japanese', taberu('v1', ['to eat'])),
      ];
      final made = (await repository.cardsOf('japanese')).first;
      await repository.save(
        made,
        made.content
            .copyWith(
              senses: [
                const VocabularySense(glosses: ['to dine']),
              ],
            )
            .normalized,
      );
      final writes = gateway.revisionWrites;
      var told = 0;
      final telling = repository.changes.listen((_) => told++);
      addTearDown(telling.cancel);

      final taken = await repository.takeDictionaryUpdates({
        for (final id in ids) id: corrected(['to eat', 'to consume']),
        'card-9999': corrected(['gone']),
      });
      await pumpEventQueue();

      expect(taken.values.where((t) => t == UpdateTaken.taken), hasLength(449));
      expect(taken[made.id], UpdateTaken.toSettle);
      expect(taken['card-9999'], UpdateTaken.none);
      expect(
        gateway.revisionWrites - writes,
        3,
        reason: '450 revisions, 200 to a write',
      );
      expect(told, 1);
      final now = await repository.cardsOf('japanese');
      expect(now.every((card) => card.content.entryVersion == 'v2'), isTrue);
      expect(
        now.firstWhere((card) => card.id == made.id).conflicts.keys,
        contains(CardField.senses),
      );
    });

    test('is nothing to a card made before versions', () async {
      final id = await repository.create(
        'japanese',
        taberu('v1', ['to eat']).withField(CardField.entryVersion, null),
      );

      expect(
        await repository.takeDictionaryUpdate(id, corrected(['to consume'])),
        UpdateTaken.none,
      );
      expect(gateway.written.where((row) => row.cardId == id), hasLength(1));
    });
  });

  test('a card not on this device has no heads', () async {
    expect(await repository.headsOf('card-9999'), isEmpty);
  });

  test('deleting blanks every revision before the card goes', () async {
    final id = await repository.create('japanese', card('秘密', 'secret'));
    await repository.save(
      (await repository.cardsOf('japanese')).single,
      card('秘密', 'a secret'),
    );

    await repository.delete((await repository.cardsOf('japanese')).single);

    expect(gateway.deletions, ['blank $id', 'delete $id']);
    expect(gateway.payloads.values, everyElement(redactedPayload));
    expect(await repository.cardsOf('japanese'), isEmpty);
  });

  test("deletes a studyset's cards, all blanked before any is "
      'deleted', () async {
    final first = await repository.create('japanese', card('猫', 'cat'));
    final second = await repository.create('japanese', card('犬', 'dog'));
    await repository.create('kanji', card('日', 'sun'));

    await repository.deleteAllOf('japanese');

    expect(gateway.deletions, [
      'blank $first',
      'blank $second',
      'delete $first',
      'delete $second',
    ]);
    expect(await repository.cardsOf('kanji'), hasLength(1));
  });

  test("reads a studyset's cards once until something changes, here or "
      'synced from elsewhere', () async {
    final counting = _CountingCardGateway();
    final cards = CardRepository(counting);
    addTearDown(cards.dispose);
    final id = await cards.create('japanese', card('猫', 'cat'));
    await cards.create('french', card('chat', 'cat'));
    final reads = counting.reads;

    expect(fronts(await cards.cardsOf('japanese')), ['猫']);
    expect(fronts(await cards.cardsIn(['japanese', 'french'])), ['猫', 'chat']);
    expect(fronts(await cards.cardsOf('japanese')), ['猫']);
    expect(counting.reads, reads + 2, reason: 'each studyset read once');

    await cards.create('japanese', card('犬', 'dog'));
    expect(fronts(await cards.cardsOf('japanese')), ['猫', '犬']);

    counting.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: id,
      parents: (await cards.cardsOf('japanese')).first.heads,
      payload: encodeCardPayload(card('ねこ', 'cat')),
    );
    await Future<void>.delayed(Duration.zero);
    expect(fronts(await cards.cardsOf('japanese')), ['ねこ', '犬']);
  });

  test('reads every card once until one changes', () async {
    final counting = _CountingCardGateway();
    final cards = CardRepository(counting);
    addTearDown(cards.dispose);
    await cards.create('japanese', card('猫', 'cat'));

    expect(await cards.allCards(), hasLength(1));
    expect(await cards.allCards(), hasLength(1));
    expect(counting.wholeReads, 1);

    await cards.create('french', card('chat', 'cat'));
    expect(await cards.allCards(), hasLength(2));
    expect(counting.wholeReads, 2);
  });

  test('a read begun before a change keeps nothing of it for later', () async {
    await repository.create('japanese', card('猫', 'cat'));

    final reading = repository.cardsOf('japanese');
    await repository.create('japanese', card('犬', 'dog'));
    await reading;

    expect(fronts(await repository.cardsOf('japanese')), ['猫', '犬']);
  });

  test('follows edits from other devices', () async {
    await repository.create('japanese', card('猫', 'cat'));
    final created = (await repository.cardsOf('japanese')).single;
    final watched = repository.watch('japanese');

    final expectation = expectLater(
      watched.map((cards) => cards.single.content),
      emitsInOrder([card('猫', 'cat'), card('猫', 'a cat')]),
    );
    await Future<void>.delayed(Duration.zero);
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: created.id,
      parents: created.heads,
      payload: encodeCardPayload(card('猫', 'a cat')),
    );
    await expectation;
  });

  test('counts revisions this app version cannot read as not there', () async {
    await repository.create('japanese', card('猫', 'cat'));
    final created = (await repository.cardsOf('japanese')).single;
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: created.id,
      parents: created.heads,
      payload: ByteData.sublistView(
        utf8.encode(jsonEncode({'schemaVersion': cardSchemaVersion + 1})),
      ),
    );

    expect(
      (await repository.cardsOf('japanese')).single.content,
      card('猫', 'cat'),
    );
  });

  group('an edit waiting to be stored, as while a sync writes', () {
    late Card before;

    setUp(() async {
      await repository.create('japanese', card('猫', 'cat'));
      before = (await repository.cardsOf('japanese')).single;
      gateway.holdRevisions = Completer();
    });

    test('shows in what is read, and is told of after a second', () async {
      var changes = 0;
      final subscription = repository.changes.listen((_) => changes++);
      addTearDown(subscription.cancel);
      final saving = repository.saveEdit(
        before.id,
        card('猫', 'a cat'),
        basedOn: before.heads,
      );

      expect(
        (await repository.cardsOf('japanese')).single.content,
        card('猫', 'a cat'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      expect(changes, 1);

      gateway.holdRevisions!.complete();
      final id = await saving;
      final after = (await repository.cardsOf('japanese')).single;
      expect(after.content, card('猫', 'a cat'));
      expect(after.heads, {id});
      expect(changes, 2);
    });

    test('is what a further edit builds on, without a conflict', () async {
      final first = repository.saveEdit(
        before.id,
        card('猫', 'a cat'),
        basedOn: before.heads,
      );
      final shown = (await repository.cardsOf('japanese')).single;
      final second = repository.saveEdit(
        before.id,
        card('猫', 'the cat'),
        basedOn: shown.heads,
      );
      gateway.holdRevisions!.complete();
      await first;
      await second;

      final after = (await repository.cardsOf('japanese')).single;
      expect(after.content, card('猫', 'the cat'));
      expect(after.hasConflict, isFalse);
    });

    test('is gone again when storing it fails, and a further edit on it '
        'builds on what it was based on', () async {
      final first = repository.saveEdit(
        before.id,
        card('猫', 'a cat'),
        basedOn: before.heads,
      );
      final shown = (await repository.cardsOf('japanese')).single;
      final second = repository.saveEdit(
        before.id,
        card('猫', 'the cat'),
        basedOn: shown.heads,
      );
      gateway.failNextRevision = Exception('full');
      final failed = expectLater(first, throwsException);
      gateway.holdRevisions!.complete();
      await failed;
      await second;

      expect(gateway.written.last.parents, before.heads);
      expect(
        (await repository.cardsOf('japanese')).single.content,
        card('猫', 'the cat'),
      );
    });
  });
}
