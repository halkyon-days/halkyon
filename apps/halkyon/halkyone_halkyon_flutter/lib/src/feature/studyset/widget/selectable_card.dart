import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A library card while several are being selected: [child] as it looks,
/// but a tap anywhere on it selects it or no longer does ([onToggle]), a
/// tick in its corner and its outline saying which. One that can't be
/// selected ([onToggle] null) is dimmed and does nothing.
class const SelectableCard({
  /// What the card is called, read out.
  required final String title,
  required final bool selected,
  required final VoidCallback? onToggle,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final card = ExcludeSemantics(
      child: ExcludeFocus(child: IgnorePointer(child: child)),
    );
    final onToggle = this.onToggle;
    if (onToggle == null) {
      return Opacity(opacity: 0.4, child: card);
    }
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: selected
          ? BorderSide(color: colors.primary, width: 2)
          : BorderSide.none,
    );
    return Stack(
      fit: StackFit.passthrough,
      children: [
        card,
        Positioned.fill(
          child: Semantics(
            label: title,
            checked: selected,
            button: true,
            child: Material(
              color: selected
                  ? colors.primary.withValues(alpha: 0.08)
                  : Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: ticked(onToggle),
                child: Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: selected ? colors.primary : colors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? colors.primary : colors.outline,
                          width: 2,
                        ),
                      ),
                      child: SizedBox.square(
                        dimension: 24,
                        child: selected
                            ? Icon(
                                LucideIcons.check,
                                size: 16,
                                color: colors.onPrimary,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
