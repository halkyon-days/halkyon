import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_list.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// What both of a path's views show of a step: Steps' one at a time and the
// Scroll view's page.

/// The sources of a step's [content], how many on a button opening them.
class const StepSourcesButton({required final StepContent content, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      icon: const Icon(LucideIcons.bookOpen, size: 18),
      label: Text(l10n.sourcesCount(content.sources.length)),
      onPressed: () => showSourcesSheet(
        context,
        title: l10n.sources,
        sources: content.sources,
      ),
    );
  }
}

/// How a check came out, and what the author has to say to it.
class const StepFeedback({
  required final bool right,
  required final RichContent feedback,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = right ? theme.extras.success : theme.colorScheme.error;
    return Card(
      margin: EdgeInsets.zero,
      color: color.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  right ? LucideIcons.circleCheck : LucideIcons.circleX,
                  color: color,
                ),
                const SizedBox(width: 8),
                Text(
                  right ? l10n.runnerRight : l10n.runnerWrong,
                  style: theme.textTheme.titleMedium?.copyWith(color: color),
                ),
              ],
            ),
            if (!feedback.isBlank) ...[
              const SizedBox(height: 8),
              HalkyonContentView(content: feedback),
            ],
          ],
        ),
      ),
    );
  }
}
