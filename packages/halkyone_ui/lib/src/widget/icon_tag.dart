import 'package:material_ui/material_ui.dart';

/// What something is as a small outlined pill holding an icon alone, its
/// [label] shown under a mouse's hover or a long press and said by a screen
/// reader: a dictionary's kind beside its language (the developer's list of
/// 17 Dec 2026), as sharing showed a member's role before ADR 0080.
class const IconTag({
  required final IconData icon,
  required final String label,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: ShapeDecoration(
            shape: StadiumBorder(side: BorderSide(color: scheme.outline)),
          ),
          child: Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
