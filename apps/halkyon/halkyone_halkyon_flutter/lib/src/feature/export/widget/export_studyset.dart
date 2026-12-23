import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/callout_block.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_exporter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/bloc/export_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/studyset_markdown.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/model/export_stage.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/widget/export_progress_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/step_kind_labels.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What a studyset is exported as.
enum ExportFormat() {
  /// An archive, to import again (`ArchiveExporter`).
  archive,

  /// Markdown, to read elsewhere (`StudysetMarkdownExporter`).
  markdown,
}

/// What the person chose to export a studyset as, and whether with their
/// progress (an archive only).
typedef ExportChoice = ({ExportFormat format, bool withProgress});

/// Exports [studyset] and everything inside it as the person chooses in a
/// sheet (decided 2026-10-15): an archive to import again, with their
/// progress or without, first; or Markdown to read elsewhere. Its steps
/// show in a sheet with Abort as it is made; then it is kept where they
/// choose; says how it went.
Future<void> exportStudyset(BuildContext context, Studyset studyset) async {
  final choice = await showAdaptiveSheet<ExportChoice>(
    context,
    builder: (context) => const _ExportSheet(),
  );
  if (choice == null || !context.mounted) {
    return;
  }
  switch (choice.format) {
    case ExportFormat.archive:
      await _exportArchive(
        context,
        studyset,
        withProgress: choice.withProgress,
      );
    case ExportFormat.markdown:
      await _exportMarkdown(context, studyset);
  }
}

/// Exports [studyset] as an archive, as a `.zip` named after it; with
/// [withProgress], the person's progress in it too. Its steps show in a
/// sheet with Abort (decided 9 Nov 2026).
Future<void> _exportArchive(
  BuildContext context,
  Studyset studyset, {
  required bool withProgress,
}) async {
  final l10n = AppLocalizations.of(context);
  final person = PersonDependencies.of(context);
  final archiver = Dependencies.of(context).exportArchiver;
  final exporter = ArchiveExporter(
    person.studysets,
    person.cards,
    person.notes,
    person.paths,
    person.pathProgress,
    person.pdfSources,
    person.tags,
    person.reviews,
    person.assets.fileOf,
  );
  await runExportAndSave(
    context,
    stages: WorkStages(
      ExportStage.values,
      weights: const {ExportStage.reading: 2, ExportStage.gathering: 2},
    ),
    work: (onProgress, abort) async {
      final files = await exporter.export(
        studyset.id,
        withProgress: withProgress,
        onProgress: onProgress,
        abort: abort,
      );
      onProgress(ExportStage.packing, 0, 0);
      final bytes = await archiver.zip(files);
      onProgress(ExportStage.packing, 1, 1);
      return (
        name: '${_fileStem(studyset.content.title)}.zip',
        bytes: bytes,
        mimeType: 'application/zip',
        message: l10n.exportedArchive,
      );
    },
  );
}

/// Exports [studyset] as Markdown: a `.md` file, or a `.zip` of it and the
/// files it links to when it has any. Its steps show in a sheet with Abort.
Future<void> _exportMarkdown(BuildContext context, Studyset studyset) async {
  final l10n = AppLocalizations.of(context);
  final person = PersonDependencies.of(context);
  final archiver = Dependencies.of(context).exportArchiver;
  final style = context.read<DeviceSettingsBloc>().state.citationStyle;
  final exporter = StudysetMarkdownExporter(
    person.studysets,
    person.cards,
    person.notes,
    person.paths,
    person.pdfSources,
    person.assets.fileOf,
  );
  await runExportAndSave(
    context,
    // It gathers the files as it reads.
    stages: WorkStages(
      const [ExportStage.reading, ExportStage.packing],
      weights: const {ExportStage.reading: 4},
    ),
    work: (onProgress, abort) async {
      final exported = await exporter.export(
        studyset.id,
        texts: exportTexts(l10n),
        style: style,
        onProgress: onProgress,
        abort: abort,
      );
      final name = _fileStem(studyset.content.title);
      final markdown = utf8.encode(exported.markdown);
      final missing = [
        if (exported.missingFiles > 0)
          l10n.exportMissingFiles(exported.missingFiles),
      ];
      if (exported.files.isEmpty) {
        return (
          name: '$name.md',
          bytes: markdown,
          mimeType: 'text/markdown',
          message: [l10n.exportedMarkdown, ...missing].join(' '),
        );
      }
      onProgress(ExportStage.packing, 0, 0);
      final bytes = await archiver.zip([
        (path: '$name.md', bytes: markdown),
        ...exported.files,
      ]);
      onProgress(ExportStage.packing, 1, 1);
      return (
        name: '$name.zip',
        bytes: bytes,
        mimeType: 'application/zip',
        message: [
          l10n.exportedZip(exported.files.length),
          ...missing,
        ].join(' '),
      );
    },
  );
}

/// Runs an export's [work] in its progress sheet, then keeps the file it
/// made where the person chooses; says how it went (nothing more where
/// they cancelled choosing where).
Future<void> runExportAndSave(
  BuildContext context, {
  required WorkStages<ExportStage> stages,
  required Future<ExportedFile> Function(
    ExportProgress onProgress,
    AbortSignal abort,
  )
  work,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final saver = Dependencies.of(context).fileSaver;
  void say(String message) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  final ended = await runExport(context, stages: stages, work: work);
  if (ended is! ExportStateDone) {
    say(switch (ended) {
      ExportStateFailed(error: ArchiveFilesMissing(:final count)) =>
        l10n.exportArchiveFilesMissing(count),
      ExportStateFailed() => l10n.exportFailed,
      _ => l10n.exportAborted,
    });
    return;
  }
  final file = ended.file;
  final bool saved;
  try {
    saved = await saver.save(
      name: file.name,
      bytes: file.bytes,
      mimeType: file.mimeType,
    );
  } on Object catch (_) {
    say(l10n.exportFailed);
    return;
  }
  if (saved) {
    say(file.message);
  }
}

/// The words of an export in [l10n]'s language.
StudysetExportTexts exportTexts(AppLocalizations l10n) => (
  richText: (
    sound: l10n.exportSound,
    video: l10n.exportVideo,
    spoiler: l10n.exportSpoiler,
    calloutName: (kind) => calloutKindName(l10n, kind),
    unavailable: l10n.exportUnavailable,
  ),
  flashcards: l10n.studysetTabFlashcards,
  notes: l10n.studysetTabNotes,
  paths: l10n.studysetTabPaths,
  files: l10n.studysetTabFiles,
  bibliography: l10n.studysetBibliography,
  question: l10n.exportQuestion,
  answer: l10n.exportAnswer,
  hint: l10n.exportHint,
  explanation: l10n.cardExplanation,
  untitledNote: l10n.noteUntitled,
  untitledStep: l10n.stepUntitled,
  stepKind: (kind) => stepKindLabel(l10n, kind),
  ifRight: l10n.exportIfRight,
  ifWrong: l10n.exportIfWrong,
  sources: l10n.sources,
);

/// Asks what to export a studyset as: an archive (chosen at first, with
/// the progress) or Markdown.
class const _ExportSheet() extends StatefulWidget {
  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState() extends State<_ExportSheet> {
  var _format = ExportFormat.archive;
  var _withProgress = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.exportTitle,
      footer: FilledButton(
        onPressed: () => Navigator.of(
          context,
        ).pop<ExportChoice>((format: _format, withProgress: _withProgress)),
        child: Text(l10n.exportConfirm),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<ExportFormat>(
            groupValue: _format,
            onChanged: (format) => setState(() => _format = format ?? _format),
            child: Column(
              children: [
                for (final (format, title, subtitle) in [
                  (
                    ExportFormat.archive,
                    l10n.exportArchive,
                    l10n.exportArchiveSubtitle,
                  ),
                  (
                    ExportFormat.markdown,
                    l10n.exportMarkdown,
                    l10n.exportMarkdownSubtitle,
                  ),
                ])
                  RadioListTile<ExportFormat>(
                    value: format,
                    title: Text(title),
                    subtitle: Text(subtitle),
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
          if (_format == ExportFormat.archive)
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
          // file reads it, whatever the studyset is.
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.exportReadableNote,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [title] as a file's name: without what file systems refuse, or
/// "studyset" when nothing is left.
String _fileStem(String title) {
  final stem = title
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
  return stem.isEmpty || stem.startsWith('.') ? 'studyset' : stem;
}
