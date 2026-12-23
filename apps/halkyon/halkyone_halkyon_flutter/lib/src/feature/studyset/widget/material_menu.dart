import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The ⋮ menu ending every material tab's tools (the developer's, 19 Dec
/// 2026): first what the tools beside it fold into as room runs short
/// ([folded]), then what is rarely wanted ([rare], such as Manage tags),
/// and last the tab's About, which explains what the tab holds.
class const MaterialMenu({
  /// The tab whose menu it is.
  required final StudysetTab tab,

  /// The tools folded into it, in their order beside it.
  final List<Widget> folded = const [],

  /// What is rarely wanted, below the folded tools.
  final List<Widget> rare = const [],
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MenuAnchor(
      menuChildren: [
        ...folded,
        ...rare,
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.circleQuestionMark),
          onPressed: () => showMaterialAbout(context, tab),
          child: Text(_aboutOf(l10n, tab).title),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: l10n.materialMenu,
        icon: const Icon(LucideIcons.ellipsisVertical),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

/// Shows what [tab] holds and how it is used, a few short sections under
/// the tab's About (the developer's, 19 Dec 2026: as Settings' sections
/// explain themselves).
Future<void> showMaterialAbout(BuildContext context, StudysetTab tab) =>
    showAboutSheet(
      context,
      (l10n) => _aboutOf(l10n, tab),
    );

/// Shows an About sheet: [about]'s title and its sections, each an icon,
/// a heading and its text (a material tab's, the Library's).
Future<void> showAboutSheet(
  BuildContext context,
  AboutSections Function(AppLocalizations l10n) about,
) => showAdaptiveSheet<void>(
  context,
  builder: (context) {
    final sections = about(AppLocalizations.of(context));
    final theme = Theme.of(context);
    return SheetScaffold(
      title: sections.title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (icon, heading, text) in sections.sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      icon,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(heading, style: theme.textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(text, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  },
);

/// An About sheet's title and its sections, each an icon, a heading and
/// its text.
typedef AboutSections = ({
  String title,
  List<(IconData icon, String heading, String text)> sections,
});

AboutSections _aboutOf(AppLocalizations l10n, StudysetTab tab) => switch (tab) {
  StudysetTab.paths => (
    title: l10n.materialAboutPaths,
    sections: [
      (
        LucideIcons.route,
        l10n.materialAboutPaths1Title,
        l10n.materialAboutPaths1,
      ),
      (
        LucideIcons.plus,
        l10n.materialAboutPaths2Title,
        l10n.materialAboutPaths2,
      ),
      (
        LucideIcons.chartNoAxesColumn,
        l10n.materialAboutPaths3Title,
        l10n.materialAboutPaths3,
      ),
    ],
  ),
  StudysetTab.flashcards => (
    title: l10n.materialAboutFlashcards,
    sections: [
      (
        LucideIcons.layers,
        l10n.materialAboutFlashcards1Title,
        l10n.materialAboutFlashcards1,
      ),
      (
        LucideIcons.calendarClock,
        l10n.materialAboutFlashcards2Title,
        l10n.materialAboutFlashcards2,
      ),
      (
        LucideIcons.listFilter,
        l10n.materialAboutFlashcards3Title,
        l10n.materialAboutFlashcards3,
      ),
    ],
  ),
  StudysetTab.notes => (
    title: l10n.materialAboutNotes,
    sections: [
      (
        LucideIcons.notebookPen,
        l10n.materialAboutNotes1Title,
        l10n.materialAboutNotes1,
      ),
      (
        LucideIcons.fileText,
        l10n.materialAboutNotes2Title,
        l10n.materialAboutNotes2,
      ),
      (
        LucideIcons.arrowUpDown,
        l10n.materialAboutNotes3Title,
        l10n.materialAboutNotes3,
      ),
    ],
  ),
  StudysetTab.files => (
    title: l10n.materialAboutFiles,
    sections: [
      (
        LucideIcons.fileText,
        l10n.materialAboutFiles1Title,
        l10n.materialAboutFiles1,
      ),
      (
        LucideIcons.bookOpenCheck,
        l10n.materialAboutFiles2Title,
        l10n.materialAboutFiles2,
      ),
      (
        LucideIcons.scissors,
        l10n.materialAboutFiles3Title,
        l10n.materialAboutFiles3,
      ),
    ],
  ),
  StudysetTab.practice => (
    title: l10n.materialAboutPractice,
    sections: [
      (
        LucideIcons.terminal,
        l10n.materialAboutPractice1Title,
        l10n.materialAboutPractice1,
      ),
      (
        LucideIcons.monitorCog,
        l10n.materialAboutPractice2Title,
        l10n.materialAboutPractice2,
      ),
      (
        LucideIcons.calendarClock,
        l10n.materialAboutPractice3Title,
        l10n.materialAboutPractice3,
      ),
    ],
  ),
};
