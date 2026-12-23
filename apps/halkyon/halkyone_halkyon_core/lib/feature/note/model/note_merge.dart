import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_revision.dart';

/// A note's content, merged from its revisions by [mergeNoteRevisions].
typedef MergedNote = Merged<NoteField, NoteContent>;

/// Merges a note's [revisions] title and body apart, or null without any:
/// see [mergeRevisionsOf].
MergedNote? mergeNoteRevisions(Iterable<NoteRevision> revisions) =>
    mergeRevisionsOf(revisions, fields: NoteField.values);
