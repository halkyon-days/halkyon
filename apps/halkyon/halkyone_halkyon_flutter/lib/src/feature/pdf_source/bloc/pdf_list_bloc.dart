import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_deletions.dart';

/// The order the Files tab lists PDFs in.
enum PdfSort() {
  /// In the person's own order, as Reorder put them (as added, until then);
  /// the default, e.g. a reading order (decided 2026-10-08).
  custom,

  /// By title, A to Z.
  name,

  /// The most recently added first.
  newest,

  /// The first added first.
  oldest,

  /// The largest file first.
  largest,
}

/// A PDF as its row shows it: how many cards and notes are tied to it, how
/// large its file is, and how far it is read.
typedef PdfRow = ({
  PdfSource source,
  int cards,
  int notes,
  int? byteSize,
  int? furthestPage,
});

/// What importing a file came to, and the title it was for.
typedef PdfImportOutcome = ({PdfImport result, String title});

/// A studyset's PDFs through every change, in the order chosen, leaving out
/// those whose deletion can still be undone; and importing, moving,
/// renaming, deadlines and reading marks for them.
class PdfListBloc(
  final PdfSourceRepository _pdfs,
  final PdfDeletions _deletions,
  final CardRepository _cards,
  final NoteRepository _notes,
  final AssetRepository _assets,
  final String _studysetId,
) extends Bloc<PdfListEvent, PdfListState> {
  this : super(const PdfListState()) {
    on<PdfListEventStarted>(_onStarted);
    on<PdfListEventSorted>(
      (event, emit) => emit(_listed(state.copyWith(sort: event.sort))),
    );
    on<PdfListEventImportRequested>(
      (event, emit) => _import(emit, event.bytes, event.fileName, false),
    );
    on<PdfListEventImportedAgain>((event, emit) async {
      if (_lastImport case (final bytes, final fileName)) {
        await _import(emit, bytes, fileName, true);
      }
    });
    on<PdfListEventMoveRequested>((event, emit) {
      // The list takes the new order at once; the stored one follows.
      emit(
        state.copyWith(
          rows: movedTo(
            state.rows,
            (row) => row.source.id == event.id,
            event.toIndex,
          ),
        ),
      );
      return _pdfs.move(
        _studysetId,
        event.id,
        toIndex: event.toIndex,
        hidden: _pending,
      );
    });
    on<PdfListEventRenamed>(
      (event, emit) => _pdfs.rename(event.pdfId, event.title),
    );
    on<PdfListEventDeadlineSet>(
      (event, emit) => _pdfs.setDeadline(event.pdfId, event.deadline),
    );
    on<PdfListEventFinished>((event, emit) => _pdfs.finish(event.pdfId));
    on<PdfListEventReadingReset>(
      (event, emit) => _pdfs.resetReading(event.pdfId),
    );
  }

  List<PdfSource>? _sources;
  var _furthest = <String, int>{};
  var _cardsOf = <String, int>{};
  var _notesOf = <String, int>{};
  final _sizes = <String, int>{};
  var _pending = <String>{};

  /// The last file asked to be imported, for adding a duplicate anyway.
  (Uint8List, String)? _lastImport;

  Future<void> _onStarted(
    PdfListEventStarted event,
    Emitter<PdfListState> emit,
  ) async {
    await Future.wait([
      emit.forEach(
        _pdfs.watch(_studysetId),
        onData: (sources) {
          _sources = sources;
          unawaited(_readSizes(sources));
          return _listed(state);
        },
        onError: (error, _) {
          log('Reading PDFs failed', name: 'PDFs', error: error);
          return state.copyWith(loaded: true, failed: true);
        },
      ),
      emit.forEach(
        _pdfs.watchReading(_studysetId),
        onData: (furthest) {
          _furthest = furthest;
          return _listed(state);
        },
      ),
      emit.forEach(
        _cards.watch(_studysetId),
        onData: (cards) {
          _cardsOf = _countBySource([
            for (final Card card in cards)
              card.content.source?.pdfId ?? card.content.web?.webId,
          ]);
          return _listed(state);
        },
      ),
      emit.forEach(
        _notes.watch(_studysetId),
        onData: (notes) {
          _notesOf = _countBySource([
            for (final Note note in notes)
              note.content.source?.pdfId ?? note.content.web?.webId,
          ]);
          return _listed(state);
        },
      ),
      emit.forEach(
        _deletions.watchPending(),
        onData: (pending) {
          _pending = pending;
          return _listed(state);
        },
      ),
    ]);
  }

  /// Reads the sizes of files not read before, then lists anew.
  Future<void> _readSizes(List<PdfSource> sources) async {
    var read = false;
    for (final source in sources.where((source) => source.content.hasFile)) {
      final assetId = source.content.assetId;
      if (!_sizes.containsKey(assetId)) {
        if (await _assets.byteSizeOf(assetId) case final size?) {
          _sizes[assetId] = size;
          read = true;
        }
      }
    }
    if (read && !isClosed) {
      add(PdfListEventSorted(state.sort));
    }
  }

  Future<void> _import(
    Emitter<PdfListState> emit,
    Uint8List bytes,
    String fileName,
    bool evenIfThere,
  ) async {
    _lastImport = (bytes, fileName);
    emit(state.copyWith(importing: true));
    final PdfImport result;
    try {
      result = await _pdfs.import(
        _studysetId,
        bytes: bytes,
        fileName: fileName,
        evenIfThere: evenIfThere,
      );
    } on Object catch (error) {
      log('Importing a PDF failed', name: 'PDFs', error: error);
      emit(state.copyWith(importing: false));
      rethrow;
    }
    if (result is! PdfAlreadyThere) {
      _lastImport = null;
    }
    emit(
      state.copyWith(
        importing: false,
        importOutcome: (result: result, title: titleFromFileName(fileName)),
      ),
    );
  }

  PdfListState _listed(PdfListState state) {
    final sources = _sources;
    if (sources == null) {
      return state;
    }
    final rows = <PdfRow>[
      for (final source in sources)
        if (!_pending.contains(source.id))
          (
            source: source,
            cards: _cardsOf[source.id] ?? 0,
            notes: _notesOf[source.id] ?? 0,
            byteSize: _sizes[source.content.assetId],
            furthestPage: _furthest[source.id],
          ),
    ];
    // The repository lists them in the person's order.
    switch (state.sort) {
      case PdfSort.custom:
        break;
      case PdfSort.name:
        rows.sort(
          (a, b) => a.source.content.title.toLowerCase().compareTo(
            b.source.content.title.toLowerCase(),
          ),
        );
      case PdfSort.newest:
        rows.sort((a, b) => b.source.id.compareTo(a.source.id));
      case PdfSort.oldest:
        rows.sort((a, b) => a.source.id.compareTo(b.source.id));
      case PdfSort.largest:
        rows.sort((a, b) => (b.byteSize ?? 0).compareTo(a.byteSize ?? 0));
    }
    return state.copyWith(loaded: true, failed: false, rows: rows);
  }
}

Map<String, int> _countBySource(List<String?> pdfIds) {
  final counts = <String, int>{};
  for (final id in pdfIds) {
    if (id != null) {
      counts.update(id, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  return counts;
}

/// A studyset's PDFs, as the Files tab shows them.
final class const PdfListState({
  /// Whether the PDFs were read.
  final bool loaded = false,

  /// The PDFs, in [sort]'s order.
  final List<PdfRow> rows = const [],

  /// The order chosen.
  final PdfSort sort = PdfSort.custom,

  /// Whether a file is being imported.
  final bool importing = false,

  /// What the last import came to; a new one each time.
  final PdfImportOutcome? importOutcome,

  /// Whether the last read failed; the next change reads again.
  final bool failed = false,
}) with Equatable {
  /// This state with some fields replaced.
  PdfListState copyWith({
    bool? loaded,
    List<PdfRow>? rows,
    PdfSort? sort,
    bool? importing,
    PdfImportOutcome? importOutcome,
    bool? failed,
  }) => PdfListState(
    loaded: loaded ?? this.loaded,
    rows: rows ?? this.rows,
    sort: sort ?? this.sort,
    importing: importing ?? this.importing,
    importOutcome: importOutcome ?? this.importOutcome,
    failed: failed ?? this.failed,
  );

  @override
  List<Object?> get props => [
    loaded,
    rows,
    sort,
    importing,
    importOutcome,
    failed,
  ];
}

/// What happens in the Files tab.
sealed class const PdfListEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The tab opens: follow the PDFs, their reading, cards, notes and the
/// deletions.
final class const PdfListEventStarted() extends PdfListEvent;

/// The person chose the order [sort].
final class const PdfListEventSorted(final PdfSort sort) extends PdfListEvent {
  @override
  List<Object?> get props => [sort];
}

/// Move the PDF [id] to [toIndex] in the person's order.
final class const PdfListEventMoveRequested(
  /// The PDF's id.
  final String id,

  /// Where it goes, counted in the list without it.
  final int toIndex,
) extends PdfListEvent {
  @override
  List<Object?> get props => [id, toIndex];
}

/// The person picked [bytes], a file named [fileName], to add.
final class const PdfListEventImportRequested({
  required final Uint8List bytes,
  required final String fileName,
}) extends PdfListEvent {
  // The bytes may be 100 MB: compared by identity.
  @override
  List<Object?> get props => [identityHashCode(bytes), fileName];
}

/// The person wants the file the studyset holds already added again.
final class const PdfListEventImportedAgain() extends PdfListEvent;

/// The person retitled the PDF [pdfId] [title].
final class const PdfListEventRenamed(final String pdfId, final String title)
    extends PdfListEvent {
  @override
  List<Object?> get props => [pdfId, title];
}

/// The person set the reading deadline of the PDF [pdfId], or removed it.
final class const PdfListEventDeadlineSet(
  final String pdfId,
  final ReadingDeadline? deadline,
) extends PdfListEvent {
  @override
  List<Object?> get props => [pdfId, deadline];
}

/// The person marked the PDF [pdfId] as read to its end.
final class const PdfListEventFinished(final String pdfId)
    extends PdfListEvent {
  @override
  List<Object?> get props => [pdfId];
}

/// The person started reading the PDF [pdfId] afresh.
final class const PdfListEventReadingReset(final String pdfId)
    extends PdfListEvent {
  @override
  List<Object?> get props => [pdfId];
}
