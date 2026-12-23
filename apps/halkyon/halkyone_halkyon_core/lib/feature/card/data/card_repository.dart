import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;

import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_revision.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';

/// A card wherever it is: its id, its studyset, when it was made (null for
/// an id that doesn't say), and whether it was imported rather than written
/// here.
typedef CardStamp = ({
  String id,
  String studysetId,
  DateTime? createdAt,
  bool imported,
});

/// The person's flashcards: content kept as append-only revisions (ADR 0001,
/// rule 2), merged per side when devices edited offline, ordered by a
/// fractional index (decided 2026-09-30).
class CardRepository(final CardGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen((_) => _changed());
  }

  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _remoteChanges;

  /// Each revision decoded so far (null for one this app can't read), by
  /// its id, with where its card came from (a first revision's) and the
  /// size of the payload it was decoded from: revisions never change but to
  /// be blanked, which changes the size, so each is decoded once, not on
  /// every read of its studyset, nor again for Home's [allCards].
  final _decoded =
      <String, ({int size, CardRevision? revision, String? origin})>{};

  /// The cards of each studyset as read since the last change, by the
  /// studyset's id (decided 2026-10-17): every screen and bloc reading the
  /// same studysets after a change (the library, each studyset open, the
  /// exam, Progress) reads them once, not once each.
  final _cardsByStudyset = <String, List<Card>>{};

  /// Every card as [allCards] last read them, until a card changes.
  List<CardStamp>? _stamps;

  /// The edits on their way into the database, by their card, oldest first:
  /// reads show them as stored, as the database may be taken for a while (a
  /// sync writing) and what the person wrote is theirs at once.
  final _saving =
      <String, List<({CardRevision revision, Future<bool> stored})>>{};

  /// How long an edit waits to be stored before [changes] tells of it.
  static const _tellSavingAfter = Duration(seconds: 1);

  /// Counts the changes, so a read begun before one never fills
  /// [_cardsByStudyset] or [_stamps] with what it read.
  var _generation = 0;

  /// Forgets the cards read, and tells of the change.
  void _changed() {
    _forget();
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  void _forget() {
    _generation++;
    _cardsByStudyset.clear();
    _stamps = null;
  }

  /// Fires after every change of any card, made on this device or synced
  /// from another.
  Stream<void> get changes => _changes.stream;

  /// The cards of [studysetId] in order, now and after every change, local or
  /// synced. A read that fails arrives as an error; the next change reads
  /// again.
  Stream<List<Card>> watch(String studysetId) => watchReads(
    _changes.stream,
    () => cardsOf(studysetId),
    what: 'cards',
    logName: 'Cards',
  );

  /// The rows of the cards of [studysetId] as the gateway tells them, none
  /// read: where each is, when it was buried, and its current revisions
  /// where the gateway tells them (ADR 0081, D2).
  Future<List<CardRow>> rowsOf(String studysetId) =>
      _gateway.cardsOf(studysetId);

  /// The cards of [studysetId] on this device right now, in order, read
  /// once; [watch] follows every change.
  Future<List<Card>> cardsOf(String studysetId) => cardsIn([studysetId]);

  /// The cards of the studysets [studysetIds] on this device right now: each
  /// studyset's in order, the studysets in the order given; their revisions
  /// read at once.
  Future<List<Card>> cardsIn(List<String> studysetIds) async {
    final found = <String, List<Card>>{
      for (final id in studysetIds) id: ?_cardsByStudyset[id],
    };
    final missing = {
      for (final id in studysetIds)
        if (!found.containsKey(id)) id,
    };
    if (missing.isNotEmpty) {
      final generation = _generation;
      final read = await _read(missing);
      found.addAll(read);
      if (generation == _generation) {
        _cardsByStudyset.addAll(read);
      }
    }
    return [for (final id in studysetIds) ...found[id]!];
  }

  /// Reads the cards of the studysets [studysetIds] from the database, each
  /// studyset's in order; their revisions read at once.
  Future<Map<String, List<Card>>> _read(Set<String> studysetIds) async {
    final rowsByStudyset = {
      for (final studysetId in studysetIds)
        studysetId: _sorted(await _gateway.cardsOf(studysetId)),
    };
    final revisionsByCard = <String, List<CardRevision>>{};
    final originOf = <String, String>{};
    for (final row in await _gateway.revisionsOf({
      for (final rows in rowsByStudyset.values)
        for (final card in rows) card.id,
    })) {
      final (:revision, :origin) = _decodeWithOrigin(row);
      if (revision != null) {
        (revisionsByCard[row.cardId] ??= []).add(revision);
        if (origin != null && row.parents.isEmpty) {
          originOf[row.cardId] = origin;
        }
      }
    }
    for (final MapEntry(key: cardId, value: waiting) in _saving.entries) {
      final stored = revisionsByCard[cardId];
      for (final (:revision, stored: _) in waiting) {
        // Once stored it is read too, for a moment.
        if (stored != null && !stored.any((each) => each.id == revision.id)) {
          stored.add(revision);
        }
      }
    }
    // Written by a language model and edited by nobody since: its only
    // revision is its first, which says so.
    bool madeByAssistant(String cardId) =>
        madeByAssistantOrigins.contains(originOf[cardId]) &&
        revisionsByCard[cardId]?.length == 1;
    return {
      for (final MapEntry(key: studysetId, value: rows)
          in rowsByStudyset.entries)
        studysetId: List.unmodifiable([
          for (final row in rows)
            if (mergeRevisions(revisionsByCard[row.id] ?? const [])
                case final merged?)
              Card(
                id: row.id,
                position: row.position,
                buriedAt: row.buriedAt,
                content: merged.content,
                heads: merged.heads,
                conflicts: merged.conflicts,
                madeByAssistant: madeByAssistant(row.id),
              ),
        ]),
    };
  }

  /// [rows] in their order: by position, and by id where two devices picked
  /// the same one.
  static List<CardRow> _sorted(List<CardRow> rows) => [...rows]
    ..sort(
      (a, b) => switch (a.position.compareTo(b.position)) {
        0 => a.id.compareTo(b.id),
        final order => order,
      },
    );

  /// The card [id] on this device now; null when there is none.
  Future<Card?> byId(String id) async {
    final stamp = (await allCards()).where((card) => card.id == id).firstOrNull;
    return stamp == null
        ? null
        : (await cardsOf(
            stamp.studysetId,
          )).where((card) => card.id == id).firstOrNull;
  }

  /// Where each of the cards [cardIds] came from, by id, for those its
  /// first revision says were imported (e.g. "anki").
  Future<Map<String, String>> originsOf(Set<String> cardIds) async => {
    for (final card in await _gateway.allCards())
      if (cardIds.contains(card.id)) card.id: ?card.origin,
  };

  /// Every card of the person on this device: its id, its studyset, when it
  /// was made, and whether it was imported (its first revision says where
  /// from). Kept until a card changes: Home asks after every rating, and
  /// reading every revision took most of a second.
  Future<List<CardStamp>> allCards() async {
    if (_stamps case final stamps?) {
      return stamps;
    }
    final generation = _generation;
    final stamps = List<CardStamp>.unmodifiable([
      for (final card in await _gateway.allCards())
        (
          id: card.id,
          studysetId: card.studysetId,
          createdAt: card.createdAt,
          imported: card.origin != null,
        ),
    ]);
    if (generation == _generation) {
      _stamps = stamps;
    }
    return stamps;
  }

  /// The ids of every card on this device, also of those that can't be read.
  Future<Set<String>> allIds() async => {
    for (final card in await _gateway.allCards()) card.id,
  };

  /// Creates a card with [content] at the end of [studysetId]; returns its
  /// id. [origin] names where an imported card came from (e.g. "anki"). With
  /// an [id] of its own ([newId]), creating it again, not knowing whether it
  /// got there, changes the one card.
  Future<String> create(
    String studysetId,
    CardContent content, {
    String? origin,
    String? id,
  }) async {
    if (id != null) {
      final heads = await headsOf(id);
      if (heads.isNotEmpty) {
        await saveEdit(id, content, basedOn: heads);
        return id;
      }
    }
    final stored = await _gateway.insertCard(
      id: id,
      studysetId: studysetId,
      position: FractionalIndexing.generateKeyBetween(
        await _lastPosition(studysetId),
        null,
      ),
      payload: encodeCardPayload(content, origin: origin),
    );
    _changed();
    return stored;
  }

  /// A new id for a card, for [create].
  String newId() => _gateway.newCardId();

  /// Creates cards with [contents] at the end of [studysetId], in order, at
  /// once; returns their ids in the same order. [origin] as for [create];
  /// [origins], where given, each card's own in its place; [ids], where
  /// given, each card's id (an archive's, decided 5 Dec 2026).
  Future<List<String>> createAll(
    String studysetId,
    List<CardContent> contents, {
    String? origin,
    List<String?>? origins,
    List<String>? ids,
  }) async {
    if (contents.isEmpty) {
      return const [];
    }
    final positions = FractionalIndexing.generateNKeysBetween(
      await _lastPosition(studysetId),
      null,
      contents.length,
    );
    final written = await _gateway.insertCards(studysetId, [
      for (final (i, content) in contents.indexed)
        (
          position: positions[i],
          payload: encodeCardPayload(
            content,
            origin: origins == null ? origin : origins[i],
          ),
        ),
    ], ids: ids);
    _changed();
    return written;
  }

  Future<String?> _lastPosition(String studysetId) async => lastPosition([
    for (final card in await _gateway.cardsOf(studysetId)) card.position,
  ]);

  /// Stores [content] as the next revision of [card], replacing all its
  /// current heads, which resolves a conflict. Nothing unchanged is written.
  Future<void> save(Card card, CardContent content) async {
    if (content == card.content && !card.hasConflict) {
      return;
    }
    await saveEdit(card.id, content, basedOn: card.heads);
  }

  /// Stores [content] as the next revision of the card [cardId], replacing
  /// [basedOn]: the revisions the edit started from. What another device
  /// wrote meanwhile stays a head of its own and merges with this one per
  /// side (ADR 0003), so it is never replaced unseen. Returns the new
  /// revision's id, for the next edit to build on.
  ///
  /// Reads show the edit while it waits to be stored; one that then fails
  /// shows no longer.
  Future<String> saveEdit(
    String cardId,
    CardContent content, {
    required Set<String> basedOn,
  }) async {
    final id = _gateway.newRevisionId();
    final stored = Completer<bool>();
    final waiting = (
      revision: CardRevision(id: id, parents: basedOn, content: content),
      stored: stored.future,
    );
    final before = [...?_saving[cardId]];
    (_saving[cardId] ??= []).add(waiting);
    _forget();
    final telling = Timer(_tellSavingAfter, _changed);
    var done = false;
    try {
      // What an edit before this one was based on, should that one fail.
      var parents = basedOn;
      for (final each in before.reversed) {
        if (parents.contains(each.revision.id) && !await each.stored) {
          parents = {
            ...parents.where((parent) => parent != each.revision.id),
            ...each.revision.parents,
          };
        }
      }
      await _gateway.insertRevision(
        id: id,
        cardId: cardId,
        parents: parents,
        payload: encodeCardPayload(content),
      );
      done = true;
    } finally {
      final told = !telling.isActive;
      telling.cancel();
      _saving[cardId]!.remove(waiting);
      if (_saving[cardId]!.isEmpty) {
        _saving.remove(cardId);
      }
      stored.complete(done);
      // One that failed is told of only where its waiting was.
      done || told ? _changed() : _forget();
    }
    return id;
  }

  /// Writes what [update] makes of the card [cardId] as it was when it last
  /// took its dictionary entry: the first of its revisions with the entry
  /// and version it has now. The new revision replaces that one alone, so
  /// whatever changed on the card since stays a head of its own and merges
  /// with the update per side (ADR 0003): a side only the dictionary
  /// changed takes the correction, one changed both ways is a conflict the
  /// person settles. Says which it came to; [UpdateTaken.none], writing
  /// nothing, for a card that has no such revision (one made before
  /// versions, or none from a dictionary).
  Future<UpdateTaken> takeDictionaryUpdate(
    String cardId,
    CardContent Function(CardContent base) update,
  ) async => (await takeDictionaryUpdates({cardId: update}))[cardId]!;

  /// [takeDictionaryUpdate] for many cards at once, each card's update by
  /// its id: their revisions read and the new ones written [_takingPart] at
  /// a time, the window drawing between parts, and [changes] telling once,
  /// at the end
  /// (the developer's, 27 Nov 2026: taken one by one, each telling, every
  /// list read all its cards again for each of thousands of words, and the
  /// window froze). Says which each came to.
  Future<Map<String, UpdateTaken>> takeDictionaryUpdates(
    Map<String, CardContent Function(CardContent base)> updates,
  ) => _takeOnto(updates, _entryOf);

  static Object? _entryOf(CardContent content) => switch (content) {
    CardContent(entry: final entry?, entryVersion: final version?) => (
      entry,
      version,
    ),
    _ => null,
  };

  /// Writes what [update] makes of the card [cardId] as it was when it last
  /// took a release of the published studyset it was copied from (ADR 0005,
  /// rule 4): the first of its revisions with the origin it has now. As
  /// with [takeDictionaryUpdate], what the person changed since stays, and
  /// a side both changed is a conflict to settle. [UpdateTaken.none],
  /// writing nothing, for a card of the person's own.
  Future<UpdateTaken> takeRelease(
    String cardId,
    CardContent Function(CardContent base) update,
  ) async => (await _takeOnto({
    cardId: update,
  }, (content) => content.published))[cardId]!;

  /// How many cards [_takeOnto] reads and writes at a time.
  static const _takingPart = 200;

  /// Writes what each of [updates] makes of its card as it was in the
  /// first of its revisions whose [keyOf] is the one its content has now,
  /// as a revision beside whatever came after; [UpdateTaken.none] for a
  /// card whose content has none, or that isn't here.
  Future<Map<String, UpdateTaken>> _takeOnto(
    Map<String, CardContent Function(CardContent base)> updates,
    Object? Function(CardContent content) keyOf,
  ) async {
    final cardIds = updates.keys.toList();
    final taken = <String, UpdateTaken>{};
    var wrote = false;
    try {
      for (var from = 0; from < cardIds.length; from += _takingPart) {
        final part = cardIds.sublist(
          from,
          math.min(from + _takingPart, cardIds.length),
        );
        final revisionsOf = <String, List<CardRevision>>{};
        for (final row in await _gateway.revisionsOf(part.toSet())) {
          if (_decode(row) case final revision?) {
            (revisionsOf[row.cardId] ??= []).add(revision);
          }
        }
        final rows = <NewRevisionRow>[];
        for (final cardId in part) {
          // Revision ids sort by when they were written.
          final revisions = (revisionsOf[cardId] ?? [])
            ..sort((a, b) => a.id.compareTo(b.id));
          final key = switch (mergeRevisions(revisions)) {
            final merged? => keyOf(merged.content),
            null => null,
          };
          final base = key == null
              ? null
              : revisions
                    .where((revision) => keyOf(revision.content) == key)
                    .firstOrNull;
          if (base == null) {
            taken[cardId] = UpdateTaken.none;
            continue;
          }
          final id = _gateway.newRevisionId();
          final content = updates[cardId]!(base.content);
          rows.add((
            id: id,
            cardId: cardId,
            parents: {base.id},
            payload: encodeCardPayload(content),
          ));
          final merged = mergeRevisions([
            ...revisions,
            CardRevision(id: id, parents: {base.id}, content: content),
          ]);
          taken[cardId] = (merged?.conflicts.isEmpty ?? true)
              ? UpdateTaken.taken
              : UpdateTaken.toSettle;
        }
        if (rows.isNotEmpty) {
          _forget();
          await _gateway.insertRevisions(rows);
          wrote = true;
        }
        if (from + _takingPart < cardIds.length) {
          // The window draws a frame before the next part.
          await Future<void>.delayed(Duration.zero);
        }
      }
    } finally {
      if (wrote) {
        _changed();
      }
    }
    return taken;
  }

  /// The current heads of the card [cardId]: what an edit of it as it is
  /// now replaces. Empty for a card not on this device.
  Future<Set<String>> headsOf(String cardId) async {
    final revisions = [
      for (final row in await _gateway.revisionsOf({cardId})) ?_decode(row),
    ];
    return mergeRevisions(revisions)?.heads ?? const {};
  }

  /// Buries the card [cardId] at [at]: it isn't studied until the next local
  /// day begins ([Card.isBuried]).
  Future<void> bury(String cardId, DateTime at) async {
    await _gateway.updateBuriedAt(cardId, at.toUtc());
    _changed();
  }

  /// Takes the burial of the card [cardId] back.
  Future<void> unbury(String cardId) async {
    await _gateway.updateBuriedAt(cardId, null);
    _changed();
  }

  /// Moves the cards [cardIds] into [studysetId], at its end in their
  /// order (as the browser lists them), written together: a thousand cards
  /// moved are one write, not a thousand.
  Future<void> moveTo(String studysetId, List<String> cardIds) async {
    var after = await _lastPosition(studysetId);
    final positions = <String, String>{};
    for (final id in cardIds) {
      after = FractionalIndexing.generateKeyBetween(after, null);
      positions[id] = after;
    }
    await _gateway.updateStudysets(studysetId, positions);
    _changed();
  }

  /// Deletes [card]. Its revisions are blanked first (ADR 0002, rule 2).
  Future<void> delete(Card card) => deleteById(card.id);

  /// Deletes the card [id]: its revisions blanked first (ADR 0002, rule 2).
  Future<void> deleteById(String id) async {
    await _gateway.blankRevisions(id);
    await _gateway.deleteCard(id);
    _changed();
  }

  /// Deletes every card of [studysetId] as [delete] does, before the
  /// studyset itself goes: all their revisions blanked first, then all of
  /// them deleted, each in a few writes (a studyset of 8,800 cards took
  /// minutes card by card).
  Future<void> deleteAllOf(String studysetId) async {
    final ids = {
      for (final card in await _gateway.cardsOf(studysetId)) card.id,
    };
    if (ids.isEmpty) {
      return;
    }
    try {
      await _gateway.blankRevisionsOf(ids);
      await _gateway.deleteCards(ids);
    } finally {
      _changed();
    }
  }

  /// Stops following remote changes.
  /// A repository of its own reading what accepting the draft [layer] is
  /// made of would leave, and writing nothing (Halkyon's ADR 0065, D17).
  /// Its own to dispose.
  CardRepository suggesting(SuggestedLayer layer) =>
      CardRepository(SuggestedCardGateway(_gateway, layer));

  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _changes.close();
  }

  /// The revision in [row], or null for one this app can't read: written by
  /// a newer app version, or blanked.
  CardRevision? _decode(CardRevisionRow row) => _decodeWithOrigin(row).revision;

  /// [_decode]'s revision, with where its card came from where it says.
  ({CardRevision? revision, String? origin}) _decodeWithOrigin(
    CardRevisionRow row,
  ) {
    final size = row.payload.lengthInBytes;
    if (_decoded[row.id]
        case (
          size: final known,
          :final revision,
          :final origin,
        )
        when known == size) {
      return (revision: revision, origin: origin);
    }
    CardRevision? revision;
    String? origin;
    try {
      final decoded = decodeCardRevision(row.payload);
      revision = CardRevision(
        id: row.id,
        parents: row.parents,
        content: decoded.content,
      );
      origin = decoded.origin;
    } on FormatException catch (error) {
      log('Skipped card revision ${row.id}: ${error.message}', name: 'Cards');
    }
    _decoded[row.id] = (size: size, revision: revision, origin: origin);
    return (revision: revision, origin: origin);
  }
}
