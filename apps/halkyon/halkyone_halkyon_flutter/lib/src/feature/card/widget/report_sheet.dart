import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A report as the sheet completes with it, and whether it goes to the
/// author of the published studyset the card came from too.
typedef ReportChoice = ({CardReport report, bool toAuthor});

/// Asks what is wrong with a card: a category and a note, starting from its
/// [current] report, if any; with [offerAuthor] (a card from a release), also
/// whether to send it to the author. With [authorOnly], the report goes to
/// the author alone (a studyset as a whole). Completes with the report,
/// made now, or with null when the person closes the sheet.
Future<ReportChoice?> showReportSheet(
  BuildContext context, {
  CardReport? current,
  bool offerAuthor = false,
  bool authorOnly = false,
}) => showAdaptiveSheet<ReportChoice>(
  context,
  builder: (context) => _ReportSheet(
    current: current,
    offerAuthor: offerAuthor,
    authorOnly: authorOnly,
  ),
);

/// [category]'s name as the person sees it.
String reportCategoryLabel(AppLocalizations l10n, ReportCategory category) =>
    switch (category) {
      ReportCategory.typo => l10n.cardReportTypo,
      ReportCategory.grammar => l10n.cardReportGrammar,
      ReportCategory.content => l10n.cardReportContent,
      ReportCategory.other => l10n.cardReportOther,
    };

class const _ReportSheet({
  required final CardReport? current,
  required final bool offerAuthor,
  required final bool authorOnly,
}) extends StatefulWidget {
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState() extends State<_ReportSheet> {
  late var _category = widget.current?.category ?? ReportCategory.typo;
  late final _note = TextEditingController(text: widget.current?.note);
  var _toAuthor = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: widget.authorOnly ? l10n.reportToAuthor : l10n.cardReportTitle,
      footer: FilledButton.icon(
        icon: const Icon(LucideIcons.flag, size: 18),
        label: Text(l10n.cardReportSubmit),
        onPressed: () => Navigator.of(context).pop((
          report: CardReport(
            category: _category,
            note: _note.text.trim(),
            at: clock.now().toUtc(),
          ),
          toAuthor: widget.authorOnly || _toAuthor,
        )),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          Text(
            l10n.cardReportSubtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in ReportCategory.values)
                // One category is picked, which its fill says: a check
                // growing in it and shrinking in the one before moved the
                // chips and wrapped the row otherwise for a moment (the
                // developer's review, 20 Nov 2026).
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(reportCategoryLabel(l10n, category)),
                  selected: category == _category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            maxLength: TextLimits.message,
            buildCounter: nearLimitCounter,
            controller: _note,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              isDense: true,
              border: const OutlineInputBorder(),
              labelText: l10n.cardReportNote,
              hintText: l10n.cardReportNoteHint,
            ),
          ),
          if (widget.offerAuthor && !widget.authorOnly)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.cardReportToAuthor),
              subtitle: Text(l10n.cardReportToAuthorHint),
              value: _toAuthor,
              onChanged: (on) => setState(() => _toAuthor = on),
            ),
          if (widget.authorOnly) ...[
            const SizedBox(height: 8),
            Text(
              l10n.cardReportToAuthorHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
