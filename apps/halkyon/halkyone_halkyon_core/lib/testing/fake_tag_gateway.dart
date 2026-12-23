import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/tag/data/tag_gateway.dart';

/// A [TagGateway] in memory: ids are `tag-001`, `tag-002`, … and
/// `card-tag-001`, … and `note-tag-001`, …, in the order of creation as UUID
/// v7s are, and the
/// `receiveRemote…` methods play a sync that brought changes.
class FakeTagGateway() implements TagGateway {
  final _tags = <String, ByteData>{};
  final _cardTags = <String, CardTagRow>{};
  final _noteTags = <String, NoteTagRow>{};
  final _pathTags = <String, PathTagRow>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextTag = 1;
  var _nextCardTag = 1;
  var _nextNoteTag = 1;
  var _nextPathTag = 1;

  /// Every tag payload written, in order, as (id, payload).
  final writes = <(String, ByteData)>[];

  /// The ids of the deleted tags, in order.
  final deleted = <String>[];

  /// When set, reading the tags fails with it.
  Exception? failReads;

  /// How often the cards' tags were read: every card's, so reading them is
  /// what costs.
  int cardTagReads = 0;

  /// How many tags cards have, in all.
  int get cardTagCount => _cardTags.length;

  /// Stores the tag [id] as if another device had written it and a sync had
  /// brought it here.
  void receiveRemoteTag(String id, ByteData payload) {
    _tags[id] = payload;
    _remoteChanges.add(null);
  }

  /// Gives the card [cardId] the tag [tagId] as if another device had done
  /// it and a sync had brought it here.
  void receiveRemoteCardTag(String id, String cardId, String tagId) {
    _cardTags[id] = (id: id, cardId: cardId, tagId: tagId);
    _remoteChanges.add(null);
  }

  /// Gives the note [noteId] the tag [tagId] as if another device had done
  /// it and a sync had brought it here.
  void receiveRemoteNoteTag(String id, String noteId, String tagId) {
    _noteTags[id] = (id: id, noteId: noteId, tagId: tagId);
    _remoteChanges.add(null);
  }

  /// Gives the learning path [pathId] the tag [tagId] as if another device
  /// had done it and a sync had brought it here.
  void receiveRemotePathTag(String id, String pathId, String tagId) {
    _pathTags[id] = (id: id, pathId: pathId, tagId: tagId);
    _remoteChanges.add(null);
  }

  @override
  Future<List<TagRow>> tags() async {
    if (failReads case final error?) {
      throw error;
    }
    return [
      for (final MapEntry(key: id, value: payload) in _tags.entries)
        (id: id, payload: payload),
    ];
  }

  @override
  Future<List<CardTagRow>> cardTags() async {
    cardTagReads++;
    return [..._cardTags.values];
  }

  @override
  Future<List<CardTagRow>> cardTagsOf(String cardId) async => [
    for (final row in _cardTags.values)
      if (row.cardId == cardId) row,
  ];

  @override
  Future<List<NoteTagRow>> noteTags() async => [..._noteTags.values];

  @override
  Future<List<PathTagRow>> pathTags() async => [..._pathTags.values];

  @override
  Future<String> insertTag(ByteData payload) async {
    final id = 'tag-${_padded(_nextTag++)}';
    _tags[id] = payload;
    writes.add((id, payload));
    return id;
  }

  @override
  Future<void> updateTagPayload(String id, ByteData payload) async {
    if (_tags.containsKey(id)) {
      _tags[id] = payload;
      writes.add((id, payload));
    }
  }

  @override
  Future<void> deleteTag(String id) async {
    _cardTags.removeWhere((_, row) => row.tagId == id);
    _noteTags.removeWhere((_, row) => row.tagId == id);
    _pathTags.removeWhere((_, row) => row.tagId == id);
    _tags.remove(id);
    deleted.add(id);
  }

  @override
  Future<void> insertCardTags(
    Iterable<({String cardId, String tagId})> assignments,
  ) async {
    for (final (:cardId, :tagId) in assignments) {
      final id = 'card-tag-${_padded(_nextCardTag++)}';
      _cardTags[id] = (id: id, cardId: cardId, tagId: tagId);
    }
  }

  @override
  Future<void> deleteCardTags(Set<String> ids) async {
    _cardTags.removeWhere((id, _) => ids.contains(id));
  }

  @override
  Future<void> insertNoteTags(
    Iterable<({String noteId, String tagId})> assignments,
  ) async {
    for (final (:noteId, :tagId) in assignments) {
      final id = 'note-tag-${_padded(_nextNoteTag++)}';
      _noteTags[id] = (id: id, noteId: noteId, tagId: tagId);
    }
  }

  @override
  Future<void> deleteNoteTags(Set<String> ids) async {
    _noteTags.removeWhere((id, _) => ids.contains(id));
  }

  @override
  Future<void> insertPathTags(
    Iterable<({String pathId, String tagId})> assignments,
  ) async {
    for (final (:pathId, :tagId) in assignments) {
      final id = 'path-tag-${_padded(_nextPathTag++)}';
      _pathTags[id] = (id: id, pathId: pathId, tagId: tagId);
    }
  }

  @override
  Future<void> deletePathTags(Set<String> ids) async {
    _pathTags.removeWhere((id, _) => ids.contains(id));
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;

  String _padded(int number) => '$number'.padLeft(3, '0');
}
