import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/widget/field_label.dart';
import 'package:halkyone_ui/src/widget/section_title.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A question mark beside a section's or a setting's title that keeps its
/// explanation out of the everyday view: a tap opens [message] in a small
/// dialog, under [title] where given (decided 3 Nov 2026: what explains,
/// rather than what is the person's own, is one tap away), with [action]
/// beside OK where there is more to read elsewhere. For a field's short
/// hint, [FieldInfoButton]'s tooltip.
class const HelpButton(
  final String message, {
  final String? title,
  final ({String label, VoidCallback onPressed})? action,

  /// What it explains in place of [message]: a section's several settings
  /// by name ([SectionTitle]).
  final Widget? content,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(LucideIcons.circleQuestionMark, size: 20),
    color: Theme.of(context).colorScheme.onSurfaceVariant,
    visualDensity: VisualDensity.compact,
    tooltip: HalkyonUiLocalizations.of(context).explain,
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(LucideIcons.circleQuestionMark),
        title: title == null ? null : Text(title!),
        content: SingleChildScrollView(child: content ?? Text(message)),
        actions: [
          if (action case (:final label, :final onPressed))
            TextButton(onPressed: onPressed, child: Text(label)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
    ),
  );
}
