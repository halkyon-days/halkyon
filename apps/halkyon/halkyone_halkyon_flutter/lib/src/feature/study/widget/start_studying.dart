import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Starts studying the studyset [studysetId], and completes once the
/// session is closed. A studyset with sub-studysets and cards of its own
/// first asks whether to study everything or it alone; one without either
/// goes straight to everything there is. Nothing starts when the person
/// closes the question.
Future<void> startStudying(BuildContext context, String studysetId) async {
  final person = PersonDependencies.of(context);
  final router = GoRouter.of(context);
  final everything = RoutePaths.study(studysetId);
  final withSubStudysets =
      studiedIn(studysetId, await person.studysets.all()).length > 1;
  final asks =
      withSubStudysets && (await person.cards.cardsOf(studysetId)).isNotEmpty;
  if (!asks) {
    await router.push(everything);
    return;
  }
  if (!context.mounted) {
    return;
  }
  final everythingChosen = await showAdaptiveSheet<bool>(
    context,
    builder: (context) => const _ScopeSheet(),
  );
  switch (everythingChosen) {
    case true:
      await router.push(everything);
    case false:
      await router.push(
        RoutePaths.study(
          studysetId,
          query: const StudyFocus(topics: false).toQuery(),
        ),
      );
    case null:
      return;
  }
}

/// Asks whether to study the studyset with its sub-studysets, the choice
/// suggested, or alone: true for everything.
class const _ScopeSheet() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.studyScopeTitle,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              l10n.studyScopeDescription,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          _ScopeCard(
            icon: LucideIcons.layers2,
            title: l10n.studyScopeEverythingTitle,
            subtitle: l10n.studyScopeEverythingSubtitle,
            suggested: true,
            onTap: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
          _ScopeCard(
            icon: LucideIcons.file,
            title: l10n.studyScopeSelfTitle,
            subtitle: l10n.studyScopeSelfSubtitle,
            suggested: false,
            onTap: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

/// One choice: an icon, its title and what it means, and a chevron; the
/// [suggested] one tinted in the primary colour.
class const _ScopeCard({
  required final IconData icon,
  required final String title,
  required final String subtitle,
  required final bool suggested,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = suggested ? colors.onPrimaryContainer : colors.onSurface;
    return Material(
      color: suggested ? colors.primaryContainer : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: suggested
              ? colors.primary.withValues(alpha: 0.4)
              : colors.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 24, color: foreground),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: foreground.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                LucideIcons.chevronRight,
                size: 20,
                color: foreground.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
