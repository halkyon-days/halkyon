import 'package:material_ui/material_ui.dart';

/// How many something holds, in a small box beside its name: a tab, a
/// section, a screen's title.
class const CountBadge({required final int count, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text('$count', style: theme.textTheme.labelMedium),
      ),
    );
  }
}
