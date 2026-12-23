import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Beside a list that can be put in another order: Reorder, and Done while
/// [reordering]; [labelled] with its word, else an icon alone whose
/// [tooltip] says what it reorders.
class const ReorderToggle({
  /// Whether the list shows handles to drag its rows by.
  required final bool reordering,

  /// Whether there is room for the word beside the icon.
  required final bool labelled,

  /// What the icon alone reorders, e.g. "Reorder lists".
  required final String tooltip,

  /// Starts reordering, or ends it.
  required final VoidCallback onToggle,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonUiLocalizations.of(context);
    final icon = reordering ? LucideIcons.check : LucideIcons.arrowUpDown;
    return labelled
        ? TextButton.icon(
            onPressed: onToggle,
            icon: Icon(icon, size: 18),
            label: Text(
              reordering ? l10n.reorderDone : l10n.reorder,
            ),
          )
        : IconButton(
            tooltip: reordering ? l10n.reorderDone : tooltip,
            onPressed: onToggle,
            icon: Icon(icon),
          );
  }
}
