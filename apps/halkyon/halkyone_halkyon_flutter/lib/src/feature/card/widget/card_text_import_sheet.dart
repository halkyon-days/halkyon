import 'dart:async';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_text_import.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for flashcards as text, pasted or read from a CSV or TSV file, one
/// per line, and adds them to the end of the studyset [studysetId] in their
/// order, as front/back cards imported from text. Completes with how many
/// came in, or null when the sheet closed without importing.
Future<int?> importCardsFromText(
  BuildContext context, {
  required String studysetId,
}) async {
  final cards = PersonDependencies.of(context).cards;
  final lines = await showAdaptiveSheet<List<CardLine>>(
    context,
    builder: (context) => const _CardTextSheet(),
  );
  if (lines == null || lines.isEmpty) {
    return null;
  }
  await cards.createAll(studysetId, [
    for (final line in lines)
      CardContent(
        front: RichContent.plain(line.front),
        back: RichContent.plain(line.back),
      ),
  ], origin: 'text');
  return lines.length;
}

class const _CardTextSheet() extends StatefulWidget {
  @override
  State<_CardTextSheet> createState() => _CardTextSheetState();
}

class _CardTextSheetState() extends State<_CardTextSheet> {
  final _text = TextEditingController();
  var _separator = CardSeparator.tab;
  var _unreadable = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Reads a CSV or TSV file into the field, in whichever encoding it was
  /// saved, its separator guessed from what it holds (the person may still
  /// change it).
  Future<void> _load() async {
    final l10n = AppLocalizations.of(context);
    final file = await Dependencies.of(context).files.pick(
      label: l10n.cardTextImportFileType,
      extensions: const ['csv', 'tsv', 'txt'],
    );
    if (file == null || !mounted) {
      return;
    }
    final text = decodeCardText(file.bytes);
    setState(() {
      _text.text = text;
      _separator = guessSeparator(text, fileName: file.name);
      _unreadable = text.contains('\u0000');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lines = parseCardLines(_text.text, _separator);
    return SheetScaffold(
      title: l10n.cardTextImportTitle,
      footer: FilledButton(
        onPressed: lines.isEmpty
            ? null
            : () => Navigator.of(context).pop(lines),
        child: Text(l10n.cardTextImportSubmit),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.cardTextImportDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              icon: const Icon(LucideIcons.fileUp),
              label: Text(l10n.cardTextImportLoadFile),
              onPressed: () => unawaited(_load()),
            ),
          ),
          if (_unreadable) ...[
            const SizedBox(height: 8),
            Text(
              l10n.cardTextImportUnreadable,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            minLines: 6,
            maxLines: 12,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              hintText: l10n.cardTextImportHint,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Text(l10n.cardTextImportSeparator, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<CardSeparator>(
            segments: [
              for (final each in CardSeparator.values)
                ButtonSegment(
                  value: each,
                  label: Text(switch (each) {
                    CardSeparator.tab => l10n.cardTextSeparatorTab,
                    CardSeparator.comma => l10n.cardTextSeparatorComma,
                    CardSeparator.semicolon => l10n.cardTextSeparatorSemicolon,
                  }),
                ),
            ],
            selected: {_separator},
            showSelectedIcon: false,
            onSelectionChanged: (chosen) =>
                setState(() => _separator = chosen.single),
          ),
          const SizedBox(height: 12),
          Text(
            lines.isEmpty
                ? l10n.cardTextImportNone
                : l10n.cardTextImportReady(lines.length),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
