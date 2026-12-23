import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_look.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a studyset's subject among every [Subject], under their groups,
/// [selected] ticked; completes with the one tapped, or null when the sheet
/// is closed.
Future<Subject?> pickSubject(BuildContext context, {Subject? selected}) =>
    showAdaptiveSheet<Subject>(
      context,
      builder: (context) => _SubjectPicker(selected: selected),
    );

class const _SubjectPicker({required final Subject? selected})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.subjectPickerTitle,
      heightFactor: 0.85,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final group in SubjectGroup.values) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                group.nameIn(l10n),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final subject in Subject.values)
              if (subject.group == group)
                ListTile(
                  leading: SubjectBadge(subject),
                  title: Text(subject.nameIn(l10n)),
                  trailing: subject == selected
                      ? const Icon(LucideIcons.check)
                      : null,
                  selected: subject == selected,
                  onTap: () => Navigator.of(context).pop(subject),
                ),
          ],
        ],
      ),
    );
  }
}

/// A subject's icon on its colour, as a round badge; on the surface's own
/// tone for one without a colour.
class const SubjectBadge(
  final Subject subject, {
  final double size = 32,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = subject.color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color?.background ?? scheme.surfaceContainerHighest,
        shape: BoxShape.circle,
      ),
      child: Icon(
        subject.icon,
        size: size * 0.55,
        color: color?.foreground ?? scheme.onSurfaceVariant,
      ),
    );
  }
}
