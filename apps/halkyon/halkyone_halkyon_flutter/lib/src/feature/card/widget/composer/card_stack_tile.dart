import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/file_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A card in the composer's stack: its front above a line, its answer
/// below, and a dot for how its saving stands; as a numbered square while
/// the stack is collapsed. The card being written has a primary border.
class const CardStackTile({
  /// The card.
  required final CardDraft draft,

  /// Its place in the stack, from 1, shown while collapsed.
  required final int position,

  /// Whether it is the card being written.
  required final bool selected,

  /// Whether the stack is collapsed.
  required final bool collapsed,

  /// Opens it.
  required final VoidCallback onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final border = Border.all(
      color: selected ? colors.primary : colors.outlineVariant,
      width: selected ? 2 : 1,
    );
    final dot = _StatusDot(status: draft.status);
    if (collapsed) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: border,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: Text(
                  '$position',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected ? colors.primary : colors.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
              ),
              Positioned(top: 4, right: 4, child: dot),
            ],
          ),
        ),
      );
    }
    final front = previewOf(draft.content.front, AppLocalizations.of(context));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: border,
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: CutText(
                    front,
                    maxLines: 1,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                dot,
              ],
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: colors.outlineVariant),
            const SizedBox(height: 8),
            CutText(
              draft.content.answerPreview,
              maxLines: 1,
              style: theme.textTheme.bodyMedium,
            ),
            if (draft.status == CardDraftStatus.unfinished) ...[
              const SizedBox(height: 4),
              Text(
                AppLocalizations.of(context).composerStatusUnfinished,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small dot for a card being saved, saved or failed; nothing otherwise.
class const _StatusDot({required final CardDraftStatus status})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final (color, label) = switch (status) {
      CardDraftStatus.saving => (colors.tertiary, l10n.composerStatusSaving),
      CardDraftStatus.saved => (colors.primary, l10n.composerStatusSaved),
      CardDraftStatus.failed => (colors.error, l10n.composerStatusFailed),
      CardDraftStatus.unfinished => (
        colors.error,
        l10n.composerStatusUnfinished,
      ),
      CardDraftStatus.clean || CardDraftStatus.dirty => (null, null),
    };
    if (color == null || label == null) {
      return const SizedBox.shrink();
    }
    return Tooltip(
      message: label,
      child: Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(left: 8),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
