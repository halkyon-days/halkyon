import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// How strong a model is beside the others the operator offers, 1 to 3
/// (Halkyon's ADR 0021, D71, the developer's, 27 Nov 2026: so that a
/// simple question needn't go to the strongest, and costliest, model), as
/// three bars rising like a signal's, as many filled. What they mean is
/// behind a tooltip, never a line beside them; nothing where [strength]
/// is null.
class const ModelStrengthBars(final int? strength, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final strength = this.strength;
    if (strength == null) {
      return const SizedBox.shrink();
    }
    final l10n = HalkyonAppLocalizations.of(context);
    return Tooltip(
      message: l10n.assistantStrengthHint,
      child: Semantics(
        label: l10n.assistantStrength(strength),
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var bar = 1; bar <= 3; bar++) ...[
                if (bar > 1) const SizedBox(width: 2),
                ModelStrengthBar(height: 4.0 * bar, filled: bar <= strength),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One of [ModelStrengthBars]' bars, [height] tall, [filled] or faint.
class const ModelStrengthBar({
  required final double height,
  required final bool filled,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 3,
      height: height,
      decoration: BoxDecoration(
        color: filled ? scheme.onSurfaceVariant : scheme.outlineVariant,
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }
}
