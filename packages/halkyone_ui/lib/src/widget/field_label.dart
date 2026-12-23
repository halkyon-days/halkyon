import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// [decoration] marked as a required field's, as every required field is
/// (in place of an asterisk): while [missing], nothing
/// but spaces written, its outline (or its line) stronger, in the primary
/// colour, and "Required" below it, before its own helper text; once
/// written, its own helper text, or an empty line in its place, so nothing
/// below moves.
InputDecoration requiredDecoration(
  BuildContext context,
  InputDecoration decoration, {
  required bool missing,
}) {
  final own = decoration.helperText;
  if (!missing) {
    return decoration.copyWith(helperText: own ?? ' ');
  }
  final theme = Theme.of(context);
  final required = HalkyonUiLocalizations.of(context).requiredField;
  final side = BorderSide(color: theme.colorScheme.primary, width: 2);
  return decoration.copyWith(
    enabledBorder: switch (decoration.border ??
        theme.inputDecorationTheme.border) {
      final OutlineInputBorder outline => outline.copyWith(borderSide: side),
      _ => UnderlineInputBorder(borderSide: side),
    },
    helperText: own == null ? required : '$required · $own',
    helperStyle: (decoration.helperStyle ?? theme.textTheme.bodySmall)
        ?.copyWith(color: theme.colorScheme.primary),
  );
}

/// A question mark at a field's end that explains it: [message] shows on a
/// tap (or hovering) and stays for a while to be read.
class const FieldInfoButton(final String message, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: message,
    triggerMode: TooltipTriggerMode.tap,
    showDuration: const Duration(seconds: 8),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Icon(
        LucideIcons.circleQuestionMark,
        size: 18,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
