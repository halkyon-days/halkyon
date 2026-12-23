import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [CardGateway] on the person's local database, which the sync engine keeps
/// in step with their other devices. Revisions record [_authorId] as their
/// author, and are sealed with their tree's key in a private studyset
/// ([Privacy], ADR 0019); one that doesn't open here reads as blank. A card
/// is written in its studyset's space, its revisions in its card's, and the
/// person's reviews and tags of it in their own ([SpaceWrites], ADR 0084,
/// Q6).
class SyncCardGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final String _authorId,
  final Privacy _privacy,
  final SpaceWrites _writes,
) implements CardGateway {
  @override
  Future<List<CardRow>> cardsOf(String studysetId) async {
    final cards = await protocol.Card.db.find(
      _db,
      where: (t) =>
          t.studysetId.equals(protocol.UuidValue.withValidation(studysetId)),
    );
    final buried = await _burialsOf({for (final card in cards) card.id!});
    return [
      for (final card in cards)
        (
          id: card.id!.uuid,
          position: card.position,
          buriedAt: buried[card.id!.uuid],
          heads: null,
        ),
    ];
  }

  /// When each of [cardIds] was buried, the latest burial of each counting
  /// (ADR 0084, D15); those not buried left out.
  Future<Map<String, DateTime>> _burialsOf(
    Set<protocol.UuidValue> cardIds,
  ) async {
    final buried = <String, DateTime>{};
    for (final ids in _chunked({for (final id in cardIds) id.uuid})) {
      for (final burial in await protocol.CardBurial.db.find(
        _db,
        where: (t) => t.cardId.inSet(ids),
      )) {
        final at = burial.buriedAt.toUtc();
        buried.update(
          burial.cardId.uuid,
          (seen) => at.isAfter(seen) ? at : seen,
          ifAbsent: () => at,
        );
      }
    }
    return buried;
  }

  @override
  Future<List<CardStampRow>> allCards() async {
    // where each came from, as its first revision says
    final origins = {
      for (final revision in await allRevisions())
        if (revision.parents.isEmpty)
          revision.cardId: ?cardOriginOf(revision.payload),
    };
    return [
      for (final card in await protocol.Card.db.find(_db))
        (
          id: card.id!.uuid,
          studysetId: card.studysetId.uuid,
          createdAt: uuidV7Time(card.id!.uuid),
          origin: origins[card.id!.uuid],
        ),
    ];
  }

  @override
  Future<List<CardRevisionRow>> revisionsOf(Set<String> cardIds) async {
    if (cardIds.isEmpty) {
      return const [];
    }
    await _privacy.keys.refresh();
    final ids = {
      for (final id in cardIds) protocol.UuidValue.withValidation(id),
    };
    final treeOf = await _treeKeysOf(
      await protocol.Card.db.find(_db, where: (t) => t.id.inSet(ids)),
    );
    return await _revisionRows(
      await protocol.CardRevision.db.find(
        _db,
        where: (t) => t.cardId.inSet(ids),
      ),
      treeOf,
    );
  }

  @override
  Future<List<CardRevisionRow>> allRevisions() async {
    await _privacy.keys.refresh();
    final treeOf = await _treeKeysOf(await protocol.Card.db.find(_db));
    return await _revisionRows(
      await protocol.CardRevision.db.find(_db),
      treeOf,
    );
  }

  /// [revisions] as rows, opened at once ([Privacy.openItems]), each in its
  /// card's tree ([treeOf]).
  Future<List<CardRevisionRow>> _revisionRows(
    List<protocol.CardRevision> revisions,
    String? Function(String cardId) treeOf,
  ) async {
    final opened = await _privacy.openItems([
      for (final revision in revisions) _toOpen(revision, treeOf),
    ]);
    return [
      for (final (index, revision) in revisions.indexed)
        _row(revision, opened[index]),
    ];
  }

  ItemToOpen _toOpen(
    protocol.CardRevision revision,
    String? Function(String cardId) treeOf,
  ) => (
    envelope: (
      keyId: revision.keyId,
      nonce: revision.nonce,
      payload: revision.payload,
    ),
    table: 'card_revision',
    id: revision.id!.uuid,
    bound: 'card:${revision.cardId.uuid}',
    item: 'card:${revision.cardId.uuid}',
    treeKey: treeOf(revision.cardId.uuid),
    protected: false,
    column: 'payload',
  );

  CardRevisionRow _row(protocol.CardRevision revision, Opened opened) => (
    id: revision.id!.uuid,
    cardId: revision.cardId.uuid,
    parents: {for (final parent in revision.parents) parent.uuid},
    payload: switch (opened) {
      Readable(:final payload) => payload,
      Locked() => redactedPayload,
    },
  );

  /// Each of [cards]' tree keys, by card.
  Future<String? Function(String cardId)> _treeKeysOf(
    List<protocol.Card> cards,
  ) async {
    final treeKey = await _privacy.treeKeys();
    final studysetOf = {
      for (final card in cards) card.id!.uuid: card.studysetId.uuid,
    };
    String? of(String cardId) => switch (studysetOf[cardId]) {
      final studyset? => treeKey(studyset),
      null => null,
    };
    return of;
  }

  /// A new revision of [cardId] with [payload], sealed with [keyId].
  protocol.CardRevision _newRevision(
    protocol.UuidValue cardId,
    Iterable<String> parents,
    ByteData payload,
    String? keyId, {
    String? as,
  }) {
    final id = as == null
        ? Privacy.newId()
        : protocol.UuidValue.withValidation(as);
    final sealed = _privacy.seal(
      payload,
      keyId: keyId,
      table: 'card_revision',
      id: id.uuid,
      bound: 'card:${cardId.uuid}',
      item: 'card:${cardId.uuid}',
    );
    return protocol.CardRevision(
      id: id,
      cardId: cardId,
      parents: [
        for (final parent in parents) protocol.UuidValue.withValidation(parent),
      ],
      authorId: protocol.UuidValue.withValidation(_authorId),
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
  }

  @override
  Future<String> insertCard({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) async {
    // Refused before anything is written where this device may write
    // nothing (the final reading of 22 Oct).
    await _privacy.keyToWriteIn(studysetId);
    // Made here, so the router knows its revision's card.
    final cardId = id == null
        ? Privacy.newId()
        : protocol.UuidValue.withValidation(id);
    if (id == null || await protocol.Card.db.findById(_db, cardId) == null) {
      final card = protocol.Card(
        id: cardId,
        studysetId: protocol.UuidValue.withValidation(studysetId),
        position: position,
      );
      await _writes.forNew(
        card,
        (transaction) =>
            protocol.Card.db.insertRow(_db, card, transaction: transaction),
      );
    }
    await insertRevision(
      cardId: cardId.uuid,
      parents: const {},
      payload: payload,
    );
    return cardId.uuid;
  }

  @override
  Future<List<String>> insertCards(
    String studysetId,
    List<NewCardRow> cards, {
    List<String>? ids,
  }) async {
    if (cards.isEmpty) {
      return const [];
    }
    final keyId = await _privacy.keyToWriteIn(studysetId);
    // Made here, so the router knows each revision's card from its own
    // routing rather than asking the database (Halkyon's ADR 0044, D24).
    final made = [
      for (final (i, _) in cards.indexed)
        if (ids?[i] case final id?)
          protocol.UuidValue.withValidation(id)
        else
          Privacy.newId(),
    ];
    final studyset = protocol.UuidValue.withValidation(studysetId);
    final rows = [
      for (final (i, card) in cards.indexed)
        protocol.Card(
          id: made[i],
          studysetId: studyset,
          position: card.position,
        ),
    ];
    // All in their studyset's space, with their first revisions.
    await _writes.forNewRows(rows, (transaction, rows) async {
      await protocol.Card.db.insert(_db, rows, transaction: transaction);
      await protocol.CardRevision.db.insert(_db, [
        for (final (i, card) in cards.indexed)
          _newRevision(made[i], const [], card.payload, keyId),
      ], transaction: transaction);
    });
    _sync.requestSync();
    return [for (final id in made) id.uuid];
  }

  @override
  String newCardId() => Privacy.newId().uuid;

  @override
  String newRevisionId() => Privacy.newId().uuid;

  @override
  Future<String> insertRevision({
    String? id,
    required String cardId,
    required Set<String> parents,
    required ByteData payload,
  }) async {
    final card = protocol.UuidValue.withValidation(cardId);
    final row = _newRevision(
      card,
      parents,
      payload,
      await _privacy.keyOfCard(cardId),
      as: id,
    );
    final revision = await _writes.forNew(
      row,
      (transaction) => protocol.CardRevision.db.insertRow(
        _db,
        row,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
    return revision.id!.uuid;
  }

  @override
  Future<void> insertRevisions(List<NewRevisionRow> revisions) async {
    if (revisions.isEmpty) {
      return;
    }
    // Each card's key as insertRevision asks for it, once a card.
    final keys = <String, String?>{};
    for (final revision in revisions) {
      if (!keys.containsKey(revision.cardId)) {
        keys[revision.cardId] = await _privacy.keyOfCard(revision.cardId);
      }
    }
    // Each in its card's space, the spaces in one commit.
    await _writes.forNewRows(
      [
        for (final revision in revisions)
          _newRevision(
            protocol.UuidValue.withValidation(revision.cardId),
            revision.parents,
            revision.payload,
            keys[revision.cardId],
            as: revision.id,
          ),
      ],
      (transaction, rows) =>
          protocol.CardRevision.db.insert(_db, rows, transaction: transaction),
    );
    _sync.requestSync();
  }

  @override
  Future<void> updateBuriedAt(String cardId, DateTime? buriedAt) async {
    final card = protocol.UuidValue.withValidation(cardId);
    // The person's own mark (ADR 0084, D15), so in their space whichever the
    // card is in, a studyset they only view too: the last burial replaced,
    // none left by Unbury.
    await _writes.inSpace(null, (transaction) async {
      await protocol.CardBurial.db.deleteWhere(
        _db,
        where: (t) => t.cardId.equals(card),
        transaction: transaction,
      );
      if (buriedAt != null) {
        await protocol.CardBurial.db.insertRow(
          _db,
          protocol.CardBurial(cardId: card, buriedAt: buriedAt.toUtc()),
          transaction: transaction,
        );
      }
    });
    _sync.requestSync();
  }

  @override
  Future<void> updateStudyset(
    String cardId,
    String studysetId,
    String position,
  ) => updateStudysets(studysetId, {cardId: position});

  @override
  Future<void> updateStudysets(
    String studysetId,
    Map<String, String> positions,
  ) async {
    final cards = await protocol.Card.db.find(
      _db,
      where: (t) => t.id.inSet(<protocol.UuidValue>{
        for (final id in positions.keys) protocol.UuidValue.withValidation(id),
      }),
    );
    if (cards.isEmpty) {
      return;
    }
    // Their revisions and files take the key of the tree they move into
    // before they move, so a move cut short leaves nothing readable; never
    // out of a private tree into a readable one, which the person is asked
    // to make private first (the reading of 22 Oct). Every card is checked
    // before any is changed.
    final into = await _privacy.keyToWriteIn(studysetId);
    final from = {
      for (final card in cards)
        card.id!.uuid: await _privacy.keyOfCard(card.id!.uuid),
    };
    if (from.values.any((key) => key != null) && into == null) {
      throw const PrivacyRefused(PrivacyRefusal.movedIntoReadable);
    }
    if (into != null) {
      final rekeyed = {
        for (final MapEntry(key: id, value: key) in from.entries)
          if (key != into) id: key,
      };
      if (rekeyed.isNotEmpty && !_privacy.keys.canOpen(into)) {
        throw const PrivacyRefused(PrivacyRefusal.keysMissing);
      }
      for (final adopt in [true, false]) {
        final ids = {
          for (final MapEntry(key: id, value: key) in rekeyed.entries)
            if ((key == null) == adopt) id,
        };
        if (ids.isNotEmpty) {
          await _privacy.rekeyCards(ids, into, adopt: adopt);
        }
      }
    }
    // Only the named columns change (ADR 0001, rule 1), every card in one
    // write, in its own space: a card moves within it alone (Halkyon's ADR
    // 0044, D14), as the move sheet offers no other.
    await _writes.forRows(
      protocol.Card.t,
      {for (final card in cards) card.id!},
      (transaction, ids) => protocol.Card.db.update(
        _db,
        [
          for (final card in cards)
            if (ids.contains(card.id))
              card.copyWith(
                studysetId: protocol.UuidValue.withValidation(studysetId),
                position: positions[card.id!.uuid],
              ),
        ],
        columns: (t) => [t.studysetId, t.position],
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> blankRevisions(String cardId) => blankRevisionsOf({cardId});

  @override
  Future<void> deleteCard(String cardId) => deleteCards({cardId});

  @override
  Future<void> blankRevisionsOf(Set<String> cardIds) async {
    for (final ids in _chunked(cardIds)) {
      final revisions = await protocol.CardRevision.db.find(
        _db,
        where: (t) => t.cardId.inSet(ids),
      );
      // A column-scoped update, which syncs like any other edit (ADR 0002,
      // rule 2), in each card's space; those blank already stay as they
      // are.
      await _writes.forRows(
        protocol.Card.t,
        ids,
        (transaction, cards) => protocol.CardRevision.db.update(
          _db,
          [
            for (final revision in revisions)
              if (cards.contains(revision.cardId) &&
                  revision.payload.lengthInBytes !=
                      redactedPayload.lengthInBytes)
                revision.copyWith(payload: redactedPayload),
          ],
          columns: (t) => [t.payload],
          transaction: transaction,
        ),
      );
    }
    _sync.requestSync();
  }

  @override
  Future<void> deleteCards(Set<String> cardIds) async {
    for (final ids in _chunked(cardIds)) {
      // The cards with their revisions, in their spaces; then their
      // reviews, tags and burials, the person's own (Halkyon's ADR 0044,
      // D25, D26; ADR 0084, D15): no content, but personal study data that
      // would otherwise stay on the server as hidden rows.
      await _writes.forRows(protocol.Card.t, ids, (transaction, cards) async {
        await protocol.CardRevision.db.deleteWhere(
          _db,
          where: (t) => t.cardId.inSet(cards),
          transaction: transaction,
        );
        await protocol.Card.db.deleteWhere(
          _db,
          where: (t) => t.id.inSet(cards),
          transaction: transaction,
        );
      });
      await _writes.inSpace(null, (transaction) async {
        await protocol.ReviewLog.db.deleteWhere(
          _db,
          where: (t) => t.cardId.inSet(ids),
          transaction: transaction,
        );
        await protocol.CardTag.db.deleteWhere(
          _db,
          where: (t) => t.cardId.inSet(ids),
          transaction: transaction,
        );
        await protocol.CardBurial.db.deleteWhere(
          _db,
          where: (t) => t.cardId.inSet(ids),
          transaction: transaction,
        );
      });
    }
    _sync.requestSync();
  }

  /// How many cards one statement names at most.
  static const _chunk = 500;

  /// [cardIds] in sets of at most [_chunk], each a `Set<UuidValue>` as
  /// `inSet` takes an id column's.
  static Iterable<Set<protocol.UuidValue>> _chunked(
    Set<String> cardIds,
  ) sync* {
    final ids = cardIds.toList();
    for (var at = 0; at < ids.length; at += _chunk) {
      yield <protocol.UuidValue>{
        for (final id in ids.skip(at).take(_chunk))
          protocol.UuidValue.withValidation(id),
      };
    }
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
