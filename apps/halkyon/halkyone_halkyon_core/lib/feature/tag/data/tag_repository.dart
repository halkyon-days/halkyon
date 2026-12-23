import 'dart:async';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/core/async/latest_value.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_gateway.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';

/// A deleted tag, as much of it as undoing the deletion brings back.
typedef DeletedTag = ({
  String name,
  String colorName,
  Set<String> cardIds,
  Set<String> noteIds,
  Set<String> pathIds,
});

/// The person's tags and which cards, notes and learning paths have them:
/// read from this device, changed offline, and synced with their other
/// devices in the background. They all share the tags.
///
/// A tag is its name, whatever its case (ADR 0004, rule 2). Two tags of one
/// name, made on two devices offline or by renaming one, fold into the one
/// with the smallest id: it gets the other's cards, notes and paths, and the
/// other is deleted, its case with it. Every device picks the same one, so
/// they all end up alike.
class TagRepository(
  final TagGateway _gateway, {

  /// Fires when cards change; a deleted card takes its tags along.
  Stream<void> cardChanges = const Stream.empty(),

  /// Fires when notes change; a deleted note takes its tags along.
  Stream<void> noteChanges = const Stream.empty(),

  /// Fires when learning paths change; a deleted path takes its tags along.
  Stream<void> pathChanges = const Stream.empty(),
}) {
  this {
    _subscriptions = [
      _gateway.remoteChanges.listen((_) => unawaited(_refresh())),
      cardChanges.listen((_) => unawaited(_refresh())),
      noteChanges.listen((_) => unawaited(_refresh())),
      pathChanges.listen((_) => unawaited(_refresh())),
    ];
  }

  /// The tagging as last read, and after every change.
  late final _tagging = LatestValue<Tagging>(() => unawaited(_refresh()));
  late final List<StreamSubscription<void>> _subscriptions;

  // Every read and write waits for the one before, so a fold never meets a
  // half-done change, and an older tagging never overtakes a newer one.
  final _queue = SerialQueue();

  /// The tagging now and after every change, local or synced. A read that
  /// fails arrives as an error; the next change reads again.
  Stream<Tagging> watch() => _tagging.stream;

  /// The tagging on this device right now, read once; [watch] follows every
  /// change.
  Future<Tagging> read() => _serially(_read);

  /// The id of the tag named [name] in any case: an existing one, keeping
  /// its case and where it came from, or a new one in [colorName], made
  /// [fromJellyfin] if asked. Throws an [ArgumentError] for a blank name.
  Future<String> create(
    String name, {
    String colorName = defaultTagColorName,
    bool fromJellyfin = false,

    /// What a tag made for Jellyfin stands for: the tag standing for the
    /// same is the one, whatever it is called now.
    JellyfinTagId? jellyfinId,
  }) async {
    if (tidyTagName(name).isEmpty) {
      throw ArgumentError.value(name, 'name', 'is blank');
    }
    final id = await _serially(
      () => _idOf(
        name,
        colorName,
        fromJellyfin: fromJellyfin,
        jellyfinId: jellyfinId,
      ),
    );
    await _refresh();
    return id;
  }

  /// Renames and recolours the tag [id]. A name another tag has merges the
  /// two (see [TagRepository]). Throws an [ArgumentError] for a blank name.
  Future<void> update(
    String id, {
    required String name,
    required String colorName,
  }) async {
    if (tidyTagName(name).isEmpty) {
      throw ArgumentError.value(name, 'name', 'is blank');
    }
    await _serially(() async {
      // What it was made for stays, as does what it stands for.
      final tag = (await _read()).byId(id);
      await _gateway.updateTagPayload(
        id,
        encodeTagPayload(
          (name: name, colorName: colorName),
          fromJellyfin: tag?.fromJellyfin ?? false,
          jellyfinId: tag?.jellyfinId,
        ),
      );
    });
    await _refresh();
  }

  /// Gives the card [cardId] exactly the tags [tagIds]: the missing ones
  /// are added, the others taken away. Tags gone in the meantime are left
  /// out. Returns the tagging after, which those following get too.
  ///
  /// It reads the card's own tags and the whole tagging once, after: the
  /// tags known are those last read while anyone follows them, kept up to
  /// date by every change (a tap in a session's picker had read everything
  /// three times; 1 Dec 2026).
  Future<Tagging> setTagsOf(String cardId, Set<String> tagIds) =>
      _serially(() async {
        final known = _tagging.hasListener ? _tagging.value : null;
        final tags =
            known?.all ??
            [
              for (final row in await _gateway.tags()) ?_decode(row),
            ];
        final exists = {for (final tag in tags) tag.id};
        final rows = await _gateway.cardTagsOf(cardId);
        final has = {for (final row in rows) row.tagId};
        await _gateway.deleteCardTags({
          for (final row in rows)
            if (!tagIds.contains(row.tagId)) row.id,
        });
        await _gateway.insertCardTags([
          for (final tagId in tagIds)
            if (!has.contains(tagId) && exists.contains(tagId))
              (cardId: cardId, tagId: tagId),
        ]);
        final tagging = await _read();
        if (!_tagging.isClosed && _tagging.hasListener) {
          _tagging.add(tagging);
        }
        return tagging;
      });

  /// Gives the note [noteId] exactly the tags [tagIds]: the missing ones
  /// are added, the others taken away. Tags gone in the meantime are left
  /// out.
  Future<void> setTagsOfNote(String noteId, Set<String> tagIds) async {
    await _serially(() async {
      final tagging = await _read();
      final rows = [
        for (final row in await _gateway.noteTags())
          if (row.noteId == noteId) row,
      ];
      final has = {for (final row in rows) row.tagId};
      await _gateway.deleteNoteTags({
        for (final row in rows)
          if (!tagIds.contains(row.tagId)) row.id,
      });
      await _gateway.insertNoteTags([
        for (final tagId in tagIds)
          if (!has.contains(tagId) && tagging.byId(tagId) != null)
            (noteId: noteId, tagId: tagId),
      ]);
    });
    await _refresh();
  }

  /// Gives the learning path [pathId] exactly the tags [tagIds]: the missing
  /// ones are added, the others taken away. Tags gone in the meantime are
  /// left out.
  Future<void> setTagsOfPath(String pathId, Set<String> tagIds) async {
    await _serially(() async {
      final tagging = await _read();
      final rows = [
        for (final row in await _gateway.pathTags())
          if (row.pathId == pathId) row,
      ];
      final has = {for (final row in rows) row.tagId};
      await _gateway.deletePathTags({
        for (final row in rows)
          if (!tagIds.contains(row.tagId)) row.id,
      });
      await _gateway.insertPathTags([
        for (final tagId in tagIds)
          if (!has.contains(tagId) && tagging.byId(tagId) != null)
            (pathId: pathId, tagId: tagId),
      ]);
    });
    await _refresh();
  }

  /// Gives each card the tags [tagNamesByCard] names, making those missing
  /// (as made for Jellyfin when [fromJellyfin] names them, in the colour
  /// [colorNames] gives their name in any case), with one read of
  /// the tags rather than one per name: a word added from the dictionary
  /// gets four at once, and every read takes in each card's tags. A name in
  /// any case is the tag it names. Returns each tag's id by its name as
  /// given. Throws an [ArgumentError] for a blank name, writing nothing.
  Future<Map<String, String>> addTagsNamed(
    Map<String, Set<String>> tagNamesByCard, {
    Set<String> fromJellyfin = const {},
    Map<String, String> colorNames = const {},

    /// What the tags made for Jellyfin stand for, by their names as given:
    /// each is the tag standing for the same, whatever it is called now.
    Map<String, JellyfinTagId> jellyfinIds = const {},
  }) async {
    final names = {for (final names in tagNamesByCard.values) ...names};
    if (names.any((name) => tidyTagName(name).isEmpty)) {
      throw ArgumentError.value(names, 'tagNamesByCard', 'names a blank tag');
    }
    final ids = await _serially(() async {
      final tagging = await _read();
      final made = <String, String>{};
      final ids = <String, String>{};
      for (final name in names) {
        ids[name] =
            await _existingId(tagging, name, jellyfinIds[name]) ??
            (made[canonicalTagName(name)] ??= await _gateway.insertTag(
              encodeTagPayload(
                (
                  name: name,
                  colorName:
                      colorNames[canonicalTagName(name)] ?? defaultTagColorName,
                ),
                fromJellyfin: fromJellyfin.contains(name),
                jellyfinId: jellyfinIds[name],
              ),
            ));
      }
      await _gateway.insertCardTags([
        for (final MapEntry(key: cardId, value: names)
            in tagNamesByCard.entries)
          for (final tagId in {for (final name in names) ids[name]!})
            if (!tagging.of(cardId).any((tag) => tag.id == tagId))
              (cardId: cardId, tagId: tagId),
      ]);
      return ids;
    });
    await _refresh();
    return ids;
  }

  /// Gives cards more tags at once: each card in [tagIdsByCard] the tags
  /// listed for it that it hasn't got yet. Tags gone in the meantime are left
  /// out.
  Future<void> addTags(Map<String, Set<String>> tagIdsByCard) async {
    await _serially(() async {
      final tagging = await _read();
      final has = {
        for (final row in await _gateway.cardTags()) (row.cardId, row.tagId),
      };
      await _gateway.insertCardTags([
        for (final MapEntry(key: cardId, value: tagIds) in tagIdsByCard.entries)
          for (final tagId in tagIds)
            if (!has.contains((cardId, tagId)) && tagging.byId(tagId) != null)
              (cardId: cardId, tagId: tagId),
      ]);
    });
    await _refresh();
  }

  /// Takes the tags [tagIds] from the cards [cardIds] at once, as one
  /// change: a browser's hundreds of cards, where taking them from each
  /// card on its own read every card's tags three times a card.
  Future<void> removeTags(Set<String> cardIds, Set<String> tagIds) async {
    await _serially(() async {
      await _gateway.deleteCardTags({
        for (final row in await _gateway.cardTags())
          if (cardIds.contains(row.cardId) && tagIds.contains(row.tagId))
            row.id,
      });
    });
    await _refresh();
  }

  /// Deletes the tag [id] from every card, note and path and then itself;
  /// returns what
  /// [restore] needs to undo that. Its name is blanked first: the sync
  /// engine keeps deleted rows until the whole space is deleted (ADR 0002,
  /// rule 2).
  Future<DeletedTag> delete(String id) async {
    final deleted = await _serially(() async {
      final tagging = await _read();
      final tag = tagging.byId(id);
      if (tag == null) {
        return (
          name: '',
          colorName: defaultTagColorName,
          cardIds: <String>{},
          noteIds: <String>{},
          pathIds: <String>{},
        );
      }
      await _deleteTag(id);
      return (
        name: tag.name,
        colorName: tag.colorName,
        cardIds: tagging.cardsWith(id),
        noteIds: tagging.notesWith(id),
        pathIds: tagging.pathsWith(id),
      );
    });
    await _refresh();
    return deleted;
  }

  /// Undoes deleting a tag: a tag of its name and colour, on its cards,
  /// notes and paths.
  Future<void> restore(DeletedTag deleted) async {
    if (deleted.name.isEmpty) {
      return;
    }
    await _serially(() async {
      final id = await _idOf(deleted.name, deleted.colorName);
      final tagging = await _read();
      final hasCards = tagging.cardsWith(id);
      await _gateway.insertCardTags([
        for (final cardId in deleted.cardIds)
          if (!hasCards.contains(cardId)) (cardId: cardId, tagId: id),
      ]);
      final hasNotes = tagging.notesWith(id);
      await _gateway.insertNoteTags([
        for (final noteId in deleted.noteIds)
          if (!hasNotes.contains(noteId)) (noteId: noteId, tagId: id),
      ]);
      final hasPaths = tagging.pathsWith(id);
      await _gateway.insertPathTags([
        for (final pathId in deleted.pathIds)
          if (!hasPaths.contains(pathId)) (pathId: pathId, tagId: id),
      ]);
    });
    await _refresh();
  }

  /// Stops following changes.
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _tagging.close();
  }

  /// Runs [action] once everything before it is done.
  Future<T> _serially<T>(Future<T> Function() action) => _queue.run(action);

  /// The refresh waiting in the queue, not started yet: changes meanwhile
  /// (a card change, a note change and a sync, all for one edit) wait for
  /// it rather than each reading everything again.
  Future<void>? _waitingRefresh;

  // A failed read goes to the listeners and never ends the queue: the next
  // change refreshes again.
  Future<void> _refresh() => _waitingRefresh ??= _serially(() async {
    // Started: what changes from now on needs a refresh of its own.
    _waitingRefresh = null;
    // Nobody following: whoever starts to has them read.
    if (_tagging.isClosed || !_tagging.hasListener) {
      return;
    }
    try {
      final tagging = await _read();
      if (!_tagging.isClosed) {
        _tagging.add(tagging);
      }
    } on Object catch (error, st) {
      log('Reading tags failed', name: 'Tags', error: error);
      if (!_tagging.isClosed) {
        _tagging.addError(error, st);
      }
    }
  });

  /// Reads the tagging, folding tags of one name first; call it only in
  /// [_serially].
  Future<Tagging> _read() async {
    final tags = [for (final row in await _gateway.tags()) ?_decode(row)];
    final rows = await _gateway.cardTags();
    final noteRows = await _gateway.noteTags();
    final pathRows = await _gateway.pathTags();
    if (await _fold(tags, rows, noteRows, pathRows)) {
      return await _read();
    }
    final known = {for (final tag in tags) tag.id};
    final tagIdsByCard = <String, Set<String>>{};
    for (final row in rows) {
      if (known.contains(row.tagId)) {
        (tagIdsByCard[row.cardId] ??= {}).add(row.tagId);
      }
    }
    final tagIdsByNote = <String, Set<String>>{};
    for (final row in noteRows) {
      if (known.contains(row.tagId)) {
        (tagIdsByNote[row.noteId] ??= {}).add(row.tagId);
      }
    }
    final tagIdsByPath = <String, Set<String>>{};
    for (final row in pathRows) {
      if (known.contains(row.tagId)) {
        (tagIdsByPath[row.pathId] ??= {}).add(row.tagId);
      }
    }
    return Tagging(
      tags..sort((a, b) => compareTagNames(a.name, b.name)),
      tagIdsByCard,
      tagIdsByNote,
      tagIdsByPath,
    );
  }

  /// Folds every name's tags into the one with the smallest id; returns
  /// whether there were any to fold.
  Future<bool> _fold(
    List<Tag> tags,
    List<CardTagRow> rows,
    List<NoteTagRow> noteRows,
    List<PathTagRow> pathRows,
  ) async {
    final byName = <String, List<Tag>>{};
    for (final tag in tags) {
      (byName[canonicalTagName(tag.name)] ??= []).add(tag);
    }
    var folded = false;
    for (final sameName in byName.values.where((tags) => tags.length > 1)) {
      final keeper = sameName.reduce(
        (a, b) => a.id.compareTo(b.id) <= 0 ? a : b,
      );
      final others = {
        for (final tag in sameName)
          if (tag.id != keeper.id) tag.id,
      };
      final kept = {
        for (final row in rows)
          if (row.tagId == keeper.id) row.cardId,
      };
      await _gateway.insertCardTags([
        for (final cardId in {
          for (final row in rows)
            if (others.contains(row.tagId)) row.cardId,
        })
          if (!kept.contains(cardId)) (cardId: cardId, tagId: keeper.id),
      ]);
      final keptNotes = {
        for (final row in noteRows)
          if (row.tagId == keeper.id) row.noteId,
      };
      await _gateway.insertNoteTags([
        for (final noteId in {
          for (final row in noteRows)
            if (others.contains(row.tagId)) row.noteId,
        })
          if (!keptNotes.contains(noteId)) (noteId: noteId, tagId: keeper.id),
      ]);
      final keptPaths = {
        for (final row in pathRows)
          if (row.tagId == keeper.id) row.pathId,
      };
      await _gateway.insertPathTags([
        for (final pathId in {
          for (final row in pathRows)
            if (others.contains(row.tagId)) row.pathId,
        })
          if (!keptPaths.contains(pathId)) (pathId: pathId, tagId: keeper.id),
      ]);
      for (final other in others) {
        await _deleteTag(other);
      }
      folded = true;
    }
    return folded;
  }

  /// The id of the tag named [name]: an existing one ([_existingId]), or
  /// a new one in [colorName], made [fromJellyfin] if asked, standing for
  /// [jellyfinId]; call it only in [_serially].
  Future<String> _idOf(
    String name,
    String colorName, {
    bool fromJellyfin = false,
    JellyfinTagId? jellyfinId,
  }) async =>
      await _existingId(await _read(), name, jellyfinId) ??
      await _gateway.insertTag(
        encodeTagPayload(
          (name: name, colorName: colorName),
          fromJellyfin: fromJellyfin,
          jellyfinId: jellyfinId,
        ),
      );

  /// The tag in [tagging] that [name] is, standing for [jellyfinId] if
  /// made for Jellyfin: the one standing for the same, whatever it is
  /// called now (decided 2026-10-16); else the one of that name, which
  /// takes [jellyfinId] when it was made for Jellyfin before tags kept
  /// one; null for none. Call it only in [_serially].
  Future<String?> _existingId(
    Tagging tagging,
    String name,
    JellyfinTagId? jellyfinId,
  ) async {
    if (jellyfinId != null) {
      for (final tag in tagging.all) {
        if (tag.jellyfinId case final id? when id.sameAs(jellyfinId)) {
          return tag.id;
        }
      }
    }
    final named = tagging.named(name);
    if (named != null &&
        jellyfinId != null &&
        named.fromJellyfin &&
        named.jellyfinId == null) {
      await _gateway.updateTagPayload(
        named.id,
        encodeTagPayload(
          (name: named.name, colorName: named.colorName),
          fromJellyfin: true,
          jellyfinId: jellyfinId,
        ),
      );
    }
    return named?.id;
  }

  /// Blanks the tag [id], then deletes it from every card and itself.
  Future<void> _deleteTag(String id) async {
    await _gateway.updateTagPayload(id, redactedPayload);
    await _gateway.deleteTag(id);
  }

  /// The tag in [row], or null for a row this app can't read: one written
  /// by a newer app version, or one being deleted.
  Tag? _decode(TagRow row) {
    try {
      final (:name, :colorName) = decodeTagPayload(row.payload);
      return Tag(
        id: row.id,
        name: name,
        colorName: colorName,
        fromJellyfin: tagPayloadFromJellyfin(row.payload),
        jellyfinId: tagPayloadJellyfinId(row.payload),
      );
    } on FormatException catch (error) {
      log('Skipped tag ${row.id}: ${error.message}', name: 'Tags');
      return null;
    }
  }
}
