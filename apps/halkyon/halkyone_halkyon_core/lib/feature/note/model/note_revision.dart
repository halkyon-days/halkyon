import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';

/// One version of a note's content, never changed once written (ADR 0001,
/// rule 2): editing appends a revision whose [parents] are the versions the
/// edit started from.
final class const NoteRevision({
  /// A UUID v7, made on the device that wrote it; ids sort by creation.
  @override required final String id,

  /// The revisions this one replaces: none for a note's first, several when
  /// it resolves a conflict.
  @override required final Set<String> parents,

  /// The note's content as of this revision.
  @override required final NoteContent content,

  /// When it was written; null for an id that doesn't say.
  final DateTime? writtenAt,
}) with Equatable implements Revision<NoteContent> {
  @override
  List<Object?> get props => [id, parents, content, writtenAt];
}
