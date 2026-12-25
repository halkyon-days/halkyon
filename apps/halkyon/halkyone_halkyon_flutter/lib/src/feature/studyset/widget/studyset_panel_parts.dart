import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The heading of a part beside a studyset's material, its topics' and its
/// bibliography's alike: what it is, how many there are, and at its end what
/// rearranges or changes them.
class const StudysetPanelHeading({
  required final IconData icon,
  required final String title,
  required final int count,
  final Widget? trailing,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
      title: Row(
        children: [
          Flexible(
            child: CutText(
              title,
              maxLines: 1,
              style: theme.textTheme.titleSmall,
            ),
          ),
          if (count > 0) ...[const SizedBox(width: 8), _Count(count)],
        ],
      ),
      trailing: trailing,
    );
  }
}

/// The foot of a part beside a studyset's material, below a line, however
/// long the part: the button adding to it, shortened only in a narrow drawer.
class const StudysetPanelFoot({
  required final String label,
  required final VoidCallback onPressed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    // As much room below the button as above it, kept small for its size
    // (the developer's, 25 Dec 2026): the side bar's card adds none below.
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.tonalIcon(
          onPressed: onPressed,
          icon: const Icon(LucideIcons.plus),
          label: CutText(label, maxLines: 1),
        ),
      ),
    ),
  );
}

/// How many there are, as a small chip.
class const _Count(final int count) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
