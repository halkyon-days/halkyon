import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What the person may do in the studyset whose screens are below
/// (Halkyon's ADR 0044, D30, D35, D36), which every route of a studyset
/// sets: whether it is [shared] with people, and whether the person only
/// views and studies it there, a Viewer ([viewOnly]). Screens and lists
/// offer a Viewer nothing that writes, and nobody, in a shared studyset,
/// what would be written on rows every member shares for one person alone
/// (burying, reporting a card).
class const StudysetAccess({
  required final bool shared,
  required final bool viewOnly,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The access above [context]; a studyset of the person's own where none
  /// is set.
  static ({bool shared, bool viewOnly}) of(BuildContext context) {
    final access = context.dependOnInheritedWidgetOfExactType<StudysetAccess>();
    return (
      shared: access?.shared ?? false,
      viewOnly: access?.viewOnly ?? false,
    );
  }

  /// Whether the person only views the studyset above [context], read
  /// without depending on it: for callbacks, outside a build.
  static bool viewOnlyNow(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StudysetAccess>()?.viewOnly ??
      false;

  @override
  bool updateShouldNotify(StudysetAccess oldWidget) =>
      shared != oldWidget.shared || viewOnly != oldWidget.viewOnly;
}

/// The line saying the studyset is the person's to view and study, not to
/// change, above what a Viewer opens (Halkyon's ADR 0044, D35).
class const ViewOnlyNote({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          Icon(
            LucideIcons.eye,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).studysetViewOnly,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
