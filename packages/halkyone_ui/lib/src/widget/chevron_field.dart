import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A form's field whose value is set on a screen of its own, or in a
/// dialog: it shows the [value], up to [maxLines] lines, or the
/// [placeholder] in italics while there is none, cut short without showing
/// the rest under the pointer, and a chevron leads on, as tapping opens it
/// whole. So the form never holds what needs a whole window (an
/// editor, a map) or a check of its own (a handle). Without [onTap] it only
/// shows the value.
class const ChevronField({
  /// What the field holds, above it.
  required final String label,

  /// The value as text; null while there is none.
  required final String? value,

  /// What shows while there is no value, inviting to set one.
  required final String placeholder,

  /// Opens what sets the value; null where it can't change.
  required final VoidCallback? onTap,
  final int maxLines = 3,

  /// What is said below the field.
  final String? helperText,

  /// Why the value was refused, below the field in place of [helperText].
  final String? errorText,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        helperText: helperText,
        helperMaxLines: 3,
        errorText: errorText,
        errorMaxLines: 3,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                // Cut without the whole of it under the pointer: a tap
                // opens it whole (the developer's, 19 Dec 2026, on a
                // studyset's long description).
                child: Text(
                  value ?? placeholder,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: value == null
                        ? colors.onSurfaceVariant
                        : colors.onSurface,
                    fontStyle: value == null ? FontStyle.italic : null,
                  ),
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
