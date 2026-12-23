import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_paths.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The name of the category [key] in the person's language: Enhydra's
/// own from the ARBs, the operator's from the catalogue (German where the
/// app speaks it, else English), the key itself for one unknown.
String categoryName(
  BuildContext context,
  LibraryCatalogue catalogue,
  String key,
) {
  final l10n = AppLocalizations.of(context);
  return switch (key) {
    'meditation' => l10n.libraryCategoryMeditation,
    'sleep-story' => l10n.libraryCategorySleepStory,
    'sound' => l10n.libraryCategorySound,
    'movement' => l10n.libraryCategoryMovement,
    'autogenic-training' => l10n.libraryCategoryAutogenicTraining,
    'progressive-muscle-relaxation' =>
      l10n.libraryCategoryProgressiveMuscleRelaxation,
    'routine' => l10n.libraryCategoryRoutine,
    'dream-journey' => l10n.libraryCategoryDreamJourney,
    'knowledge' => l10n.libraryCategoryKnowledge,
    'morning-story' => l10n.libraryCategoryMorningStory,
    'other' => l10n.libraryCategoryOther,
    _ => switch (catalogue.categories.where((c) => c.key == key).firstOrNull) {
      final category? =>
        Localizations.localeOf(context).languageCode == 'de'
            ? category.german
            : category.english,
      null => key,
    },
  };
}

/// [key]'s icon.
IconData categoryIcon(String key) => switch (key) {
  'meditation' => LucideIcons.flower2,
  'sleep-story' => LucideIcons.moon,
  'sound' => LucideIcons.audioLines,
  'movement' => LucideIcons.personStanding,
  'autogenic-training' => LucideIcons.thermometerSun,
  'progressive-muscle-relaxation' => LucideIcons.activity,
  'routine' => LucideIcons.repeat,
  'dream-journey' => LucideIcons.cloudMoon,
  'knowledge' => LucideIcons.bookOpen,
  'morning-story' => LucideIcons.sunrise,
  _ => LucideIcons.headphones,
};

/// What tells a library item at a glance: its category, who speaks it and
/// its lengths.
String itemLine(
  BuildContext context,
  LibraryCatalogue catalogue,
  LibraryItem item,
) {
  final l10n = AppLocalizations.of(context);
  return [
    categoryName(context, catalogue, item.category),
    ?item.speaker,
    if (catalogue.languagesUsed.length > 1) languageName(l10n, item.language),
    item.audio.map((audio) => l10n.minutes(minutesOf(audio))).join(', '),
  ].join(' · ');
}

/// The spoken language [tag] in the app's language; the tag itself for one
/// the app has no name for.
String languageName(AppLocalizations l10n, String tag) =>
    switch (languageKey(tag)) {
      'en' => l10n.languageEnglish,
      'de' => l10n.languageGerman,
      _ => tag,
    };

/// [category]'s badge, as a practice's kind's.
class const CategoryBadge(
  final String category, {
  final double size = 40,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(
        categoryIcon(category),
        size: size / 2,
        color: scheme.onTertiaryContainer,
      ),
    );
  }
}

/// A library item as a row, opening its page in Explore (as a lesson of
/// [courseId] where given); with [done], a tick of a lesson done.
class const LibraryItemTile(
  final LibraryItem item, {
  final String? courseId,
  final String? title,
  final bool? done,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalogue = context.select<LibraryCubit, LibraryCatalogue>(
      (cubit) => cubit.state.catalogue,
    );
    return ListTile(
      leading: switch (done) {
        true => CircleAvatar(
          child: Icon(
            LucideIcons.check,
            semanticLabel: l10n.libraryLessonDone,
          ),
        ),
        _ => CategoryBadge(item.category),
      },
      title: Text(
        title ?? item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        itemLine(context, catalogue, item),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(LucideIcons.chevronRight),
      // A lesson over its course, which back returns to; else in Explore.
      onTap: () => courseId == null
          ? context.go(EnhydraPaths.libraryItem(item.id))
          : unawaited(
              context.push(
                EnhydraPaths.libraryItem(item.id, courseId: courseId),
              ),
            ),
    );
  }
}

/// A library course as a card: its title, lessons and how many are done.
class const LibraryCourseCard(final LibraryCourse course, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<LibraryCubit>().state;
    final done = state.doneOf(course);
    return SectionCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(EnhydraPaths.libraryCourse(course.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CategoryBadge(course.category, size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      [
                        l10n.libraryCourse,
                        l10n.libraryLessons(course.lessons.length),
                        if (done > 0)
                          l10n.libraryLessonsDone(done, course.lessons.length),
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.chevronRight),
            ],
          ),
        ),
      ),
    );
  }
}

/// A library item as a card, as a practice's in Explore.
class const LibraryItemCard(final LibraryItem item, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalogue = context.select<LibraryCubit, LibraryCatalogue>(
      (cubit) => cubit.state.catalogue,
    );
    return SectionCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(EnhydraPaths.libraryItem(item.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CategoryBadge(item.category, size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      itemLine(context, catalogue, item),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.chevronRight),
            ],
          ),
        ),
      ),
    );
  }
}
