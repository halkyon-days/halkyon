import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart' show PickedLargeFile;
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/read_picked.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';

/// Importing an archive: read, then shown with what it holds, then, once
/// confirmed, imported, its progress told, until done, aborted (what it
/// wrote deleted) or failed with why.
///
/// A library's archive (ADR 0055, D11) holds one archive per top-level
/// studyset, imported one after another; aborted or failing, the one under
/// way is deleted as a single import's is, and those imported before stay.
class ArchiveImportCubit(
  final ArchiveReader _reader,
  final ArchiveImporter _importer,
) extends Cubit<ArchiveImportState> {
  this : super(const ArchiveImportStateReading());

  final _abort = AbortSignal();

  /// Reads the archive in [bytes].
  Future<void> start(Uint8List bytes) => _start(() => _reader.read(bytes));

  /// Reads the archive the person picked, from its path where it has one
  /// ([readPicked]).
  Future<void> startPicked(PickedLargeFile file) =>
      _start(() => readPicked(_reader, file));

  Future<void> _start(Future<List<ImportArchive>> Function() read) async {
    try {
      final archives = await read();
      if (archives.isEmpty) {
        emit(const ArchiveImportStateFailed(ArchiveProblem.unreadable));
        return;
      }
      emit(
        ArchiveImportStateReady(
          archives: archives,
          titles: [for (final archive in archives) archiveTitle(archive)],
        ),
      );
    } on ArchiveUnreadable catch (error) {
      emit(ArchiveImportStateFailed(error.problem));
    } on Object {
      emit(const ArchiveImportStateFailed(ArchiveProblem.unreadable));
    }
  }

  /// Imports the archives read, one after another.
  Future<void> confirm() async {
    if (state case ArchiveImportStateReady(:final archives, :final titles)) {
      final done = <ArchiveImported>[];
      ArchiveImportStateRunning running(
        WorkProgress<ArchiveImportStage>? progress,
      ) => ArchiveImportStateRunning(
        archives: archives,
        titles: titles,
        at: done.length,
        progress: progress,
        aborting: _abort.aborted,
      );

      emit(running(null));
      try {
        for (final archive in archives) {
          done.add(
            await _importer.import(
              archive,
              abort: _abort,
              onProgress: (progress) => emit(running(progress)),
            ),
          );
          if (done.length < archives.length) {
            _abort.check();
            emit(running(null));
          }
        }
        emit(ArchiveImportStateDone(done));
      } on WorkAborted {
        emit(ArchiveImportStateAborted(kept: done.length));
      } on Object {
        emit(ArchiveImportStateFailed(null, kept: done.length));
      }
    }
  }

  /// Stops the import under way, which then deletes what it wrote.
  void abort() {
    if (state case final ArchiveImportStateRunning running
        when !running.aborting) {
      _abort.abort();
      emit(running.aborted());
    }
  }
}

/// Where an import of an archive is.
sealed class const ArchiveImportState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The archive is being read.
final class const ArchiveImportStateReading() extends ArchiveImportState;

/// The [archives] read, one per top-level studyset (one alone but for a
/// library's), titled [titles], wait to be imported.
final class const ArchiveImportStateReady({
  required final List<ImportArchive> archives,
  required final List<String> titles,
}) extends ArchiveImportState {
  /// Whether it is a library's, rather than a studyset's.
  bool get isLibrary => archives.length > 1;

  @override
  List<Object?> get props => [archives, titles];
}

/// The [archives] are being imported: the one [at] (from 0) as far as
/// [progress] (none told yet: starting), or, [aborting], what it wrote
/// being deleted.
final class const ArchiveImportStateRunning({
  required final List<ImportArchive> archives,
  required final List<String> titles,
  required final int at,
  final WorkProgress<ArchiveImportStage>? progress,
  final bool aborting = false,
}) extends ArchiveImportState {
  /// Whether it is a library's, rather than a studyset's.
  bool get isLibrary => archives.length > 1;

  /// This state, abort asked for.
  ArchiveImportStateRunning aborted() => ArchiveImportStateRunning(
    archives: archives,
    titles: titles,
    at: at,
    progress: progress,
    aborting: true,
  );

  @override
  List<Object?> get props => [archives, titles, at, progress, aborting];
}

/// The import was aborted, and what the one under way wrote deleted; the
/// [kept] studysets imported before it stay (a library's).
final class const ArchiveImportStateAborted({final int kept = 0})
    extends ArchiveImportState {
  @override
  List<Object?> get props => [kept];
}

/// The archives were imported: [results], one per top-level studyset.
final class const ArchiveImportStateDone(
  final List<ArchiveImported> results,
) extends ArchiveImportState {
  @override
  List<Object?> get props => [results];
}

/// Reading or importing failed: the archive's [problem], or null for an
/// import that broke off (the instance out of reach, say), the [kept]
/// studysets imported before it staying (a library's).
final class const ArchiveImportStateFailed(
  final ArchiveProblem? problem, {
  final int kept = 0,
}) extends ArchiveImportState {
  @override
  List<Object?> get props => [problem, kept];
}
