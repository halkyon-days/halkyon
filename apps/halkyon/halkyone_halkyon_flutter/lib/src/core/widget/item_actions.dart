import 'dart:async';

import 'package:flutter/services.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One of an item's options: its icon and name, whether it destroys (in the
/// error colour), and what it does.
typedef ItemAction = ({
  IconData icon,
  String label,
  VoidCallback onChosen,
  bool destroys,
});

/// [actions] as an item's ⋯ menu lists them.
List<Widget> itemActionButtons(
  BuildContext context,
  List<ItemAction> actions,
) {
  final error = Theme.of(context).colorScheme.error;
  return [
    for (final action in actions)
      MenuItemButton(
        leadingIcon: Icon(action.icon, color: action.destroys ? error : null),
        onPressed: action.onChosen,
        child: Text(
          action.label,
          style: action.destroys ? TextStyle(color: error) : null,
        ),
      ),
  ];
}

/// An item of a studyset (a card, a note, a file, a path, a topic) or of a
/// course (a step) whose long press or right click lifts it over the dimmed
/// screen with its [actions] beside it, as the Library's studyset cards do
/// (`showLiftedMenu`; the developer's feedback of 18 Dec 2026). A row with
/// no surface of its own is lifted on one ([surface]), rounded, so that it
/// reads over the dimming.
class const LiftableItem({
  required final List<ItemAction> actions,
  required final Widget child,
  final bool surface = true,
  super.key,
}) extends StatelessWidget {
  /// Lifts [context]'s item, which [lifted] builds again, with [actions].
  static Future<void> lift(
    BuildContext context, {
    required Widget lifted,
    required List<ItemAction> actions,
    bool surface = true,
  }) async {
    if (actions.isEmpty) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    final chosen = await showLiftedMenu<VoidCallback>(
      context: context,
      lifted: (context) => surface
          ? Material(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: lifted,
            )
          : lifted,
      entries: [
        for (final action in actions)
          (
            value: action.onChosen,
            icon: action.icon,
            label: action.label,
            destroys: action.destroys,
          ),
      ],
    );
    chosen?.call();
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      void open() => unawaited(
        lift(context, lifted: child, actions: actions, surface: surface),
      );
      return GestureDetector(
        onLongPress: open,
        onSecondaryTap: open,
        child: child,
      );
    },
  );
}
