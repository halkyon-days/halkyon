import 'package:material_ui/material_ui.dart';

/// What a menu's entry shows (the developer's, 1 Nov 2026): its [icon]
/// leading its [label], as Todoist's and Learn's menus have them; a
/// [destructive] one, as deleting, in the error colour.
class const MenuEntry(
  final IconData icon,
  final String label, {
  final bool destructive = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = destructive ? Theme.of(context).colorScheme.error : null;
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            label,
            style: color == null ? null : TextStyle(color: color),
          ),
        ),
      ],
    );
  }
}
