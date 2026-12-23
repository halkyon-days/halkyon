import 'dart:convert';

import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';

/// A studyset a library's export left out: its title, and how many of
/// the files its content names this device can't have now.
typedef LeftOutStudyset = ({String title, int missingFiles});

/// What a library's export made: its files, how many top-level studysets
/// went in, and those left out.
typedef LibraryExport = ({
  List<ExportFile> files,
  int exported,
  List<LeftOutStudyset> leftOut,
});

/// Writes the person's whole library as one archive (ADR 0055, D11): every
/// top-level studyset, archived ones too, as an [ArchiveExporter] writes it,
/// each in a folder of its own (`001/`, `002/`, …, in the library's order),
/// and `library.json` naming the folders (`{"format": 1, "studysets":
/// [...]}`), which `readArchives` reads back as one archive each. What
/// waits in Recently deleted stays out, as a single export leaves it out.
///
/// A studyset whose files this device can't have now is left out and named
/// (the developer's, 20 Nov 2026), rather than refusing the rest: it can be
/// exported alone once its files are here.
class LibraryExporter(
  final StudysetRepository _studysets,
  final ArchiveExporter _exporter,
) {
  /// The format of `library.json` this app writes and reads; a newer one is
  /// refused whole.
  static const format = 1;

  /// Exports the library, [withProgress] as [ArchiveExporter.export] takes
  /// it; tells [onProgress] how many top-level studysets are done of how
  /// many, and as it starts on one, its title (`exporting`: the
  /// developer's, 21 Nov 2026), none once all are; once [abort] is asked,
  /// stops between them with [WorkAborted].
  Future<LibraryExport> export({
    required bool withProgress,
    void Function(int done, int total, {String? exporting})? onProgress,
    AbortSignal? abort,
  }) async {
    final tops = topLevel(await _studysets.all());
    final files = <ExportFile>[];
    final folders = <String>[];
    final leftOut = <LeftOutStudyset>[];
    for (final (index, studyset) in tops.indexed) {
      abort?.check();
      onProgress?.call(
        index,
        tops.length,
        exporting: studyset.content.title,
      );
      try {
        final exported = await _exporter.export(
          studyset.id,
          withProgress: withProgress,
          abort: abort,
        );
        final folder = (folders.length + 1).toString().padLeft(3, '0');
        folders.add(folder);
        files.addAll([
          for (final file in exported)
            (path: '$folder/${file.path}', bytes: file.bytes),
        ]);
      } on ArchiveFilesMissing catch (missing) {
        leftOut.add((
          title: studyset.content.title,
          missingFiles: missing.count,
        ));
      }
    }
    onProgress?.call(tops.length, tops.length);
    return (
      files: [
        (
          path: 'library.json',
          bytes: utf8.encode(
            const JsonEncoder.withIndent(
              '  ',
            ).convert({'format': format, 'studysets': folders}),
          ),
        ),
        ...files,
      ],
      exported: folders.length,
      leftOut: leftOut,
    );
  }
}
