import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart' show CoalescingRunner;
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';

/// A PDF not read to its last page yet, and how far it is read.
typedef UnfinishedPdf = ({PdfSource pdf, int furthestPage});

/// How far the learning paths and the PDFs of a studyset and everything
/// inside it have come.
final class const MaterialProgressState({
  /// The steps of every path.
  required final int steps,

  /// The steps done.
  required final int stepsDone,

  /// The paths.
  required final int paths,

  /// The paths with every step done.
  required final int pathsDone,

  /// How many PDFs there are.
  required final int pdfs,

  /// The PDFs not read to their last page, those begun first, else in the
  /// order of the studysets and their files.
  required final List<UnfinishedPdf> unfinished,
}) with Equatable {
  @override
  List<Object?> get props => [
    steps,
    stepsDone,
    paths,
    pathsDone,
    pdfs,
    unfinished,
  ];
}

/// Reads how far the learning paths and PDFs of the studysets
/// [_studysetIds] (a studyset and everything inside it, in tree order) have
/// come, and again after every change of a path, an answer, a PDF or its
/// reading; null until read.
class MaterialProgressCubit(
  final LearningPathRepository _paths,
  final PathProgressRepository _progress,
  final PdfSourceRepository _pdfs,
  final List<String> _studysetIds,
) extends Cubit<MaterialProgressState?> {
  this : super(null) {
    _changes = [
      for (final changes in [_paths.changes, _progress.changes, _pdfs.changes])
        changes.listen((_) => unawaited(_reads.run())),
    ];
    unawaited(_reads.run());
  }

  late final List<StreamSubscription<void>> _changes;

  /// Reads how far they have come, one read at a time: changes during one
  /// (a sync brings many) make one more after it, not one each.
  late final _reads = CoalescingRunner(
    () async {
      if (isClosed) {
        return;
      }
      final progress = await _progressNow();
      if (!isClosed) {
        emit(progress);
      }
    },
    onError: (error, _) =>
        log('Reading how far paths and PDFs have come failed', error: error),
  );

  Future<MaterialProgressState> _progressNow() async {
    var steps = 0;
    var stepsDone = 0;
    var paths = 0;
    var pathsDone = 0;
    var pdfs = 0;
    final begun = <UnfinishedPdf>[];
    final notBegun = <UnfinishedPdf>[];
    for (final id in _studysetIds) {
      for (final path in await _paths.pathsOf(id)) {
        final pathSteps = await _paths.stepsOf(path.id);
        final progress = await _progress.of({
          for (final step in pathSteps) step.id: step.kind,
        });
        final done = pathSteps
            .where((step) => progress[step.id]?.done ?? false)
            .length;
        paths++;
        steps += pathSteps.length;
        stepsDone += done;
        if (pathSteps.isNotEmpty && done == pathSteps.length) {
          pathsDone++;
        }
      }
      final sources = await _pdfs.sourcesOf(id);
      if (sources.isEmpty) {
        continue;
      }
      final furthest = await _pdfs.furthestPages(
        pdfIds: {for (final source in sources) source.id},
      );
      for (final source in sources) {
        pdfs++;
        final page = furthest[source.id] ?? 0;
        final count = source.content.pageCount;
        // Without a page count, no device has opened it yet.
        if (count != null && page >= count) {
          continue;
        }
        (page > 0 ? begun : notBegun).add((pdf: source, furthestPage: page));
      }
    }
    return MaterialProgressState(
      steps: steps,
      stepsDone: stepsDone,
      paths: paths,
      pathsDone: pathsDone,
      pdfs: pdfs,
      unfinished: [...begun, ...notBegun],
    );
  }

  @override
  Future<void> close() async {
    for (final changes in _changes) {
      await changes.cancel();
    }
    await super.close();
  }
}
