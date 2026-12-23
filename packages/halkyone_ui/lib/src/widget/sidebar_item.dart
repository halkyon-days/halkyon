import 'package:material_ui/material_ui.dart';

/// A row of the open sidebar's sections (an app's favourite, Myrmex's
/// project, filter or label): its [icon] where the tabs' icons stand, its
/// [title] and [trailing] (a count, a fold), opening what it names.
///
/// The one open ([selected]) shows a subtle grey outline around the row,
/// rounded, neither filled nor recoloured, as the closed rail's item does
/// (`RailItem`; the developer's, 17 Nov 2026: a selected `ListTile` had
/// only recoloured its text, so the open sidebar showed no highlight at
/// all). The tabs' own destinations keep their filled highlight. Both apps'
/// sections build their rows of this, so they can't drift.
class const SidebarItem({
  /// Its icon, 24 large, in its own colour where it has one.
  required final Widget icon,

  /// What it is named, on one line.
  required final Widget title,

  /// Called when it is chosen.
  required final VoidCallback onTap,

  /// What stands at its end; nothing where null.
  final Widget? trailing,

  /// Whether it is what the screen in view shows.
  final bool selected = false,

  /// How far it stands in from the section's start (a sub-project).
  final double indent = 0,
  super.key,
}) extends StatelessWidget {
  /// How high a row is at least.
  static const height = 40.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      container: true,
      selected: selected,
      button: true,
      child: OpenItemOutline(
        open: selected,
        child: Material(
          type: MaterialType.transparency,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: height),
              child: Padding(
                // The icon centred 40 from the sidebar's start, under the
                // tabs' icons, as a `ListTile`'s stood.
                padding: EdgeInsetsDirectional.only(
                  start: 16 + indent,
                  end: trailing == null ? 16 : 4,
                ),
                child: Row(
                  children: [
                    IconTheme.merge(
                      data: IconThemeData(
                        size: 24,
                        color: scheme.onSurfaceVariant,
                      ),
                      child: icon,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DefaultTextStyle.merge(
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: title,
                      ),
                    ),
                    if (trailing case final trailing?)
                      DefaultTextStyle.merge(
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        child: trailing,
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

/// The outline around the item open on the rail and in the open sidebar
/// ([SidebarItem], `RailItem`): 1 wide in the theme's `outlineVariant`, a
/// subtle grey in light and dark themes alike, rounded as a stadium, drawn
/// over [child]; none while not [open], the tree kept as it is.
class const OpenItemOutline({
  /// Whether the item is the one open.
  required final bool open,

  /// The item.
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: ShapeDecoration(
      shape: StadiumBorder(
        side: open
            ? BorderSide(color: Theme.of(context).colorScheme.outlineVariant)
            : BorderSide.none,
      ),
    ),
    child: child,
  );
}
