import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';

/// A [CardGateway] in memory. Ids sort by creation, as UUID v7 ids do: cards
/// are `card-0001`, `card-0002`, …, revisions `rev-0001`, …;
/// [receiveRemoteRevision] plays a sync that brought another device's edit.
class FakeCardGateway() implements CardGateway {
  final _cards =
      <
        String,
        ({
          String studysetId,
          String position,
          DateTime? buriedAt,
          DateTime createdAt,
        })
      >{};
  final _revisions = <String, CardRevisionRow>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Every revision written on this device, in order.
  final written = <CardRevisionRow>[];

  /// How many writes of revisions there were, one each however many it
  /// held.
  int revisionWrites = 0;

  /// The deletion steps, in order: `blank <card id>`, `delete <card id>`.
  final deletions = <String>[];

  /// When set, storing a card or a revision fails with it.
  Exception? failWrites;

  /// When set, deleting a card fails with it, before anything is blanked.
  Exception? failDeletes;

  /// When set, deleting a card waits until it completes.
  Completer<void>? holdDeletes;

  /// When set, storing cards in a batch waits until it completes.
  Completer<void>? holdWrites;

  /// When set, storing a revision waits until it completes.
  Completer<void>? holdRevisions;

  /// When set, storing the next revision fails with it.
  Exception? failNextRevision;

  /// The payload each revision holds now, by revision id.
  Map<String, ByteData> get payloads => {
    for (final revision in _revisions.values) revision.id: revision.payload,
  };

  /// Stores a revision as if another device had written it and a sync had
  /// brought it here.
  void receiveRemoteRevision({
    required String id,
    required String cardId,
    required Set<String> parents,
    required ByteData payload,
  }) {
    _revisions[id] = (
      id: id,
      cardId: cardId,
      parents: parents,
      payload: payload,
    );
    _remoteChanges.add(null);
  }

  /// How many times [cardsOf] was read, per studyset.
  final cardsOfReads = <String, int>{};

  /// The cards whose revisions [revisionsOf] was asked for, a set each
  /// time, in order.
  final revisionsAsked = <Set<String>>[];

  @override
  Future<List<CardRow>> cardsOf(String studysetId) async {
    cardsOfReads[studysetId] = (cardsOfReads[studysetId] ?? 0) + 1;
    return [
      for (final MapEntry(key: id, value: card) in _cards.entries)
        if (card.studysetId == studysetId)
          (
            id: id,
            position: card.position,
            buriedAt: card.buriedAt,
            heads: _headsOf(id),
          ),
    ];
  }

  /// The card [id]'s current revision, as the device tells it; none for one
  /// with more than one.
  Set<String>? _headsOf(String id) {
    final revisions = [
      for (final revision in _revisions.values)
        if (revision.cardId == id) revision,
    ];
    final replaced = {for (final r in revisions) ...r.parents};
    final heads = {
      for (final r in revisions)
        if (!replaced.contains(r.id)) r.id,
    };
    return heads.length == 1 ? heads : null;
  }

  @override
  Future<List<CardStampRow>> allCards() async {
    final origins = {
      for (final revision in _revisions.values)
        if (revision.parents.isEmpty)
          revision.cardId: ?cardOriginOf(revision.payload),
    };
    return [
      for (final MapEntry(key: id, value: card) in _cards.entries)
        (
          id: id,
          studysetId: card.studysetId,
          createdAt: card.createdAt,
          origin: origins[id],
        ),
    ];
  }

  @override
  Future<List<CardRevisionRow>> revisionsOf(Set<String> cardIds) async {
    revisionsAsked.add({...cardIds});
    return [
      for (final revision in _revisions.values)
        if (cardIds.contains(revision.cardId)) revision,
    ];
  }

  @override
  Future<List<CardRevisionRow>> allRevisions() async => [..._revisions.values];

  @override
  Future<List<String>> insertCards(
    String studysetId,
    List<NewCardRow> cards, {
    List<String>? ids,
  }) async {
    if (holdWrites case final hold?) {
      await hold.future;
    }
    return [
      for (final (i, card) in cards.indexed)
        await insertCard(
          id: ids?[i],
          studysetId: studysetId,
          position: card.position,
          payload: card.payload,
        ),
    ];
  }

  @override
  Future<String> insertCard({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) async {
    if (failWrites case final error?) {
      throw error;
    }
    final cardId = id ?? newCardId();
    _cards[cardId] ??= (
      studysetId: studysetId,
      position: position,
      buriedAt: null,
      createdAt: clock.now().toUtc(),
    );
    await insertRevision(cardId: cardId, parents: const {}, payload: payload);
    return cardId;
  }

  @override
  String newCardId() => _newId('card');

  @override
  String newRevisionId() => _newId('rev');

  @override
  Future<String> insertRevision({
    String? id,
    required String cardId,
    required Set<String> parents,
    required ByteData payload,
  }) async {
    if (holdRevisions case final hold?) {
      await hold.future;
    }
    if (failNextRevision case final error?) {
      failNextRevision = null;
      throw error;
    }
    if (failWrites case final error?) {
      throw error;
    }
    final revision = (
      id: id ?? newRevisionId(),
      cardId: cardId,
      parents: parents,
      payload: payload,
    );
    _revisions[revision.id] = revision;
    written.add(revision);
    revisionWrites++;
    return revision.id;
  }

  @override
  Future<void> insertRevisions(List<NewRevisionRow> revisions) async {
    if (holdRevisions case final hold?) {
      await hold.future;
    }
    if (failWrites case final error?) {
      throw error;
    }
    for (final revision in revisions) {
      _revisions[revision.id] = revision;
      written.add(revision);
    }
    revisionWrites++;
  }

  /// When set, moving cards fails with it, none moved.
  Exception? failMoves;

  /// While set, moving cards waits for it to complete.
  Completer<void>? holdMoves;

  /// How many times cards were moved, however many at once.
  int moves = 0;

  @override
  Future<void> updateStudysets(
    String studysetId,
    Map<String, String> positions,
  ) async {
    await holdMoves?.future;
    if (failMoves case final error?) {
      throw error;
    }
    moves++;
    for (final MapEntry(key: id, value: position) in positions.entries) {
      _place(id, studysetId, position);
    }
  }

  @override
  Future<void> updateStudyset(
    String cardId,
    String studysetId,
    String position,
  ) async => _place(cardId, studysetId, position);

  void _place(String cardId, String studysetId, String position) {
    if (_cards[cardId] case final card?) {
      _cards[cardId] = (
        studysetId: studysetId,
        position: position,
        buriedAt: card.buriedAt,
        createdAt: card.createdAt,
      );
    }
  }

  @override
  Future<void> updateBuriedAt(String cardId, DateTime? buriedAt) async {
    if (_cards[cardId] case final card?) {
      _cards[cardId] = (
        studysetId: card.studysetId,
        position: card.position,
        buriedAt: buriedAt?.toUtc(),
        createdAt: card.createdAt,
      );
    }
  }

  @override
  Future<void> blankRevisions(String cardId) async {
    await holdDeletes?.future;
    if (failDeletes case final error?) {
      throw error;
    }
    deletions.add('blank $cardId');
    for (final revision in [..._revisions.values]) {
      if (revision.cardId == cardId) {
        _revisions[revision.id] = (
          id: revision.id,
          cardId: cardId,
          parents: revision.parents,
          payload: redactedPayload,
        );
      }
    }
  }

  @override
  Future<void> deleteCard(String cardId) async {
    deletions.add('delete $cardId');
    _cards.remove(cardId);
  }

  @override
  Future<void> blankRevisionsOf(Set<String> cardIds) async {
    for (final id in cardIds) {
      await blankRevisions(id);
    }
  }

  @override
  Future<void> deleteCards(Set<String> cardIds) async {
    for (final id in cardIds) {
      await deleteCard(id);
    }
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;

  String _newId(String kind) =>
      '$kind-${(_nextId++).toString().padLeft(4, '0')}';
}
