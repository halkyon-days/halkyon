import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/library_widgets.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/widget/practice_texts.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/widget/practice_widgets.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Explore (ADR 0038, D10): every practice, found by a search over their
/// titles, summaries and kinds (without case or accents), by what brings
/// the person (a goal's tile, chosen again to let go) and by kind; each
/// opening its page. Below, the instance's library where it has one (D16):
/// its courses and items, by the same search and by category.
class const ExploreTab({super.key}) extends StatefulWidget {
  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState() extends State<ExploreTab> {
  var _query = '';
  Goal? _goal;
  PracticeKind? _kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final found = [
      for (final practice in practicesFor(_goal))
        if ((_kind == null || practice.kind == _kind) &&
            _matches(l10n, practice))
          practice,
    ];
    return TabScreen(
      title: l10n.shellTabExplore,
      body: CardColumn(
        children: [
          TextField(
            maxLength: TextLimits.search,
            buildCounter: nearLimitCounter,
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.search),
              hintText: l10n.exploreSearch,
              border: const OutlineInputBorder(),
            ),
            onChanged: (query) => setState(() => _query = query),
          ),
          Text(l10n.exploreGoals, style: theme.textTheme.titleMedium),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.6,
            children: [
              for (final goal in Goal.values)
                _GoalTile(
                  goal,
                  chosen: goal == _goal,
                  onTap: () =>
                      setState(() => _goal = goal == _goal ? null : goal),
                ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(l10n.exploreAll),
                  selected: _kind == null,
                  onSelected: (_) => setState(() => _kind = null),
                ),
                for (final kind in PracticeKind.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: Icon(kindIcon(kind)),
                    label: Text(kindText(l10n, kind)),
                    selected: _kind == kind,
                    onSelected: (_) =>
                        setState(() => _kind = _kind == kind ? null : kind),
                  ),
                ],
              ],
            ),
          ),
          if (found.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                l10n.exploreNoMatch,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final practice in found) PracticeCard(practice),
          // The instance's library, where it has one (D16): nothing at all
          // where it hasn't.
          _Library(query: _query),
        ],
      ),
    );
  }

  bool _matches(AppLocalizations l10n, Practice practice) {
    final texts = practiceTexts(l10n, practice);
    return matchesSearch(
      '${texts.title} ${texts.summary} ${kindText(l10n, practice.kind)}',
      _query,
    );
  }
}

class const _GoalTile(
  final Goal goal, {
  required final bool chosen,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final foreground = chosen
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    return Semantics(
      selected: chosen,
      button: true,
      child: Material(
        color: chosen
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(goalIcon(goal), color: foreground),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    goalText(l10n, goal),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The instance's library in Explore (D16): its name, chips of the
/// categories it uses, its courses and its items, found by [query] and the
/// category chosen; nothing where the instance has no library.
class const _Library({required final String query}) extends StatefulWidget {
  @override
  State<_Library> createState() => _LibraryState();
}

class _LibraryState() extends State<_Library> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final catalogue = context.select<LibraryCubit, LibraryCatalogue>(
      (cubit) => cubit.state.catalogue,
    );
    if (catalogue.isEmpty) {
      return const SizedBox.shrink();
    }
    final query = widget.query;
    final chosen = context.select<PracticeCubit, List<String>>(
      (cubit) => cubit.state.settings.libraryLanguages,
    );
    final languages = catalogue.languagesShown(chosen);
    bool spoken(String language) =>
        languages.isEmpty || languages.contains(languageKey(language));
    final courses = [
      for (final course in catalogue.courses)
        if (spoken(course.language) &&
            (_category == null || course.category == _category) &&
            courseMatches(
              course,
              query,
              categoryName(context, catalogue, course.category),
            ))
          course,
    ];
    final items = [
      for (final item in catalogue.items)
        if (spoken(item.language) &&
            (_category == null || item.category == _category) &&
            itemMatches(
              item,
              query,
              categoryName(context, catalogue, item.category),
            ))
          item,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const SizedBox(height: 12),
        Text(
          l10n.exploreLibrary(EnhydraDependencies.of(context).serverName),
          style: theme.textTheme.titleMedium,
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.exploreAll),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              for (final key in catalogue.categoriesUsed)
                ChoiceChip(
                  showCheckmark: false,
                  avatar: Icon(categoryIcon(key)),
                  label: Text(categoryName(context, catalogue, key)),
                  selected: _category == key,
                  onSelected: (_) =>
                      setState(() => _category = _category == key ? null : key),
                ),
            ],
          ),
        ),
        // Asked only where there is a choice (the developer's, 5 Nov 2026).
        if (catalogue.languagesUsed.length > 1)
          _SpokenLanguages(
            languages: catalogue.languagesUsed,
            chosen: languages,
          ),
        if (courses.isEmpty && items.isEmpty)
          Text(
            l10n.exploreNoMatch,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        for (final course in courses) LibraryCourseCard(course),
        for (final item in items) LibraryItemCard(item),
      ],
    );
  }
}

/// The library's spoken [languages] to choose from, several at once: [chosen]
/// shown, none meaning every one, and remembered across the person's devices.
class const _SpokenLanguages({
  required final List<String> languages,
  required final List<String> chosen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(l10n.exploreSpokenLanguage),
        Wrap(
          spacing: 8,
          children: [
            for (final language in languages)
              FilterChip(
                label: Text(languageName(l10n, language)),
                selected: chosen.contains(language),
                onSelected: (selected) => _choose(context, language, selected),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _choose(
    BuildContext context,
    String language,
    bool selected,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final keysMissing = AppLocalizations.of(context).keysMissing;
    final practice = context.read<PracticeCubit>();
    try {
      await practice.writeSettings(
        practice.state.settings.copyWith(
          libraryLanguages: selected
              ? [...chosen, language]
              : [
                  for (final each in chosen)
                    if (each != language) each,
                ],
        ),
      );
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(keysMissing)));
    }
  }
}
