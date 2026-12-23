import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// How an editor's saving stands: a note's, a learning path step's.
enum EditorSaveStatus() {
  /// As stored: nothing changed yet.
  clean,

  /// Changed, not saved yet.
  editing,

  /// Being saved.
  saving,

  /// Saved as it is now.
  saved,

  /// The last save failed; the next pause tries again.
  failed,
}

/// How saving stands, in an editor's app bar: nothing before the first
/// change.
class const SaveStatusLabel({
  required final EditorSaveStatus status,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final label = switch (status) {
      EditorSaveStatus.clean => null,
      EditorSaveStatus.editing => l10n.noteEditing,
      EditorSaveStatus.saving => l10n.noteSaving,
      EditorSaveStatus.saved => l10n.noteSaved,
      EditorSaveStatus.failed => l10n.noteSaveFailed,
    };
    if (label == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Center(
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: status == EditorSaveStatus.failed
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
