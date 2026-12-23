import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/data/taygete_archive_file.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/model/taygete_archive.dart';
import 'package:material_ui/material_ui.dart';

/// Exports everything the person keeps in Taygete as one `.zip` they keep
/// where they choose (ADR 0075, D3), from Settings; what doesn't open on
/// this device left out and counted (D6).
Future<void> exportEverything(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final person = PersonScope.of<TaygetePerson>(context);
  final saver = TaygeteDependencies.of(context).fileSaver;
  final messenger = ScaffoldMessenger.of(context);
  final int leftOut;
  final Uint8List bytes;
  try {
    (leftOut, bytes) = await _working(context, l10n.archiveExporting, () async {
      final exported = await person.exporter.export();
      return (exported.leftOut, zipTaygeteArchive(exported.archive));
    });
  } on Object catch (error, st) {
    log(
      'Exporting everything failed',
      name: 'TaygeteArchive',
      error: error,
      stackTrace: st,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.archiveExportFailed)));
    return;
  }
  final today = clock.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final saved = await saver.save(
    name: 'Taygete ${today.year}-${two(today.month)}-${two(today.day)}.zip',
    bytes: bytes,
    mimeType: 'application/zip',
  );
  if (!saved) {
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          [
            l10n.archiveExported,
            if (leftOut > 0) l10n.archiveExportLeftOut(leftOut),
          ].join(' '),
        ),
      ),
    );
}

/// Imports everything from a `.zip` the person picks (ADR 0075, D4, D5),
/// from Settings: what the account lacks, beside what it has; a file that
/// doesn't read here whole not at all.
Future<void> importEverything(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final person = PersonScope.of<TaygetePerson>(context);
  final picker = TaygeteDependencies.of(context).files;
  final messenger = ScaffoldMessenger.of(context);
  final picked = await picker.pick(
    label: l10n.archiveFileType,
    extensions: const ['zip'],
  );
  if (picked == null || !context.mounted) {
    return;
  }
  String message;
  try {
    final added = await _working(
      context,
      l10n.archiveImporting,
      () => person.importer.import(readTaygeteArchive(picked.bytes)),
    );
    message = l10n.archiveImported(added);
  } on ArchiveRefused catch (refused) {
    message = switch (refused.reason) {
      ArchiveRefusal.notAnArchive => l10n.archiveImportNotAnArchive,
      ArchiveRefusal.unreadable => l10n.archiveImportUnreadable,
      ArchiveRefusal.fileMissing => l10n.archiveImportFileMissing,
    };
  } on Object catch (error, st) {
    log(
      'Importing everything failed',
      name: 'TaygeteArchive',
      error: error,
      stackTrace: st,
    );
    message = l10n.archiveImportFailed;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs [work] behind a dialog saying [label], which the person can't
/// close: a file of years takes a moment.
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
