import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/library_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/model/export_stage.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/widget/export_studyset.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Exports the person's whole library as one archive (ADR 0055, D11), from
/// Settings and the Library's options: asks whether with their progress,
/// shows its steps with Abort as each top-level studyset is written, naming
/// it, then keeps it where they choose
/// and says how it went, naming any studyset left out for files this
/// device can't have now. The Library's Import takes it back.
Future<void> exportLibrary(BuildContext context) async {
  final withProgress = await showAdaptiveSheet<bool>(
    context,
    builder: (context) => const _LibraryExportSheet(),
  );
  if (withProgress == null || !context.mounted) {
    return;
  }
  final l10n = AppLocalizations.of(context);
  final person = PersonDependencies.of(context);
  final archiver = Dependencies.of(context).exportArchiver;
  final exporter = LibraryExporter(
    person.studysets,
    ArchiveExporter(
      person.studysets,
      person.cards,
      person.notes,
      person.paths,
      person.pathProgress,
      person.pdfSources,
      person.tags,
      person.reviews,
      person.assets.fileOf,
    ),
  );
  await runExportAndSave(
    context,
    stages: WorkStages(
      const [ExportStage.reading, ExportStage.packing],
      weights: const {ExportStage.reading: 4},
    ),
    work: (onProgress, abort) async {
      final exported = await exporter.export(
        withProgress: withProgress,
        onProgress: (done, total, {exporting}) => onProgress(
          ExportStage.reading,
          done,
          total,
          item: exporting,
        ),
        abort: abort,
      );
      onProgress(ExportStage.packing, 0, 0);
      final bytes = await archiver.zip(exported.files);
      onProgress(ExportStage.packing, 1, 1);
      final today = clock.now();
      String two(int value) => value.toString().padLeft(2, '0');
      return (
        name: 'Halkyon ${today.year}-${two(today.month)}-${two(today.day)}.zip',
        bytes: bytes,
        mimeType: 'application/zip',
        message: [
          l10n.libraryExported(exported.exported),
          if (exported.leftOut.isNotEmpty)
            l10n.libraryExportLeftOut(
              exported.leftOut.length,
              exported.leftOut.map((each) => '“${each.title}”').join(', '),
            ),
        ].join(' '),
      );
    },
  );
}

/// Asks whether to export the library with the person's progress (at first
/// with it), as a studyset's export asks.
class const _LibraryExportSheet() extends StatefulWidget {
  @override
  State<_LibraryExportSheet> createState() => _LibraryExportSheetState();
}

class _LibraryExportSheetState() extends State<_LibraryExportSheet> {
  var _withProgress = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.libraryExportTitle,
      footer: FilledButton(
        onPressed: () => Navigator.of(context).pop(_withProgress),
        child: Text(l10n.exportConfirm),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.libraryExportExplained, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _withProgress,
            onChanged: (value) =>
                setState(() => _withProgress = value ?? _withProgress),
            title: ExplainedTitle(
              l10n.exportWithProgress,
              help: l10n.exportWithProgressSubtitle,
            ),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
          // What leaves the device is decrypted (ADR 0019): whoever has the
          // file reads it, whatever the studysets are.
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.exportReadableNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
