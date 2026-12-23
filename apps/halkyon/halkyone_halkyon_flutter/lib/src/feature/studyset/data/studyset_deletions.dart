import 'dart:async';

import 'package:clock/clock.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';

/// What becomes of the person's deleted studysets (decided 2026-10-12, as
/// Vaia has it). Deleting one marks it ([delete]): it waits in Recently
/// deleted for [Studyset.keptWhenDeleted] with everything inside it, out of
/// every other list
/// and of studying, and can be restored until then ([restore]). After that,
/// whichever of the person's devices looks next deletes it for good
/// ([deleteExpired]: as the person's data opens and after every sync),
/// and Delete now does at once ([deleteForGood]). Deleting for good blanks
/// and deletes the studysets of its subtree, what is inside first, each with
/// its cards, notes, learning paths and PDFs, since blanking can't be undone
/// (ADR 0002, rule 2).
///
/// The instance can't do it: it can't read what is sealed, and never writes
/// into a person's space. So a studyset
/// deleted by someone who never opens the app again stays deleted, not
/// gone, as the rest of what they left does.
class StudysetDeletions(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final NoteRepository _notes,
  final LearningPathRepository _paths,
  final PdfSourceRepository _pdfs,
  final PracticeRepository _practice,
) {
  // One deletion for good at a time: two would both delete what is inside
  // a studyset that is inside the other's.
  final _queue = SerialQueue();
  StreamSubscription<void>? _checks;

  /// Deletes the studyset [id], with everything inside it: it waits in
  /// Recently deleted for [Studyset.keptWhenDeleted].
  Future<void> delete(String id) => _studysets.markDeleted(id);

  /// Brings the studyset [id] back from Recently deleted.
  Future<void> restore(String id) => _studysets.restore(id);

  /// Deletes the studyset [id] for good, with everything inside it, which
  /// takes a moment: Recently deleted leaves it out at once, and shows it
  /// again where deleting it fails, with what is left of it; then this
  /// throws as the deletion did.
  Future<void> deleteForGood(String id) async {
    _studysets.leaving(id);
    try {
      await _queue.run(() => _deleteSubtree(id));
    } finally {
      // Read again before it may show: gone, or as much of it as is left.
      await _studysets.reread();
      _studysets.stay(id);
    }
  }

  /// Deletes for good the studysets whose time in Recently deleted is over,
  /// now and whenever [checks] fires (a sync that went through, which may have
  /// brought deletions from another device).
  void deleteExpiredOn(Stream<void> checks) {
    unawaited(deleteExpired());
    _checks = checks.listen((_) => unawaited(deleteExpired()));
  }

  /// Deletes for good the studysets whose time in Recently deleted is over.
  Future<void> deleteExpired() => _queue.run(() async {
    try {
      final now = clock.now();
      for (final studyset in recentlyDeleted(await _studysets.withDeleted())) {
        if (!studyset.goesAt!.isAfter(now)) {
          await _deleteSubtree(studyset.id);
        }
      }
    } on Object catch (error, st) {
      // The next check tries again.
      reportError(
        'Deleting expired studysets failed',
        name: 'Studysets',
        error: error,
        stackTrace: st,
      );
    }
  });

  /// Stops checking, and waits for a deletion under way to finish.
  Future<void> dispose() async {
    await _checks?.cancel();
    await _queue.run(() async {});
  }

  Future<void> _deleteSubtree(String id) async {
    // What is inside first, so no studyset is ever left without its parent;
    // each studyset's content before it, so none outlives its studyset.
    for (final studysetId in subtreeOf(
      id,
      await _studysets.withDeleted(),
    ).reversed) {
      await _cards.deleteAllOf(studysetId);
      await _notes.deleteAllOf(studysetId);
      await _paths.deleteAllOf(studysetId);
      await _pdfs.deleteAllOf(studysetId);
      await _practice.deleteAllOf(studysetId);
      await _studysets.delete(studysetId);
    }
  }
}
