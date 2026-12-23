import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The handle a row is dragged by while its list is reordered, in place of
/// its options: the row at [index] of the [SliverReorderableList] around.
class const ReorderGrip({required final int index, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ReorderableDragStartListener(
    index: index,
    child: IconButton(
      tooltip: HalkyonUiLocalizations.of(context).dragToReorder,
      // The drag starts on the pointer going down; a tap does nothing.
      onPressed: () {},
      icon: Icon(
        LucideIcons.gripHorizontal,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
