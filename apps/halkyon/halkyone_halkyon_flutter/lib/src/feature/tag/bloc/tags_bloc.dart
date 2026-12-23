import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';

/// A studyset whose tags alone show: those of the cards, notes and
/// learning paths in it and in everything inside it (the developer's, 18
/// Dec 2026; notes and paths since 19 Dec 2026), or with `wholeTree` those
/// of its whole tree, from the studyset at its top down.
typedef TagScope = ({
  String studysetId,
  StudysetRepository studysets,
  CardRepository cards,
  NoteRepository notes,
  LearningPathRepository paths,
  bool wholeTree,
});

/// The ids of the cards, notes and learning paths a [TagScope] holds.
typedef ItemsInScope = ({
  Set<String> cards,
  Set<String> notes,
  Set<String> paths,
});

/// Shows the person's tags and creates, changes and deletes them; the
/// tagging follows every change, local or synced. Within a [_scope], the
/// tags shown are those of its cards, notes and paths, and those of
/// nothing at all, which belong to no studyset (one just made among
/// them).
class TagsBloc(final TagRepository _tags, {final TagScope? _scope})
    extends Bloc<TagsEvent, TagsState> {
  this : super(const TagsStateLoading()) {
    on<TagsEventStarted>(
      (event, emit) => emit.forEach(
        // In order: each tagging with what is in scope as it came.
        _tags.watch().asyncMap(
          (tagging) async =>
              TagsStateLoaded(tagging, inScope: await _inScope()),
        ),
        onData: (state) => state,
        onError: (_, _) => const TagsStateFailed(),
      ),
    );
    on<TagsEventCreateRequested>(
      (event, emit) => _tags.create(
        event.content.name,
        colorName: event.content.colorName,
      ),
    );
    on<TagsEventUpdateRequested>(
      (event, emit) => _tags.update(
        event.id,
        name: event.content.name,
        colorName: event.content.colorName,
      ),
    );
    on<TagsEventDeleteRequested>((event, emit) async {
      _deleting = _tags.delete(event.id);
      await _deleting;
    });
    on<TagsEventUndoDeleteRequested>((event, emit) async {
      final deleting = _deleting;
      _deleting = null;
      if (deleting != null) {
        await _tags.restore(await deleting);
      }
    });
  }

  /// The last deletion, which an undo takes back.
  Future<DeletedTag>? _deleting;

  /// What the scope holds, or null without one.
  Future<ItemsInScope?> _inScope() async {
    final scope = _scope;
    if (scope == null) {
      return null;
    }
    try {
      final all = await scope.studysets.all();
      final from = scope.wholeTree
          ? ancestorsOf(scope.studysetId, all).firstOrNull?.id ??
                scope.studysetId
          : scope.studysetId;
      final subtree = subtreeOf(from, all);
      return (
        cards: {
          for (final card in await scope.cards.cardsIn(subtree)) card.id,
        },
        notes: {
          for (final id in subtree)
            for (final note in await scope.notes.notesOf(id)) note.id,
        },
        paths: {
          for (final id in subtree)
            for (final path in await scope.paths.pathsOf(id)) path.id,
        },
      );
    } on Object catch (error) {
      // Unread, every tag shows.
      log('Reading the cards in scope failed', name: 'Tags', error: error);
      return null;
    }
  }
}

/// What happens to the person's tags.
sealed class const TagsEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Follow the person's tags.
final class const TagsEventStarted() extends TagsEvent;

/// Create a tag with [content]; a name that exists already is that tag.
final class const TagsEventCreateRequested(
  /// The new tag's name and colour.
  final TagContent content,
) extends TagsEvent {
  @override
  List<Object?> get props => [content];
}

/// Rename and recolour the tag [id]; a name another tag has merges the two.
final class const TagsEventUpdateRequested(
  /// The tag's id.
  final String id,

  /// Its new name and colour.
  final TagContent content,
) extends TagsEvent {
  @override
  List<Object?> get props => [id, content];
}

/// Delete the tag [id] from every card and then itself.
final class const TagsEventDeleteRequested(
  /// The tag's id.
  final String id,
) extends TagsEvent {
  @override
  List<Object?> get props => [id];
}

/// Undo the last deletion: a tag of its name and colour, on its cards.
final class const TagsEventUndoDeleteRequested() extends TagsEvent;

/// The person's tags, as the sheets show them.
sealed class const TagsState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Reading the tags.
final class const TagsStateLoading() extends TagsState;

/// The tags couldn't be read; the next change tries again.
final class const TagsStateFailed() extends TagsState;

/// The tags and what has them.
final class const TagsStateLoaded(
  /// The person's tagging.
  final Tagging tagging, {

  /// What the studyset the tags are shown for holds, or null for all of
  /// them.
  final ItemsInScope? inScope,
}) extends TagsState {
  /// The tags shown, in order: those of a card, note or path in scope, and
  /// those of nothing at all.
  List<Tag> get shown {
    final scope = inScope;
    if (scope == null) {
      return tagging.all;
    }
    bool shows(Tag tag) {
      final cards = tagging.cardsWith(tag.id);
      final notes = tagging.notesWith(tag.id);
      final paths = tagging.pathsWith(tag.id);
      return (cards.isEmpty && notes.isEmpty && paths.isEmpty) ||
          cards.any(scope.cards.contains) ||
          notes.any(scope.notes.contains) ||
          paths.any(scope.paths.contains);
    }

    return [
      for (final tag in tagging.all)
        if (shows(tag)) tag,
    ];
  }

  /// How many cards, notes and learning paths have the tag [tagId].
  int countOf(String tagId) =>
      tagging.cardsWith(tagId).length +
      tagging.notesWith(tagId).length +
      tagging.pathsWith(tagId).length;

  @override
  List<Object?> get props => [tagging, inScope];
}
