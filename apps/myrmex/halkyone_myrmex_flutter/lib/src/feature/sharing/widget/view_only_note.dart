import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Says that the person only views a shared project (ADR 0052, D12), above
/// what they can't change there.
class const ViewOnlyNote({required final String text, super.key})
    extends StatelessWidget {
  /// The key of the note, for tests.
  static const noteKey = Key('viewOnlyNote');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      key: noteKey,
      spacing: 8,
      children: [
        Icon(LucideIcons.eye, size: 18, color: muted),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}
