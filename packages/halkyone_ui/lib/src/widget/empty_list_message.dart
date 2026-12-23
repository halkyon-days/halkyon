import 'package:material_ui/material_ui.dart';

/// What a list shows while it holds nothing yet, every list alike: an
/// [icon] for what it lists, a [title] saying there is none yet,
/// and a [hint] saying how to add some.
class const EmptyListMessage({
  /// What the list holds, e.g. a folder for files.
  required final IconData icon,

  /// That there is nothing yet, e.g. "No files yet".
  required final String title,

  /// How to add something, naming the menus to go through.
  required final String hint,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
