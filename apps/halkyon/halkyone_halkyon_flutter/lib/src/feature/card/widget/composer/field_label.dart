import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A field's label with a pin beside it: pinned, the next new card starts
/// with this field's content, as Anki's sticky fields do. Pinned shows in
/// three ways at once (the glyph, a tonal fill, the colour), so a glance
/// tells it apart at 16 dp in any theme.
class const CardFieldLabel({
  /// The field's name.
  required final String label,

  /// Whether the field is pinned.
  required final bool pinned,

  /// Pins or unpins it.
  required final VoidCallback onPinPressed,

  /// What the field offers beside its pin, e.g. looking a word up.
  final Widget? action,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(child: Text(label, style: theme.textTheme.labelLarge)),
        ?action,
        IconButton(
          onPressed: onPinPressed,
          tooltip: pinned ? l10n.composerUnpin(label) : l10n.composerPin(label),
          icon: Icon(pinned ? LucideIcons.pin : LucideIcons.pinOff, size: 16),
          color: pinned
              ? theme.colorScheme.onPrimaryContainer
              : theme.colorScheme.onSurfaceVariant,
          style: pinned
              ? IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primaryContainer,
                )
              : null,
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.all(4),
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}
