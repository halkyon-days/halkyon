import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

/// The person's tagging: their tags and the cards, notes and learning paths
/// that have them, as read at one moment.
final class const Tagging(
  /// Every tag, by name.
  final List<Tag> all,

  /// The ids of the tags each card has, by the card's id.
  final Map<String, Set<String>> _tagIdsByCard, [

  /// The ids of the tags each note has, by the note's id.
  final Map<String, Set<String>> _tagIdsByNote = const {},

  /// The ids of the tags each learning path has, by the path's id.
  final Map<String, Set<String>> _tagIdsByPath = const {},
]) with Equatable {
  /// No tags at all.
  static const empty = Tagging([], {});

  /// The tag [id], or null when there is none.
  Tag? byId(String id) => all.where((tag) => tag.id == id).firstOrNull;

  /// The tag named [name], compared as a [canonicalTagName], or null when
  /// there is none.
  Tag? named(String name) {
    final canonical = canonicalTagName(name);
    return all
        .where((tag) => canonicalTagName(tag.name) == canonical)
        .firstOrNull;
  }

  /// The tags the card [cardId] has, by name.
  List<Tag> of(String cardId) => _tagsIn(_tagIdsByCard[cardId]);

  /// The tags the note [noteId] has, by name.
  List<Tag> ofNote(String noteId) => _tagsIn(_tagIdsByNote[noteId]);

  /// The tags the learning path [pathId] has, by name.
  List<Tag> ofPath(String pathId) => _tagsIn(_tagIdsByPath[pathId]);

  /// The ids of the tags [refs] refer to: by id, or by name once the id is
  /// gone. So a renamed tag is still found, and so is one folded into another
  /// of its name; a deleted one is not.
  Set<String> idsOf(Iterable<TagRef> refs) => {
    for (final ref in refs) ?(byId(ref.id) ?? named(ref.name))?.id,
  };

  /// The cards that have the tag [tagId].
  Set<String> cardsWith(String tagId) => {
    for (final MapEntry(key: card, value: ids) in _tagIdsByCard.entries)
      if (ids.contains(tagId)) card,
  };

  /// The notes that have the tag [tagId].
  Set<String> notesWith(String tagId) => {
    for (final MapEntry(key: note, value: ids) in _tagIdsByNote.entries)
      if (ids.contains(tagId)) note,
  };

  /// The learning paths that have the tag [tagId].
  Set<String> pathsWith(String tagId) => {
    for (final MapEntry(key: path, value: ids) in _tagIdsByPath.entries)
      if (ids.contains(tagId)) path,
  };

  /// The tags with the ids [ids], by name.
  List<Tag> _tagsIn(Set<String>? ids) => [
    for (final tag in all)
      if (ids?.contains(tag.id) ?? false) tag,
  ];

  @override
  List<Object?> get props => [
    all,
    _tagIdsByCard,
    _tagIdsByNote,
    _tagIdsByPath,
  ];
}
