import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_archive_file.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_exporter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/model/project_archive.dart';
import 'package:material_ui/material_ui.dart';

/// Exports the project [projectId], called [name], as a `.zip` the person
/// keeps where they choose (ADR 0052, D17), from its menu; what refuses it
/// told in a snack bar.
Future<void> exportProject(
  BuildContext context, {
  required String projectId,
  required String name,
}) async {
  final l10n = AppLocalizations.of(context);
  final myrmex = PersonScope.of<MyrmexPerson>(context);
  final saver = MyrmexDependencies.of(context).fileSaver;
  final messenger = ScaffoldMessenger.of(context);
  final Uint8List bytes;
  try {
    bytes = await _working(
      context,
      l10n.projectExporting,
      () async =>
          zipProjectArchive(await myrmex.projectExporter.export(projectId)),
    );
  } on Object catch (error, st) {
    if (error is! ProjectExportRefused) {
      log(
        'Exporting a project failed',
        name: 'ProjectArchive',
        error: error,
        stackTrace: st,
      );
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (error) {
            ProjectExportRefused(reason: ProjectExportRefusal.fileMissing) =>
              l10n.projectExportFileMissing,
            _ => l10n.projectExportFailed,
          }),
        ),
      );
    return;
  }
  await saver.save(
    name: '${archiveFileName(name)}.zip',
    bytes: bytes,
    mimeType: 'application/zip',
  );
}

/// Imports a project from a `.zip` the person picks (ADR 0052, D17), from
/// Settings: beside their projects, told in a snack bar with a way to it.
Future<void> importProject(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final myrmex = PersonScope.of<MyrmexPerson>(context);
  final picker = MyrmexDependencies.of(context).files;
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final picked = await picker.pick(
    label: l10n.projectImportFileType,
    extensions: const ['zip'],
  );
  if (picked == null || !context.mounted) {
    return;
  }
  // How many projects of a file of everything were imported before one
  // failed: those stay (ADR 0055, D11).
  var kept = 0;
  try {
    final (top, name, count, inbox) = await _working(
      context,
      l10n.projectImporting,
      () async {
        final read = readProjectArchives(picked.bytes);
        String? top;
        for (final archive in read.projects) {
          top = await myrmex.projectImporter.import(archive);
          kept++;
        }
        if (read.inbox case final inbox?) {
          await myrmex.projectImporter.import(inbox, intoInbox: true);
        }
        return (
          top,
          read.projects.firstOrNull?.top.name,
          read.projects.length,
          read.inbox != null,
        );
      },
    );
    if (count == 1 && !inbox) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.projectImported(name!)),
            action: SnackBarAction(
              label: l10n.taskAddedOpen,
              onPressed: () => router.go(MyrmexPaths.project(top!)),
            ),
          ),
        );
    } else {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              inbox
                  ? l10n.projectImportedAllWithInbox(count)
                  : l10n.projectImportedAll(count),
            ),
          ),
        );
    }
  } on Object catch (error, st) {
    if (error is! ArchiveRefused) {
      log(
        'Importing a project failed',
        name: 'ProjectArchive',
        error: error,
        stackTrace: st,
      );
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            kept > 0
                ? l10n.projectImportStopped(kept)
                : switch (error) {
                    ArchiveRefused(reason: ArchiveRefusal.notAnArchive) =>
                      l10n.projectImportNotAnArchive,
                    ArchiveRefused(reason: ArchiveRefusal.unreadable) =>
                      l10n.projectImportUnreadable,
                    ArchiveRefused(reason: ArchiveRefusal.fileMissing) =>
                      l10n.projectImportFileMissing,
                    _ => l10n.projectImportFailed,
                  },
          ),
        ),
      );
  }
}

/// Exports every project and the Inbox's tasks as one `.zip` the person
/// keeps where they choose (ADR 0055, D11), from Settings: a project whose
/// files can't be had now left out and named, the rest kept; Import a
/// project takes it back.
Future<void> exportEverything(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final myrmex = PersonScope.of<MyrmexPerson>(context);
  final saver = MyrmexDependencies.of(context).fileSaver;
  final messenger = ScaffoldMessenger.of(context);
  final ProjectsExport exported;
  final Uint8List bytes;
  try {
    (exported, bytes) = await _working(
      context,
      l10n.projectExporting,
      () async {
        final exported = await myrmex.projectExporter.exportAll();
        return (
          exported,
          zipProjectArchives(exported.projects, inbox: exported.inbox),
        );
      },
    );
  } on Object catch (error, st) {
    log(
      'Exporting everything failed',
      name: 'ProjectArchive',
      error: error,
      stackTrace: st,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.projectExportAllFailed)),
      );
    return;
  }
  final today = clock.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final saved = await saver.save(
    name: 'Myrmex ${today.year}-${two(today.month)}-${two(today.day)}.zip',
    bytes: bytes,
    mimeType: 'application/zip',
  );
  if (!saved) {
    return;
  }
  final count = exported.projects.length;
  final leftOut = [
    for (final name in exported.leftOut) '"$name"',
    if (exported.inboxLeftOut) l10n.shellTabInbox,
  ];
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          [
            if (exported.inbox != null)
              l10n.projectExportedAllWithInbox(count)
            else
              l10n.projectExportedAll(count),
            if (leftOut.isNotEmpty)
              l10n.projectExportAllLeftOut(leftOut.join(', ')),
          ].join(' '),
        ),
      ),
    );
}

/// [name] as a file's name, without what file systems refuse; `project`
/// where nothing is left.
String archiveFileName(String name) {
  final kept = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '-').trim();
  return kept.isEmpty ? 'project' : kept;
}

/// Runs [work] under a dialog saying [label] that can't be closed, and
/// closes it once [work] is done, however it ends.
Future<T> _working<T>(
  BuildContext context,
  String label,
  Future<T> Function() work,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  // Closed below, as the work ends, not awaited.
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 20),
            Expanded(child: Text(label)),
          ],
        ),
      ),
    ),
  );

  try {
    return await work();
  } finally {
    navigator.pop();
  }
}
