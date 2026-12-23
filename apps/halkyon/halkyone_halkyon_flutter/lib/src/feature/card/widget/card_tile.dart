import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/file_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/made_by_assistant_mark.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/report_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
// Material's Card widget would clash with the domain's Card.
import 'package:material_ui/material_ui.dart' hide Card;

/// A card in a studyset's list: a bordered row of one height showing only
/// the front, so a long list stays easy to skim, with the card's tags above
/// it and a badge when devices changed it differently. Tapping opens it;
/// "…", a long press or a right click offer editing and deleting.
class const CardTile({
  /// The card.
  required final Card card,

  /// Its tags, by name.
  required final List<Tag> tags,

  /// Opens it in the composer.
  required final VoidCallback onOpen,

  /// Deletes it; asks first.
  required final VoidCallback onDelete,

  /// Asks what is wrong with it, to mark it.
  required final VoidCallback onReport,

  /// Takes back its report.
  required final VoidCallback onResolve,

  /// Buries it until tomorrow, or brings it back while [buried].
  required final VoidCallback onBuryToggle,

  /// Shows what there is to know about it.
  required final VoidCallback onInfo,

  /// Whether it is buried for the day.
  final bool buried = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final front = previewOf(card.content.front, l10n);
    final report = card.content.report;
    final hasMeta = tags.isNotEmpty;
    final hasBadges = report != null || buried;
    // A Viewer changes nothing; burying and reporting stay out of shared
    // studysets, as every member shares the card's row (Halkyon's ADR
    // 0044, D35, D36).
    final access = StudysetAccess.of(context);
    final actions = <ItemAction>[
      if (!access.viewOnly)
        (
          icon: LucideIcons.pencil,
          label: l10n.cardTileEdit,
          onChosen: onOpen,
          destroys: false,
        ),
      if (!access.shared)
        if (report == null)
          (
            icon: LucideIcons.flag,
            label: l10n.cardReportTitle,
            onChosen: onReport,
            destroys: false,
          )
        else
          (
            icon: LucideIcons.flagOff,
            label: l10n.cardResolveReport,
            onChosen: onResolve,
            destroys: false,
          ),
      if (!access.shared)
        (
          icon: buried ? LucideIcons.sunrise : LucideIcons.moon,
          label: buried ? l10n.cardUnbury : l10n.studyBuryCard,
          onChosen: onBuryToggle,
          destroys: false,
        ),
      if (!access.viewOnly)
        (
          icon: LucideIcons.trash2,
          label: l10n.cardTileDelete,
          onChosen: onDelete,
          destroys: true,
        ),
      (
        icon: LucideIcons.info,
        label: l10n.moreInfo,
        onChosen: onInfo,
        destroys: false,
      ),
    ];
    // A long press or a right click lifts it with its options, as every
    // item of a studyset (the developer's feedback of 18 Dec 2026).
    return LiftableItem(
      actions: actions,
      surface: false,
      child: _tile(
        context,
        theme,
        l10n,
        front,
        report,
        hasMeta,
        hasBadges,
        actions,
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
    String front,
    CardReport? report,
    bool hasMeta,
    bool hasBadges,
    List<ItemAction> actions,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            // At least this high, so rows are even, yet free to grow with
            // large text.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (card.hasConflict) ...[
                            const _ConflictBadge(),
                            const SizedBox(height: 6),
                          ],
                          if (hasBadges) ...[
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (report != null)
                                  Tooltip(
                                    message: report.note,
                                    child: _Badge(
                                      icon: LucideIcons.flag,
                                      label: reportCategoryLabel(
                                        l10n,
                                        report.category,
                                      ),
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                if (buried)
                                  _Badge(
                                    icon: LucideIcons.moon,
                                    label: l10n.cardBuriedBadge,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                          ],
                          if (hasMeta) ...[
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                spacing: 6,
                                children: [
                                  for (final tag in tags) TagLabel(tag: tag),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          Row(
                            children: [
                              Flexible(
                                child: CutText(
                                  front.isEmpty ? l10n.cardTileUntitled : front,
                                  maxLines: hasMeta ? 1 : 2,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (card.madeByAssistant) ...[
                                const SizedBox(width: 6),
                                const MadeByAssistantMark(),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    MenuAnchor(
                      menuChildren: itemActionButtons(context, actions),
                      builder: (context, menu, _) => IconButton(
                        tooltip: l10n.cardTileOptions,
                        icon: const Icon(LucideIcons.ellipsis),
                        onPressed: () =>
                            menu.isOpen ? menu.close() : menu.open(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small mark above a card's front: an icon and a word in [color].
class const _Badge({
  required final IconData icon,
  required final String label,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 4),
      Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    ],
  );
}

/// Says a card was changed differently on two devices, to be settled in the
/// composer.
class const _ConflictBadge() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.error;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.gitFork, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          AppLocalizations.of(context).cardTileConflict,
          style: theme.textTheme.labelSmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
