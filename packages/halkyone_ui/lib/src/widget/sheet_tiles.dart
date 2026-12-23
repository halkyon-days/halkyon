import 'package:halkyone_ui/src/widget/adaptive_sheet.dart';
import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:halkyone_ui/src/widget/haptics.dart';
import 'package:material_ui/material_ui.dart';

/// A sheet's big tiles side by side (the assistant's +, a studyset's Add
/// material; the developer's, 27 Nov 2026, as Claude's "Add to session"):
/// three to a row, rows of three after, each as wide as the others; fewer
/// than three share the row.
class const SheetTiles({required final List<Widget> children, super.key})
    extends StatelessWidget {
  static const _perRow = 3;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final perRow = children.length < _perRow ? children.length : _perRow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var start = 0; start < children.length; start += perRow) ...[
          if (start > 0) const SizedBox(height: _gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = start; index < start + perRow; index++) ...[
                  if (index > start) const SizedBox(width: _gap),
                  Expanded(
                    child: index < children.length
                        ? children[index]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A big tile of a sheet: its [icon] in a circle above its [label], up to
/// two lines; a tap ticks lightly ([tick]).
class const SheetTile({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ticked(onTap),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                foregroundColor: theme.colorScheme.onSurface,
                child: Icon(icon, size: 22),
              ),
              const SizedBox(height: 8),
              CutText(
                label,
                style: theme.textTheme.titleSmall,
                textAlign: TextAlign.center,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of [showTileChoice]'s tiles: its icon, its label and what it stands
/// for.
typedef TileChoice<T> = ({IconData icon, String label, T value});

/// Asks which of [choices] to take, as tiles on a sheet under [title] (what
/// a + creates or adds where it can be several things: the Library's
/// Create, a course's Add step; the developer's feedback of 18 Dec 2026);
/// null once closed without one.
Future<T?> showTileChoice<T>(
  BuildContext context, {
  required String title,
  required List<TileChoice<T>> choices,
}) => showAdaptiveSheet<T>(
  context,
  builder: (sheetContext) => SheetScaffold(
    title: title,
    body: Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: SheetTiles(
        children: [
          for (final choice in choices)
            SheetTile(
              icon: choice.icon,
              label: choice.label,
              onTap: () => Navigator.of(sheetContext).pop(choice.value),
            ),
        ],
      ),
    ),
  ),
);
