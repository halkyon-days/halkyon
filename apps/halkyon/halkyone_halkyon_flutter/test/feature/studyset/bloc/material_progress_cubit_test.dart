import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/material_progress_cubit.dart';

import '../../../support/fake_path_answer_gateway.dart';

void main() {
  late LearningPathRepository paths;
  late PathProgressRepository progress;
  late FakePdfSourceGateway pdfGateway;
  late PdfSourceRepository pdfs;

  setUp(() {
    paths = LearningPathRepository(FakeLearningPathGateway());
    progress = PathProgressRepository(FakePathAnswerGateway());
    pdfGateway = FakePdfSourceGateway();
    pdfs = fakePdfSources(
      pdfGateway,
      AssetRepository(
        FakeAssetGateway(),
        FakeFileServerGateway(),
        MemoryFileCache(),
        FakeAssetSealing(),
      ),
    );
    addTearDown(paths.dispose);
    addTearDown(progress.dispose);
    addTearDown(pdfs.dispose);
  });

  /// A path in [studysetId] with [steps] steps, the first [done] of them
  /// done.
  Future<void> path(
    String studysetId, {
    required int steps,
    int done = 0,
  }) async {
    final path = await paths.createPath(
      studysetId,
      LearningPathContent.titled('Path'),
    );
    for (var i = 0; i < steps; i++) {
      final step = await paths.createStep(
        path,
        StepKind.info,
        StepContent.empty(StepKind.info),
      );
      if (i < done) {
        await progress.record(step.stepId, AnswerOutcome.continued);
      }
    }
  }

  /// A PDF [id] in [studysetId] of [pages] pages, read to [read].
  Future<void> pdf(
    String id,
    String studysetId, {
    int? pages,
    int read = 0,
  }) async {
    pdfGateway.receiveRemote(
      id: id,
      studysetId: studysetId,
      payload: encodePdfSourcePayload(
        PdfSourceContent(
          title: id,
          fileName: '$id.pdf',
          assetId: 'asset-$id',
          pageCount: pages,
        ),
      ),
    );
    if (read > 0) {
      await pdfs.reached(id, read);
    }
  }

  /// What the cubit for [studysetIds] reads first, and the cubit.
  Future<(MaterialProgressState, MaterialProgressCubit)> read(
    List<String> studysetIds,
  ) async {
    final cubit = MaterialProgressCubit(paths, progress, pdfs, studysetIds);
    addTearDown(cubit.close);
    final first = (await cubit.stream.firstWhere((state) => state != null))!;
    return (first, cubit);
  }

  test('counts the steps done and the paths finished across the studyset '
      'and its topics, and no other studyset', () async {
    await path('japanese', steps: 3, done: 1);
    await path('grammar', steps: 2, done: 2);
    await path('french', steps: 5, done: 5);

    final (progress, _) = await read(['japanese', 'grammar']);

    expect(progress.steps, 5);
    expect(progress.stepsDone, 3);
    expect(progress.paths, 2);
    expect(progress.pathsDone, 1);
  });

  test('lists the PDFs not read to their last page, those begun first, '
      'else in the order of the studysets', () async {
    await pdf('genki', 'japanese', pages: 300);
    await pdf('done', 'japanese', pages: 10, read: 10);
    await pdf('tobira', 'grammar', pages: 200, read: 12);
    // Never opened: how many pages it has is unknown.
    await pdf('unopened', 'grammar');
    await pdf('french', 'french', pages: 5, read: 1);

    final (progress, _) = await read(['japanese', 'grammar']);

    expect(progress.pdfs, 4);
    expect(
      [
        for (final (:pdf, :furthestPage) in progress.unfinished)
          (pdf.id, furthestPage),
      ],
      [('tobira', 12), ('genki', 0), ('unopened', 0)],
    );
  });

  test('reads again as pages are read and steps done', () async {
    await pdf('genki', 'japanese', pages: 2);
    await path('japanese', steps: 1);
    final (_, cubit) = await read(['japanese']);

    await pdfs.reached('genki', 2);
    await expectLater(
      cubit.stream,
      emitsThrough(
        isA<MaterialProgressState>().having(
          (p) => p.unfinished,
          'unfinished',
          isEmpty,
        ),
      ),
    );

    final step = (await paths.stepsOf(
      (await paths.pathsOf('japanese')).single.id,
    )).single;
    await progress.record(step.id, AnswerOutcome.continued);
    await expectLater(
      cubit.stream,
      emitsThrough(
        isA<MaterialProgressState>().having(
          (p) => p.pathsDone,
          'paths done',
          1,
        ),
      ),
    );
  });
}
