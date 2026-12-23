import 'dart:developer';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package_reader.dart';

/// Importing one Anki package into the studyset [_studysetId]: reading it,
/// choosing how, and bringing it in. Without a studyset it goes into a new
/// one of its own, made only once the import starts, so that closing the
/// sheet before leaves nothing behind. Aborted, it deletes what it wrote
/// (decided 9 Nov 2026).
class AnkiImportBloc(
  final AnkiPackageReader _reader,
  final AnkiImporter _importer,
  final AssetRepository _assets,
  final String? _studysetId,
) extends Bloc<AnkiImportEvent, AnkiImportState> {
  this : super(const AnkiImportStateReading()) {
    on<AnkiImportEventStarted>(_onStarted);
    on<AnkiImportEventOptionsChanged>((event, emit) {
      if (state case final AnkiImportStateReady ready) {
        emit(AnkiImportStateReady(ready.summary, event.options));
      }
    });
    on<AnkiImportEventConfirmed>(_onConfirmed);
    on<AnkiImportEventAborted>((event, emit) {
      if (state case final AnkiImportStateRunning running
          when !running.aborting) {
        _abort.abort();
        emit(
          AnkiImportStateRunning(
            running.summary,
            running.options,
            running.progress,
            aborting: true,
          ),
        );
      }
    });
  }

  final _abort = AbortSignal();

  AnkiPackage? _package;

  /// The name of the package's file, without its extension.
  var _fileTitle = '';

  Future<void> _onStarted(
    AnkiImportEventStarted event,
    Emitter<AnkiImportState> emit,
  ) async {
    final AnkiPackage package;
    try {
      package = await _reader.read(event.bytes);
    } on AnkiPackageException catch (error) {
      log('Reading an Anki package failed', name: 'Anki', error: error);
      emit(AnkiImportStateFailed(error.problem));
      return;
    }
    _package = package;
    final name = event.fileName;
    final dot = name.lastIndexOf('.');
    _fileTitle = dot > 0 ? name.substring(0, dot) : name;
    final collection = package.collection;
    final media = referencedMedia(collection);
    final room = media.isEmpty ? null : await _assets.room();
    final summary = AnkiImportSummary(
      notes: collection.notes.length,
      decks: collection.deckPaths.length,
      hasReviews: collection.hasReviews,
      files: media.length,
      fileBytes: media.fold(
        0,
        (sum, name) => sum + (package.mediaSize(name) ?? 0),
      ),
      roomLeft: room == null
          ? null
          : (room.limitBytes - room.usedBytes).clamp(0, room.limitBytes),
    );
    emit(
      AnkiImportStateReady(
        summary,
        AnkiImportOptions(
          mode: AnkiImportMode.flatten,
          // Whoever exported the history or the files most likely wants
          // them.
          keepProgress: summary.hasReviews,
          includeMedia: summary.files > 0,
        ),
      ),
    );
  }

  Future<void> _onConfirmed(
    AnkiImportEventConfirmed event,
    Emitter<AnkiImportState> emit,
  ) async {
    final package = _package;
    if (state case final AnkiImportStateReady ready when package != null) {
      final options = ready.options;
      emit(AnkiImportStateRunning(ready.summary, options, null));
      String? made;
      try {
        final result = await _importer.import(
          package,
          studysetId:
              _studysetId ??
              (made = await _importer.newStudysetFor(
                package,
                fallbackTitle: _fileTitle,
              )),
          mode: options.mode,
          keepProgress: options.keepProgress && ready.summary.hasReviews,
          includeMedia: options.includeMedia,
          onProgress: (progress) => emit(
            AnkiImportStateRunning(
              ready.summary,
              options,
              progress,
              aborting: _abort.aborted,
            ),
          ),
          abort: _abort,
          madeForIt: made != null,
        );
        emit(AnkiImportStateDone(result, options.mode));
      } on WorkAborted {
        emit(const AnkiImportStateAborted());
      } on Exception catch (error) {
        log('Importing an Anki package failed', name: 'Anki', error: error);
        if (made != null) {
          try {
            await _importer.discardIfEmpty(made);
          } on Object catch (error) {
            log('Discarding its studyset failed', name: 'Anki', error: error);
          }
        }
        emit(const AnkiImportStateFailed(null));
      }
    }
  }
}

/// What a package holds, for choosing how to import it.
class const AnkiImportSummary({
  /// How many notes it has: the cards it makes, at most.
  required final int notes,

  /// How many decks hold its notes.
  required final int decks,

  /// Whether it has a review history.
  required final bool hasReviews,

  /// How many images and sounds its notes show.
  required final int files,

  /// How much room those take, in bytes.
  final int fileBytes = 0,

  /// How much room the person has left on the server, in bytes; null when
  /// unknown (no connection, or no files to import).
  final int? roomLeft,
}) with Equatable {
  /// Whether its notes are in more than one deck.
  bool get hasSubdecks => decks > 1;

  /// Whether its files would take more room than the person has left: those
  /// that don't fit stay on this device. (Files they have already don't take
  /// more, so it may fit nonetheless.)
  bool get filesMayNotFit => roomLeft != null && fileBytes > roomLeft!;

  @override
  List<Object?> get props => [
    notes,
    decks,
    hasReviews,
    files,
    fileBytes,
    roomLeft,
  ];
}

/// How to import a package.
class const AnkiImportOptions({
  /// How its decks become studysets.
  required final AnkiImportMode mode,

  /// Whether its review history comes over.
  required final bool keepProgress,

  /// Whether its images and sounds come over.
  required final bool includeMedia,
}) with Equatable {
  /// These options with the given ones changed.
  AnkiImportOptions copyWith({
    AnkiImportMode? mode,
    bool? keepProgress,
    bool? includeMedia,
  }) => AnkiImportOptions(
    mode: mode ?? this.mode,
    keepProgress: keepProgress ?? this.keepProgress,
    includeMedia: includeMedia ?? this.includeMedia,
  );

  @override
  List<Object?> get props => [mode, keepProgress, includeMedia];
}

/// What happens while importing.
sealed class const AnkiImportEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The package in [bytes] is to be imported: read it.
final class const AnkiImportEventStarted(
  /// The package.
  final Uint8List bytes, {

  /// The name of its file, which names a new studyset for a package
  /// without decks.
  final String fileName = '',
}) extends AnkiImportEvent {
  @override
  List<Object?> get props => [bytes, fileName];
}

/// Import as [options] say.
final class const AnkiImportEventOptionsChanged(
  /// The options.
  final AnkiImportOptions options,
) extends AnkiImportEvent {
  @override
  List<Object?> get props => [options];
}

/// Bring the package in.
final class const AnkiImportEventConfirmed() extends AnkiImportEvent;

/// Stop bringing it in, and delete what came.
final class const AnkiImportEventAborted() extends AnkiImportEvent;

/// How far an import is.
sealed class const AnkiImportState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Reading the package.
final class const AnkiImportStateReading() extends AnkiImportState;

/// It can't be imported: a package it can't read, why ([problem]), or an
/// import that broke off (null).
final class const AnkiImportStateFailed(
  /// Why the package can't be read; null when the import broke off.
  final AnkiPackageProblem? problem,
) extends AnkiImportState {
  @override
  List<Object?> get props => [problem];
}

/// Read: what it holds, and how to import it.
final class const AnkiImportStateReady(
  /// What it holds.
  final AnkiImportSummary summary,

  /// How to import it.
  final AnkiImportOptions options,
) extends AnkiImportState {
  @override
  List<Object?> get props => [summary, options];
}

/// Importing, as far as [progress], or, [aborting], deleting what it
/// wrote.
final class const AnkiImportStateRunning(
  /// What it holds.
  final AnkiImportSummary summary,

  /// How it is imported.
  final AnkiImportOptions options,

  /// How far it got; none told yet as it starts.
  final WorkProgress<AnkiImportStage>? progress, {
  final bool aborting = false,
}) extends AnkiImportState {
  @override
  List<Object?> get props => [summary, options, progress, aborting];
}

/// Aborted, what it wrote deleted.
final class const AnkiImportStateAborted() extends AnkiImportState;

/// Imported.
final class const AnkiImportStateDone(
  /// What it brought.
  final AnkiImportResult result,

  /// How its decks became studysets.
  final AnkiImportMode mode,
) extends AnkiImportState {
  @override
  List<Object?> get props => [result, mode];
}
