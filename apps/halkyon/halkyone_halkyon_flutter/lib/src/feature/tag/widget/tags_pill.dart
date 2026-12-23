import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Choosing a card's tags and pinning them, as one pill with two halves: the
/// tags ("Add tags" while there are none) and the pin, which keeps them for
/// the next new card. Pinned shows by glyph, fill and colour at once.
class const TagsPill({
  /// Whether the card has tags.
  required final bool hasTags,

  /// Whether the tags are pinned.
  required final bool pinned,

  /// Opens the tag picker.
  required final VoidCallback onTagsPressed,

  /// Pins or unpins the tags.
  required final VoidCallback onPinPressed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final label = hasTags ? l10n.composerTags : l10n.composerAddTags;
    return Material(
      color: colors.surface,
      shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onTagsPressed,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.tag,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(label, style: theme.textTheme.labelLarge),
                  ],
                ),
              ),
            ),
            Container(width: 1, color: colors.outlineVariant),
            Tooltip(
              message: pinned
                  ? l10n.composerUnpin(l10n.composerTags)
                  : l10n.composerPin(l10n.composerTags),
              child: ColoredBox(
                color: pinned ? colors.primaryContainer : Colors.transparent,
                child: InkWell(
                  onTap: onPinPressed,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Icon(
                      pinned ? LucideIcons.pin : LucideIcons.pinOff,
                      size: 16,
                      color: pinned
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
