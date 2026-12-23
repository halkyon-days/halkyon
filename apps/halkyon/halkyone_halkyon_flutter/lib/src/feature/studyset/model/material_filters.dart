import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';

/// Which of a studyset's learning paths are started and which completed,
/// by their ids, as the path list knows them.
typedef PathsProgress = ({Set<String> started, Set<String> completed});

/// How far a learning path has come, as its filter names it.
enum PathProgress() {
  /// No step done yet.
  notStarted,

  /// A step done, not all of them.
  underWay,

  /// Every step done.
  done;

  /// How far the path [id] has come in [progress].
  static PathProgress of(String id, PathsProgress progress) =>
      progress.completed.contains(id)
      ? done
      : progress.started.contains(id)
      ? underWay
      : notStarted;
}

/// What narrows a studyset's notes and learning paths in their tabs (the
/// developer's, 19 Dec 2026): a tag each, and the paths' progress, any of
/// those chosen; with the person's [tagging], to know what has which tag.
/// Flashcards have filters of their own, in their list.
final class const MaterialFilters({
  /// The person's tagging.
  final Tagging tagging = Tagging.empty,

  /// The tag the notes narrow to; null for none.
  final String? noteTag,

  /// The tag the paths narrow to; null for none.
  final String? pathTag,

  /// How far the paths shown have come, any of them; none for all.
  final Set<PathProgress> pathProgress = const {},
}) with Equatable {
  /// Whether the note [id] shows.
  bool showsNote(String id) => _has(tagging.ofNote(id), noteTag);

  /// Whether the path [id] shows, given the paths' [progress].
  bool showsPath(String id, PathsProgress progress) =>
      _has(tagging.ofPath(id), pathTag) &&
      (pathProgress.isEmpty ||
          pathProgress.contains(PathProgress.of(id, progress)));

  /// How many filters narrow the notes.
  int get notesNarrowing => noteTag == null ? 0 : 1;

  /// How many filters narrow the paths: the tag, and each progress chosen.
  int get pathsNarrowing => (pathTag == null ? 0 : 1) + pathProgress.length;

  /// The tags any of the notes [ids] have, by name: those to narrow to.
  List<Tag> tagsOfNotes(Iterable<String> ids) =>
      _tagsOf([for (final id in ids) ...tagging.ofNote(id)]);

  /// The tags any of the paths [ids] have, by name.
  List<Tag> tagsOfPaths(Iterable<String> ids) =>
      _tagsOf([for (final id in ids) ...tagging.ofPath(id)]);

  /// These filters with the notes narrowed to [tag]; null for none.
  MaterialFilters withNoteTag(String? tag) => MaterialFilters(
    tagging: tagging,
    noteTag: tag,
    pathTag: pathTag,
    pathProgress: pathProgress,
  );

  /// These filters with the paths narrowed to [tag]; null for none.
  MaterialFilters withPathTag(String? tag) => MaterialFilters(
    tagging: tagging,
    noteTag: noteTag,
    pathTag: tag,
    pathProgress: pathProgress,
  );

  /// These filters with the paths narrowed to [progress]; none for all.
  MaterialFilters withPathProgress(Set<PathProgress> progress) =>
      MaterialFilters(
        tagging: tagging,
        noteTag: noteTag,
        pathTag: pathTag,
        pathProgress: progress,
      );

  /// These filters with the person's [tagging] as it changed.
  MaterialFilters withTagging(Tagging tagging) => MaterialFilters(
    tagging: tagging,
    noteTag: noteTag,
    pathTag: pathTag,
    pathProgress: pathProgress,
  );

  static bool _has(List<Tag> tags, String? tagId) =>
      tagId == null || tags.any((tag) => tag.id == tagId);

  /// [tags] once each, in the tagging's order (by name).
  List<Tag> _tagsOf(List<Tag> tags) {
    final ids = {for (final tag in tags) tag.id};
    return [
      for (final tag in tagging.all)
        if (ids.contains(tag.id)) tag,
    ];
  }

  @override
  List<Object?> get props => [tagging, noteTag, pathTag, pathProgress];
}
