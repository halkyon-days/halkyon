import 'dart:developer';

import 'package:halkyone_app/halkyone_app.dart' show SharedSpaceGateway;
import 'package:halkyone_core/halkyone_core.dart' show generateUuidV7;
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/model/export_stage.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

/// Why a studyset isn't shared.
enum SharingRefusal() {
  /// It, or a studyset inside it, has a publication on Explore, withdrawn
  /// or not (Halkyon's ADR 0044, D27): a shared studyset could take no
  /// release.
  published,

  /// This device doesn't hold the account's keys, or the account has none:
  /// a shared studyset is always sealed (D21), so someone without a
  /// password sets one first.
  keysMissing,

  /// The new space didn't reach this device: no connection, or the
  /// instance didn't answer in time. Nothing was written into it.
  notReached,
}

/// A studyset not shared, for [reason].
final class const SharingRefused(final SharingRefusal reason)
    implements Exception {
  @override
  String toString() => 'SharingRefused(${reason.name})';
}

/// The stages of sharing a studyset: the space made and readied, the
/// studyset read out with its files, then written into the space (as an
/// import's files, content and progress), and the old one deleted.
enum SharingStage() {
  space,
  reading,
  gathering,
  files,
  content,
  progress,
  cleaning,
}

/// What sharing needs of the device beyond the person's repositories: the
/// new space reached, its first key, and the top studyset placed in it.
abstract interface class SpaceSetup() {
  /// Whether this device can seal (it holds the account's keys).
  bool get canSeal;

  /// Waits until [space], just made, reached this device, the person a
  /// member who writes there, then makes the space's first key and seals
  /// it to them. Throws [SharingRefused] (`notReached`) where it doesn't
  /// come.
  Future<void> ready(String space);

  /// Places the studyset [studysetId], not written yet, in [space].
  void placeIn(String studysetId, String space);
}

/// Shares a studyset (Halkyon's ADR 0044, D14, D23, D27, D28): a shared
/// space is made with the person its Owner, and the studyset with
/// everything inside it is moved there by the archive's export and import,
/// so it takes new IDs, its reviews, answers, readings, tags, stars and the
/// archive come along, each item keeps its link to Explore and each card
/// its origin; once the copy is whole, the old studyset is deleted for
/// good. Shared, it is at the top level (D23).
///
/// Refused before anything is made for a studyset with a publication in
/// its tree (D27) or on a device that can't seal (D21). Failing or aborted
/// after the space was made, what was written is taken back (the import's
/// own doing) and the space deleted; the studyset stays as it was.
class StudysetSharing(
  final SharedSpaceGateway _spaces,
  final SpaceSetup _setup,
  final StudysetRepository _studysets,

  /// The publication of a studyset; null for one never published.
  final Future<Publication?> Function(String studysetId) _publicationOf,
  final ArchiveExporter _exporter,

  /// The exported files read as an archive, as an import reads a file
  /// (`readExportedArchive`).
  final Future<ImportArchive> Function(List<ExportFile> files) _pack,
  final ArchiveImporter _importer,
  final StudysetDeletions _deletions,
) {
  /// What a Learn space holds, in the module's words for it.
  static const spaceKind = 'studyset';

  static final _stages = WorkStages(
    SharingStage.values,
    weights: const {SharingStage.reading: 2, SharingStage.content: 2},
  );

  /// Shares the studyset [studysetId]; returns the shared studyset's id.
  /// Tells [onProgress] how far it has come; once [abort] is asked, stops
  /// between items, takes back what it made and throws [WorkAborted].
  /// Throws [SharingRefused] where it isn't shared.
  Future<String> share(
    String studysetId, {
    void Function(WorkProgress<SharingStage> progress)? onProgress,
    AbortSignal? abort,
  }) async {
    if (!_setup.canSeal) {
      throw const SharingRefused(SharingRefusal.keysMissing);
    }
    onProgress?.call(_stages.at(SharingStage.space));
    final tree = subtreeOf(studysetId, await _studysets.withDeleted());
    for (final id in tree) {
      if (await _publicationOf(id) != null) {
        throw const SharingRefused(SharingRefusal.published);
      }
    }
    abort?.check();

    final space = await _spaces.create(spaceKind);
    try {
      await _setup.ready(space);
      onProgress?.call(_stages.at(SharingStage.space, done: 1, total: 1));
      abort?.check();

      final files = await _exporter.export(
        studysetId,
        withProgress: true,
        moved: true,
        onProgress: (stage, done, total, {item}) => onProgress?.call(
          switch (stage) {
            ExportStage.gathering => _stages.at(
              SharingStage.gathering,
              done: done,
              total: total,
              unit: WorkUnit.files,
            ),
            _ => _stages.at(
              SharingStage.reading,
              done: done,
              total: total,
              unit: WorkUnit.studysets,
            ),
          },
        ),
        abort: abort,
      );
      final archive = await _pack(files);
      abort?.check();

      final top = generateUuidV7();
      _setup.placeIn(top, space);
      await _importer.import(
        archive,
        topId: top,
        moved: true,
        abort: abort,
        onProgress: (progress) => onProgress?.call(
          _stages.at(
            switch (progress.stage) {
              ArchiveImportStage.files => SharingStage.files,
              ArchiveImportStage.content => SharingStage.content,
              ArchiveImportStage.progress => SharingStage.progress,
            },
            done: progress.done,
            total: progress.total,
            unit: progress.unit,
            within: progress.within,
          ),
        ),
      );

      // Whole now: the old one goes, and is never taken back.
      onProgress?.call(_stages.at(SharingStage.cleaning));
      await _deletions.deleteForGood(studysetId);
      onProgress?.call(_stages.at(SharingStage.cleaning, done: 1, total: 1));
      return top;
    } on Object {
      try {
        await _spaces.delete(space);
      } on Object catch (error, st) {
        log(
          'Deleting the space of a share that failed failed',
          name: 'StudysetSharing',
          error: error,
          stackTrace: st,
        );
      }
      rethrow;
    }
  }
}
