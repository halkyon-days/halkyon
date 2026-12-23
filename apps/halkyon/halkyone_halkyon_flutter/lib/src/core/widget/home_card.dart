import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A widget of Home: one card, its [title] inside it at its top (the
/// developer's list of 17 Dec 2026, every widget alike, the developer's
/// of 18 Dec 2026 those of other features too), then [child].
class const HomeCard({
  /// What the widget is called.
  required final String title,

  /// What it shows below its title.
  required final Widget child,

  /// An icon before the title, in the primary colour.
  final IconData? icon,

  /// What goes at the header's end: a menu, a chevron.
  final Widget? trailing,

  /// Whether [trailing] takes the room the title leaves, as a choice whose
  /// name is cut short there; else the title takes it.
  final bool trailingFills = false,

  /// What a tap on the card does, if anything.
  final VoidCallback? onTap,

  /// The room inside the card, around the header and [child].
  final EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeCardHeader(
            title: title,
            icon: icon,
            trailing: trailing,
            trailingFills: trailingFills,
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: switch (onTap) {
        final onTap? => InkWell(onTap: onTap, child: content),
        null => content,
      },
    );
  }
}

/// The header every widget of Home has inside its card: [icon], [title]
/// and [trailing], for the cards laid out their own way too.
class const HomeCardHeader({
  required final String title,
  final IconData? icon,
  final Widget? trailing,

  /// Whether [trailing] takes the room the title leaves (`HomeCard`'s).
  final bool trailingFills = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = this.icon;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
          ],
          if (trailingFills) ...[
            Text(title, maxLines: 1, style: theme.textTheme.titleMedium),
            const SizedBox(width: 16),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: trailing,
              ),
            ),
          ] else ...[
            Expanded(
              child: CutText(
                title,
                maxLines: 1,
                style: theme.textTheme.titleMedium,
              ),
            ),
            ?trailing,
          ],
        ],
      ),
    );
  }
}
