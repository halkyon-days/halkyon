import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_progress_repository.dart';

/// What happens in the library.
sealed class const StudysetListEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The library opens: follow the person's studysets and their cards.
final class const StudysetListEventStarted() extends StudysetListEvent;

/// Create a studyset with [content], in the library or inside the
/// studyset the list shows the children of.
final class const StudysetListEventCreateRequested(
  /// The new studyset's content.
  final StudysetContent content,
) extends StudysetListEvent {
  @override
  List<Object?> get props => [content];
}

/// Move the studyset [id] to [toIndex] among its siblings.
final class const StudysetListEventReorderRequested(
  /// The studyset's id.
  final String id, {

  /// Where it goes among its siblings.
  required final int toIndex,
}) extends StudysetListEvent {
  @override
  List<Object?> get props => [id, toIndex];
}

/// Move the studyset [id] into [parentId], or to the top level when that is
/// null.
final class const StudysetListEventMoveRequested(
  /// The studyset's id.
  final String id, {

  /// Where it goes.
  required final String? parentId,

  /// A new studyset to make at the top level and move it into, in place of
  /// [parentId].
  final StudysetContent? into,
}) extends StudysetListEvent {
  @override
  List<Object?> get props => [id, parentId, into];
}

/// Replace the content of the studyset [id] with [content].
final class const StudysetListEventContentChanged(
  /// The studyset's id.
  final String id,

  /// Its new content.
  final StudysetContent content,
) extends StudysetListEvent {
  @override
  List<Object?> get props => [id, content];
}

/// Star [studyset], or take its star away.
final class const StudysetListEventStarToggled(
  /// The studyset as the library shows it.
  final Studyset studyset,
) extends StudysetListEvent {
  @override
  List<Object?> get props => [studyset];
}

/// Give the studyset [id] back the star it had since [since], as an Undo
/// of taking it away does.
final class const StudysetListEventStarRestored(
  /// The studyset's id.
  final String id,

  /// When it was starred.
  final DateTime since,
) extends StudysetListEvent {
  @override
  List<Object?> get props => [id, since];
}

/// Archive the studyset [id].
final class const StudysetListEventArchiveRequested(
  /// The studyset's id.
  final String id,
) extends StudysetListEvent {
  @override
  List<Object?> get props => [id];
}

/// Take the studyset [id] out of the archive.
final class const StudysetListEventUnarchiveRequested(
  /// The studyset's id.
  final String id,
) extends StudysetListEvent {
  @override
  List<Object?> get props => [id];
}

/// Bring the studyset [id] back from Recently deleted.
final class const StudysetListEventRestoreRequested(
  /// The studyset's id.
  final String id,
) extends StudysetListEvent {
  @override
  List<Object?> get props => [id];
}

/// Start the progress in the studyset [id], and in what is inside it,
/// afresh: of every card, of reading its PDFs, of its learning paths, as
/// asked.
final class const StudysetListEventResetRequested(
  /// The studyset's id.
  final String id, {

  /// Whether the cards start afresh.
  final bool cards = true,

  /// Whether reading the PDFs starts afresh.
  final bool pdfs = false,

  /// Whether the learning paths start afresh.
  final bool paths = false,
}) extends StudysetListEvent {
  @override
  List<Object?> get props => [id, cards, pdfs, paths];
}

/// How much in a studyset and inside it has progress to start afresh: its
/// flashcards, the PDFs read some way, the learning paths with a step done.
typedef StudysetProgressParts = ({int cards, int pdfs, int paths});

/// Undo the last fresh start.
final class const StudysetListEventResetUndone() extends StudysetListEvent;

/// The studysets couldn't be read: read them again.
final class const StudysetListEventRetried() extends StudysetListEvent;

/// Work out the studysets' progress again, as after a study session.
final class const StudysetListEventProgressRefreshRequested()
    extends StudysetListEvent;

/// The person's studysets, as the library shows them.
sealed class const StudysetListState() with Equatable {
  /// The progress of the studyset [id]; null until it is worked out.
  StudyProgress? progressOf(String id) => switch (this) {
    StudysetListStateLoaded(:final progress) => progress[id],
    _ => null,
  };
}

/// Reading the studysets.
final class const StudysetListStateLoading() extends StudysetListState {
  @override
  List<Object?> get props => const [];
}

/// The studysets couldn't be read; the next change tries again.
final class const StudysetListStateFailed() extends StudysetListState {
  @override
  List<Object?> get props => const [];
}

/// The studysets listed, with their progress: in the library, those at the
/// top level, the most recently changed first;
/// inside a studyset, its children in their order.
final class const StudysetListStateLoaded(
  /// The studysets listed.
  final List<Studyset> studysets, {

  /// Each studyset's progress, by its id, and inside a studyset also that
  /// studyset's own, with everything inside it; a studyset without one is
  /// still being worked out.
  final Map<String, StudyProgress> progress = const {},

  /// In the library, the studysets waiting in Recently deleted, the most
  /// recently deleted first; inside a studyset none.
  final List<Studyset> deleted = const [],
}) extends StudysetListState {
  @override
  List<Object?> get props => [studysets, progress, deleted];
}

/// The library: the person's studysets with the progress of their cards
/// and how many notes and paths they hold (worked out once for every list,
/// [StudysetProgressRepository]), following every change, local or synced,
/// and those waiting in Recently deleted; creates, edits, stars, archives,
/// restores and starts studysets afresh. Given a [_parentId], it lists that
/// studyset's children instead, for its topics, and creates studysets
/// inside it.
///
/// Deleting goes to the person's `StudysetDeletions` directly (see
/// `deleteStudysetWithUndo`): it outlives the screen it started on.
class StudysetListBloc(
  final StudysetRepository _studysets,
  final StudysetProgressRepository _progressOfAll,
  final CardRepository _cards,
  final LearningPathRepository _paths,
  final PdfSourceRepository _pdfs,
  final ReviewRepository _reviews,
  final PathProgressRepository _pathProgress, {

  /// The studyset whose children to list; the library's top level when
  /// null.
  final String? _parentId,
}) extends Bloc<StudysetListEvent, StudysetListState> {
  this : super(const StudysetListStateLoading()) {
    on<StudysetListEventStarted>(_onStarted);
    on<StudysetListEventCreateRequested>(
      (event, emit) => _studysets.create(event.content, parentId: _parentId),
    );
    on<StudysetListEventMoveRequested>((event, emit) async {
      final parentId = switch (event.into) {
        final content? => await _studysets.create(content),
        null => event.parentId,
      };
      await _studysets.move(event.id, parentId: parentId);
    });
    on<StudysetListEventReorderRequested>((event, emit) {
      // The list takes the new order at once; the stored one follows.
      if (state case StudysetListStateLoaded(
        :final studysets,
        :final progress,
        :final deleted,
      )) {
        emit(
          StudysetListStateLoaded(
            movedTo(studysets, (each) => each.id == event.id, event.toIndex),
            progress: progress,
            deleted: deleted,
          ),
        );
      }
      return _studysets.reorder(event.id, toIndex: event.toIndex);
    });
    on<StudysetListEventContentChanged>(
      (event, emit) => _studysets.updateContent(event.id, event.content),
    );
    on<StudysetListEventStarToggled>(
      (event, emit) => event.studyset.isStarred
          ? _studysets.unstar(event.studyset.id)
          : _studysets.star(event.studyset.id),
    );
    on<StudysetListEventStarRestored>(
      (event, emit) => _studysets.star(event.id, since: event.since),
    );
    on<StudysetListEventArchiveRequested>(
      (event, emit) => _studysets.archive(event.id),
    );
    on<StudysetListEventUnarchiveRequested>(
      (event, emit) => _studysets.unarchive(event.id),
    );
    on<StudysetListEventRestoreRequested>(
      (event, emit) => _studysets.restore(event.id),
    );
    on<StudysetListEventProgressRefreshRequested>(
      (event, emit) => _progressOfAll.refresh(),
    );
    on<StudysetListEventRetried>((event, emit) => _studysets.reread());
    on<StudysetListEventResetRequested>((event, emit) async {
      _resetting = _reset(event);
      await _resetting;
      add(const StudysetListEventProgressRefreshRequested());
    });
    on<StudysetListEventResetUndone>((event, emit) async {
      final resetting = _resetting;
      _resetting = null;
      if (resetting != null) {
        await (await resetting)();
        add(const StudysetListEventProgressRefreshRequested());
      }
    });
  }

  /// The last fresh start, as what undoes it.
  Future<Future<void> Function()>? _resetting;

  /// Starts afresh what [event] asks for, in the studyset and what is
  /// inside it; returns what undoes it.
  Future<Future<void> Function()> _reset(
    StudysetListEventResetRequested event,
  ) async {
    final parts = await _progressIn(event.id);
    final at = clock.now().toUtc();
    final cardIds = event.cards ? parts.cardIds : const <String>[];
    await _reviews.reset(cardIds, at);
    final pdfIds = event.pdfs ? parts.pdfIds : const <String>{};
    final pdfsAt = pdfIds.isEmpty ? null : await _pdfs.resetReadings(pdfIds);
    final stepIds = event.paths ? parts.stepIds : const <String>{};
    final stepsAt = stepIds.isEmpty ? null : await _pathProgress.reset(stepIds);
    return () async {
      await _reviews.undoReset(cardIds, at);
      if (pdfsAt != null) {
        await _pdfs.undoResetReadings(pdfIds, pdfsAt);
      }
      if (stepsAt != null) {
        await _pathProgress.undoReset(stepIds, stepsAt);
      }
    };
  }

  /// What has progress in the studyset [id] and inside it, to start
  /// afresh: every card, the PDFs read some way, and the steps of the
  /// learning paths with a step done.
  Future<
    ({
      List<String> cardIds,
      Set<String> pdfIds,
      int paths,
      Set<String> stepIds,
    })
  >
  _progressIn(String id) async {
    final cardIds = <String>[];
    final pdfIds = <String>{};
    final stepIds = <String>{};
    var paths = 0;
    for (final studysetId in subtreeOf(id, _studysetsRead)) {
      for (final card in await _cards.cardsOf(studysetId)) {
        cardIds.add(card.id);
      }
      final pdfs = {
        for (final pdf in await _pdfs.sourcesOf(studysetId)) pdf.id,
      };
      if (pdfs.isNotEmpty) {
        for (final MapEntry(key: pdfId, value: page)
            in (await _pdfs.furthestPages(pdfIds: pdfs)).entries) {
          if (page > 0) {
            pdfIds.add(pdfId);
          }
        }
      }
      for (final path in await _paths.pathsOf(studysetId)) {
        final steps = await _paths.stepsOf(path.id);
        final progress = await _pathProgress.of({
          for (final step in steps) step.id: step.kind,
        });
        if (progress.values.any((step) => step.done)) {
          paths++;
          stepIds.addAll([for (final step in steps) step.id]);
        }
      }
    }
    return (cardIds: cardIds, pdfIds: pdfIds, paths: paths, stepIds: stepIds);
  }

  /// How much in the studyset [id] and inside it a fresh start could take
  /// back to the beginning: its flashcards, the PDFs read some way, the
  /// learning paths with a step done.
  Future<StudysetProgressParts> progressParts(String id) async {
    final parts = await _progressIn(id);
    return (
      cards: parts.cardIds.length,
      pdfs: parts.pdfIds.length,
      paths: parts.paths,
    );
  }

  /// The progress of every studyset as last worked out.
  var _progressRead = const <String, StudyProgress>{};

  /// The person's studysets as last read.
  var _studysetsRead = const <Studyset>[];

  /// In the library, the studysets waiting in Recently deleted, as last
  /// read.
  var _deletedRead = const <Studyset>[];

  /// The studysets listed, in order.
  List<Studyset> get _shown => switch (_parentId) {
    null => _inLibraryOrder(_studysetsRead),
    final parentId => childrenOf(parentId, _studysetsRead),
  };

  /// The list as last read, with the progress last worked out.
  StudysetListStateLoaded get _loaded => StudysetListStateLoaded(
    _shown,
    progress: _progressRead,
    deleted: _deletedRead,
  );

  Future<void> _onStarted(
    StudysetListEventStarted event,
    Emitter<StudysetListState> emit,
  ) => Future.wait([
    emit.forEach(
      _studysets.watchAll(),
      onData: (studysets) {
        _studysetsRead = studysets;
        return _loaded;
      },
      onError: (_, _) => const StudysetListStateFailed(),
    ),
    if (_parentId == null)
      emit.onEach(
        _studysets.watchDeleted(),
        onData: (deleted) {
          _deletedRead = deleted;
          if (state is StudysetListStateLoaded) {
            emit(_loaded);
          }
        },
        onError: (_, _) {},
      ),
    emit.onEach(
      _progressOfAll.watch(),
      onData: (progress) {
        _progressRead = progress;
        if (state is StudysetListStateLoaded) {
          emit(_loaded);
        }
      },
    ),
  ]);
}

/// The top-level studysets, the most recently changed first (decided
/// 2026-10-01), favourites among them (the developer's, 17 Nov 2026; they
/// had come first). Studysets from before changes were recorded come last,
/// the newest of them first: ids are time-ordered.
List<Studyset> _inLibraryOrder(List<Studyset> all) => [...topLevel(all)]
  ..sort(
    (a, b) => switch ((a.updatedAt, b.updatedAt)) {
      (final a?, final b?) when a != b => b.compareTo(a),
      (_?, null) => -1,
      (null, _?) => 1,
      _ => b.id.compareTo(a.id),
    },
  );
