import 'package:flutter/services.dart';
import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/theme/app_fonts.dart';
import 'package:halkyone_ui/src/widget/adaptive_sheet.dart';
import 'package:halkyone_ui/src/widget/section_card.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A fact about something: its name, and its value; a copyable one (an
/// id) is set in a monospace font and copied with a tap.
typedef InfoRow = ({String label, String value, bool copyable});

/// Facts that belong together, under a title if any.
typedef InfoSection = ({String? title, List<InfoRow> rows});

/// [at] as a fact shows a moment: the date and the time of day, local.
String infoTime(BuildContext context, DateTime at) => DateFormat.yMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).add_jm().format(at.toLocal());

/// Shows [sections] of facts about something, each in a card of its own:
/// "More info".
Future<void> showMoreInfoSheet(
  BuildContext context,
  List<InfoSection> sections,
) => showAdaptiveSheet<void>(
  context,
  builder: (context) => SheetScaffold(
    title: HalkyonUiLocalizations.of(context).moreInfo,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (:title, :rows) in sections)
          if (rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SectionCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    for (final row in rows) _Row(row),
                  ],
                ),
              ),
            ),
      ],
    ),
  ),
);

class const _Row(final InfoRow row) extends StatelessWidget {
  void _copy(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = HalkyonUiLocalizations.of(context);
    Clipboard.setData(ClipboardData(text: row.value));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.copiedToClipboard)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            row.value,
            style: row.copyable
                ? theme.textTheme.bodyMedium?.copyWith(
                    fontFamily: appMonoFontFamily,
                  )
                : theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
    if (!row.copyable) {
      return text;
    }
    return InkWell(
      onTap: () => _copy(context),
      child: Row(
        children: [
          Expanded(child: text),
          IconButton(
            tooltip: HalkyonUiLocalizations.of(context).copy,
            icon: const Icon(LucideIcons.copy, size: 18),
            onPressed: () => _copy(context),
          ),
        ],
      ),
    );
  }
}
