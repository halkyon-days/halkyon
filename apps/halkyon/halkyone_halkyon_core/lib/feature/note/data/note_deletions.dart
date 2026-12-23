import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';

/// The person's note deletions, which can be undone for a moment (see
/// [DelayedDeletions]). Once the time to undo is over, the note is blanked
/// and deleted.
class NoteDeletions(NoteRepository notes, {super.undoWindow})
    extends DelayedDeletions {
  this : super(notes.delete, logName: 'Notes');
}
