import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';

/// A note as the app shows it: its revisions merged (`mergeNoteRevisions`).
final class const Note({
  /// A UUID v7, made on the device that created it.
  required final String id,

  /// Where the note stands among its studyset's notes: a fractional index.
  required final String position,

  /// The current content. For a field in [conflicts], the newest version
  /// shows until the person chooses.
  required final NoteContent content,

  /// The revisions its content is merged from: all current heads.
  required final Set<String> heads,

  /// The fields changed differently on different devices, with every
  /// version, oldest first.
  final Map<NoteField, List<Object?>> conflicts = const {},

  /// When it was last edited, here or on another device: its newest
  /// revision; null when the revision doesn't say.
  final DateTime? editedAt,
}) with Equatable {
  /// Whether devices changed a field differently and the person has to
  /// choose.
  bool get hasConflict => conflicts.isNotEmpty;

  @override
  List<Object?> get props => [
    id,
    position,
    content,
    heads,
    conflicts,
    editedAt,
  ];
}
