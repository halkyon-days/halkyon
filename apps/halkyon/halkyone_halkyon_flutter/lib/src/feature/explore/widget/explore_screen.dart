import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/license_link.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_counts_line.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/bloc/explore_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/widget/explore_summary_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The Explore tab (ADR 0005, rule 4): the studysets published on the
/// instance, found by fit (search, languages, kinds of content, licence), the newest
/// release first, never by popularity; a page at a time, the next only when
/// asked for. Each opens a summary, and is added to the library as a copy.
class const ExploreScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        ExploreBloc(PersonDependencies.of(context).explore)
          ..add(const ExploreEventFiltered(ExploreFilter())),
    child: const _Explore(),
  );
}

class const _Explore() extends StatefulWidget {
  @override
  State<_Explore> createState() => _ExploreState();
}

class _ExploreState() extends State<_Explore> {
  /// The app bar, whose search Explore chosen again opens.
  final _bar = GlobalKey<SearchAppBarState>();

  /// Waits for typing to pause before asking the instance.
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    super.dispose();
  }

  void _filter(ExploreFilter Function(ExploreFilter filter) change) {
    final bloc = context.read<ExploreBloc>();
    bloc.add(ExploreEventFiltered(change(bloc.state.filter)));
  }

  void _search(String text) {
    _typing?.cancel();
    _typing = Timer(
      // Emptied, everything shows again at once.
      text.isEmpty ? Duration.zero : const Duration(milliseconds: 400),
      () => _filter(
        (filter) => ExploreFilter(
          text: text,
          frontLanguage: filter.frontLanguage,
          backLanguage: filter.backLanguage,
          kinds: filter.kinds,
          uses: filter.uses,
          license: filter.license,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Explore chosen again opens the search too, on a phone bringing up
    // the keyboard (the developer's, 2 Dec 2026).
    return TabChosenAgain(
      onChosenAgain: () => _bar.currentState?.open(),
      child: TopGradient(
        color: Brand.primary,
        background: Theme.of(context).colorScheme.surface,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // The search grows out of its button, Ctrl+K opening it too
          // (the developer's, 27 Nov and 17 Dec 2026).
          appBar: SearchAppBar(
            key: _bar,
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            title: Text(l10n.exploreTitle),
            hintText: l10n.exploreSearch,
            onChanged: _search,
          ),
          body: BlocConsumer<ExploreBloc, ExploreState>(
            listenWhen: (before, now) => now.outcome != null,
            listener: (context, state) {
              final messenger = ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar();
              switch (state.outcome) {
                case ExploreAdded(:final studysetId):
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(l10n.exploreAdded),
                      action: SnackBarAction(
                        label: l10n.exploreOpen,
                        onPressed: () =>
                            context.go(RoutePaths.studyset(studysetId)),
                      ),
                    ),
                  );
                case ExploreNeedsNewerApp():
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.exploreNeedsNewerApp)),
                  );
                case ExploreNotReached():
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.exploreFailed)),
                  );
                case ExploreNotGivenOut():
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.exploreNotGivenOut)),
                  );
                case ExploreNotWritten():
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.exploreNotWritten)),
                  );
                case null:
                  break;
              }
            },
            builder: (context, state) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Filters(
                      filter: state.filter,
                      licenses: state.licenses,
                      onChanged: _filter,
                    ),
                    // A long list's way back up, as the Jellyfin
                    // screens have it (the developer's, 2 Dec 2026); it
                    // stands above the navigation bar by itself.
                    Expanded(
                      child: BackToTop(
                        child: _Results(state: state),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The languages, kinds of content and what the licence must allow, each
/// a chip opening its sheet.
class const _Filters({
  required final ExploreFilter filter,
  required final List<String> licenses,
  required final void Function(
    ExploreFilter Function(ExploreFilter filter) change,
  )
  onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String nameOf(String? tag) =>
        tag == null ? l10n.exploreAnyLanguage : contentLanguageName(l10n, tag);
    final languagesChosen =
        filter.frontLanguage != null || filter.backLanguage != null;
    // What the licence must allow, and the one licence, each counting.
    final licenseChoices =
        filter.uses.length + (filter.license == null ? 0 : 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: ListFilters(
        children: [
          ListFilterChip(
            icon: LucideIcons.languages,
            label: languagesChosen
                ? l10n.exploreLanguagePair(
                    nameOf(filter.frontLanguage),
                    nameOf(filter.backLanguage),
                  )
                : l10n.exploreLanguages,
            narrows: languagesChosen,
            onOpen: () => showAdaptiveSheet<void>(
              context,
              builder: (sheetContext) => _LanguagesSheet(
                filter: filter,
                onChanged: (front, back) => onChanged(
                  (filter) => ExploreFilter(
                    text: filter.text,
                    frontLanguage: front,
                    backLanguage: back,
                    kinds: filter.kinds,
                    uses: filter.uses,
                    license: filter.license,
                  ),
                ),
              ),
            ),
          ),
          ListFilterChip(
            icon: LucideIcons.layers,
            label: filter.kinds.isEmpty
                ? l10n.exploreKinds
                : l10n.exploreKindsChosen(filter.kinds.length),
            narrows: filter.kinds.isNotEmpty,
            onOpen: () => showAdaptiveSheet<void>(
              context,
              builder: (sheetContext) => _KindsSheet(
                kinds: filter.kinds,
                onChanged: (kinds) => onChanged(
                  (filter) => ExploreFilter(
                    text: filter.text,
                    frontLanguage: filter.frontLanguage,
                    backLanguage: filter.backLanguage,
                    kinds: kinds,
                    uses: filter.uses,
                    license: filter.license,
                  ),
                ),
              ),
            ),
          ),
          ListFilterChip(
            icon: LucideIcons.scale,
            label: licenseChoices == 0
                ? l10n.exploreLicense
                : l10n.exploreLicenseChosen(licenseChoices),
            narrows: licenseChoices > 0,
            onOpen: () => showAdaptiveSheet<void>(
              context,
              builder: (sheetContext) => _UsesSheet(
                uses: filter.uses,
                licenses: licenses,
                license: filter.license,
                onChanged: (uses, license) => onChanged(
                  (filter) => ExploreFilter(
                    text: filter.text,
                    frontLanguage: filter.frontLanguage,
                    backLanguage: filter.backLanguage,
                    kinds: filter.kinds,
                    uses: uses,
                    license: license,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The languages of the fronts and backs to look for, each to choose or
/// leave open; every change applies as it is made.
class const _LanguagesSheet({
  required final ExploreFilter filter,
  required final void Function(String? front, String? back) onChanged,
}) extends StatefulWidget {
  @override
  State<_LanguagesSheet> createState() => _LanguagesSheetState();
}

class _LanguagesSheetState() extends State<_LanguagesSheet> {
  late String? _front = widget.filter.frontLanguage;
  late String? _back = widget.filter.backLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languages = [
      for (final tag in contentLanguages)
        (tag: tag, name: contentLanguageName(l10n, tag)),
    ]..sort((a, b) => a.name.compareTo(b.name));
    Widget dropdown(
      String label,
      String? value,
      ValueChanged<String?> onChanged,
    ) => DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        DropdownMenuItem(child: Text(l10n.exploreAnyLanguage)),
        for (final language in languages)
          DropdownMenuItem(value: language.tag, child: Text(language.name)),
      ],
      onChanged: onChanged,
    );
    final front = dropdown(l10n.studysetSheetFrontLanguage, _front, (
      language,
    ) {
      setState(() => _front = language);
      widget.onChanged(_front, _back);
    });
    final back = dropdown(l10n.studysetSheetBackLanguage, _back, (language) {
      setState(() => _back = language);
      widget.onChanged(_front, _back);
    });
    return SheetScaffold(
      title: l10n.exploreLanguages,
      // Room for the first label, which sits on its field's outline.
      body: Padding(
        padding: const EdgeInsets.only(top: 8),
        // Side by side from medium windows on, as in Settings.
        child: context.windowSize.isAtLeastMedium
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: front),
                  const SizedBox(width: 16),
                  Expanded(child: back),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [front, const SizedBox(height: 12), back],
              ),
      ),
    );
  }
}

/// The kinds of content a studyset must hold, each to tick; every change
/// applies as it is made.
class const _KindsSheet({
  required final Set<ContentKind> kinds,
  required final ValueChanged<Set<ContentKind>> onChanged,
}) extends StatefulWidget {
  @override
  State<_KindsSheet> createState() => _KindsSheetState();
}

class _KindsSheetState() extends State<_KindsSheet> {
  late var _kinds = widget.kinds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.exploreKinds,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.exploreKindsIntro),
          const SizedBox(height: 8),
          for (final (kind, label) in [
            (ContentKind.cards, l10n.exploreKindCards),
            (ContentKind.notes, l10n.exploreKindNotes),
            (ContentKind.paths, l10n.exploreKindPaths),
            (ContentKind.pdfs, l10n.exploreKindPdfs),
          ])
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(label),
              value: _kinds.contains(kind),
              onChanged: (on) {
                setState(
                  () => _kinds = on ?? false
                      ? {..._kinds, kind}
                      : ({..._kinds}..remove(kind)),
                );
                widget.onChanged(_kinds);
              },
            ),
        ],
      ),
    );
  }
}

/// What a studyset's licence must let a learner do, each to tick, and
/// below, where the instance says which are in use, the one licence it
/// must have (the developer's decision of 17 Nov 2026); every change
/// applies as it is made.
class const _UsesSheet({
  required final Set<LicenseUse> uses,
  required final List<String> licenses,
  required final String? license,
  required final void Function(Set<LicenseUse> uses, String? license) onChanged,
}) extends StatefulWidget {
  @override
  State<_UsesSheet> createState() => _UsesSheetState();
}

class _UsesSheetState() extends State<_UsesSheet> {
  late var _uses = widget.uses;
  late var _license = widget.license;

  /// Any licence, as the radio buttons' value.
  static const _any = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.exploreLicense,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.exploreLicenseIntro),
          const SizedBox(height: 8),
          for (final (use, label, detail) in [
            (
              LicenseUse.adapt,
              l10n.exploreLicenseAdapt,
              l10n.exploreLicenseAdaptDetail,
            ),
            (
              LicenseUse.commercial,
              l10n.exploreLicenseCommercial,
              l10n.exploreLicenseCommercialDetail,
            ),
          ])
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(label),
              subtitle: Text(detail),
              value: _uses.contains(use),
              onChanged: (on) {
                setState(
                  () => _uses = on ?? false
                      ? {..._uses, use}
                      : ({..._uses}..remove(use)),
                );
                widget.onChanged(_uses, _license);
              },
            ),
          if (widget.licenses.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.exploreLicenseOne, style: theme.textTheme.titleSmall),
            RadioGroup<String>(
              groupValue: _license ?? _any,
              onChanged: (chosen) {
                setState(
                  () => _license = chosen == null || chosen == _any
                      ? null
                      : chosen,
                );
                widget.onChanged(_uses, _license);
              },
              child: Column(
                children: [
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: _any,
                    title: Text(l10n.exploreLicenseAny),
                  ),
                  for (final license in widget.licenses)
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: license,
                      title: Text(_licenseName(license)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What answers the filter: a spinner, a way to try again, a word that
/// nothing does, or the studysets with Show more below while there may be
/// more.
class const _Results({
  required final ExploreState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    void send(ExploreEvent event) => context.read<ExploreBloc>().add(event);
    Widget message(String text, {Widget? action}) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 12), action],
          ],
        ),
      ),
    );
    return switch (state) {
      ExploreState(status: ExploreStatus.loading) => const Center(
        child: AppLoadingIndicator(),
      ),
      ExploreState(status: ExploreStatus.unreachable) => message(
        l10n.exploreUnreachable,
        action: FilledButton.tonal(
          onPressed: () => send(ExploreEventFiltered(state.filter)),
          child: Text(l10n.exploreRetry),
        ),
      ),
      ExploreState(studysets: [], filter: ExploreFilter(isEmpty: true)) =>
        message(l10n.exploreEmpty),
      ExploreState(studysets: []) => message(
        l10n.exploreNothingMatches,
        action: TextButton(
          onPressed: () => send(const ExploreEventFiltered(ExploreFilter())),
          child: Text(l10n.exploreClearFilters),
        ),
      ),
      _ => AppRefreshIndicator(
        onRefresh: () async => send(ExploreEventFiltered(state.filter)),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(12),
              // In a grid as the library's studysets, cards up to 400 dp
              // wide, every one as tall, so a row lines up.
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 400,
                  mainAxisExtent: _ExploreCard.height,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: state.studysets.length,
                itemBuilder: (context, index) => _ExploreCard(
                  studyset: state.studysets[index],
                  state: state,
                ),
              ),
            ),
            if (state.hasMore)
              SliverToBoxAdapter(
                child: Center(
                  child: state.loadingMore
                      ? const Padding(
                          padding: EdgeInsets.all(8),
                          child: AppLoadingIndicator(),
                        )
                      : TextButton(
                          onPressed: () =>
                              send(const ExploreEventMoreRequested()),
                          child: Text(l10n.exploreMore),
                        ),
                ),
              ),
            // Room at the end for the navigation bar and its fade at the foot.
            SliverToBoxAdapter(
              child: SizedBox(
                height: 12 + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        ),
      ),
    };
  }
}

/// A published studyset as the library shows one of its own (decided
/// 2026-10-14): its colour along the top; its title under its secondary
/// title, the start of its description and what it holds; then, quieter,
/// who made it, which release, under which licence, and Add to library.
/// Tapping it opens its summary.
class const _ExploreCard({
  required final ExploreStudyset studyset,
  required final ExploreState state,
}) extends StatelessWidget {
  /// Every card's height, so the grid's rows line up.
  static const height = 236.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final description = studyset.description.plainText.trim();
    // Its text in its languages' shapes, as inside the studyset: the
    // theme is read below the scope, which sets the fonts.
    return LanguageScope(
      languages: (front: studyset.frontLanguage, back: studyset.backLanguage),
      child: Builder(builder: (context) => _card(context, l10n, description)),
    );
  }

  Widget _card(
    BuildContext context,
    AppLocalizations l10n,
    String description,
  ) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showExploreSummary(context, studyset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 4, color: exploreColor(context, studyset)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TitleWithKicker(
                      title: studyset.title,
                      kicker: studyset.secondaryTitle,
                      titleStyle: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      titleMaxLines: 1,
                      reserveKickerSpace: true,
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Flexible(
                        child: CutText(
                          description,
                          style: muted,
                          maxLines: 2,
                        ),
                      ),
                    ],
                    const Spacer(),
                    ExploreCounts(studyset: studyset),
                    if (studyset.learners case final learners?)
                      CutText(
                        l10n.exploreLearners(learners),
                        style: muted,
                        maxLines: 1,
                      ),
                    if (studyset.basedOn case final original?)
                      CutText(
                        l10n.exploreBasedOn(original),
                        style: muted,
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: CutText(
                      [
                        '@${studyset.handle}',
                        'v${studyset.version}',
                        _licenseName(studyset.license),
                      ].join(' · '),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ExploreAddButton(
                    studyset: studyset,
                    state: state,
                    compact: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [license] as people write it: CC BY-SA 4.0 for CC-BY-SA-4.0.
String _licenseName(String license) => license.startsWith('CC-')
    ? license
          .replaceFirst('CC-', 'CC ')
          .replaceFirstMapped(RegExp(r'-(\d)'), (match) => ' ${match[1]}')
    : license;

/// [studyset]'s colour, as the library draws a studyset's: the palette's,
/// else the outline's.
Color exploreColor(BuildContext context, ExploreStudyset studyset) =>
    PaletteColor.byName(studyset.colorName)?.background ??
    Theme.of(context).colorScheme.outline;

/// [studyset]'s author as Explore names them: their display name with
/// their handle, or the handle alone.
String authorLine(ExploreStudyset studyset) => studyset.displayName.isEmpty
    ? '@${studyset.handle}'
    : '${studyset.displayName} · @${studyset.handle}';

/// [at], a release's date, as the person's language writes days.
String releaseDate(BuildContext context, DateTime at) => DateFormat.yMMMd(
  AppLocalizations.of(context).localeName,
).format(at.toLocal());

/// What [studyset] holds, in one line.
class const ExploreCounts({required final ExploreStudyset studyset, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ContentCountsLine(
      counts: [
        (count: studyset.paths, label: l10n.studysetCountPaths),
        (count: studyset.cards, label: l10n.studysetCountFlashcards),
        (count: studyset.noteCount, label: l10n.studysetCountNotes),
        (count: studyset.pdfs, label: l10n.studysetCountFiles),
      ],
    );
  }
}

/// A licence as a chip: opening its text where that is known.
class const LicenseChip({required final String license, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final url = licenseUrl(license);
    if (url == null) {
      return Chip(label: Text(license), visualDensity: VisualDensity.compact);
    }
    return ActionChip(
      avatar: Icon(
        LucideIcons.externalLink,
        size: 16,
        color: Theme.of(context).colorScheme.primary,
      ),
      label: Text(license),
      visualDensity: VisualDensity.compact,
      tooltip: AppLocalizations.of(context).exploreReadLicence,
      onPressed: () => unawaited(launchUrl(url)),
    );
  }
}

/// Add to library for [studyset]: its progress while it is being added, In
/// your library (opening the copy) once there is a copy, and Yours (opening
/// it) for the person's own (decided 2026-10-16), the summary also adding a
/// copy anyway, to see it as learners get it. [wide] in the summary sheet,
/// which either closes; [compact] on a card, as Add and In library, leaving
/// the card's line its room.
class const ExploreAddButton({
  required final ExploreStudyset studyset,
  required final ExploreState state,
  final bool wide = false,
  final bool compact = false,

  /// The release to add; null for the latest.
  final int? version,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = wide
        ? FilledButton.styleFrom(minimumSize: const Size.fromHeight(48))
        : compact
        ? FilledButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          )
        : null;
    void add() {
      final bloc = context.read<ExploreBloc>();
      // From the summary, it goes on in the list: its progress shows on
      // the studyset's card, and what came of it below the list.
      if (wide) {
        Navigator.of(context).pop();
      }
      bloc.add(ExploreEventAddRequested(studyset, version: version));
    }

    if (state.yoursOf(studyset) case final own?) {
      final open = TextButton.icon(
        style: wide
            ? TextButton.styleFrom(minimumSize: const Size.fromHeight(48))
            : compact
            ? TextButton.styleFrom(visualDensity: VisualDensity.compact)
            : null,
        onPressed: () {
          final router = GoRouter.of(context);
          if (wide) {
            Navigator.of(context).pop();
          }
          router.go(RoutePaths.studyset(own));
        },
        icon: const Icon(LucideIcons.user),
        label: Text(l10n.exploreYours),
      );
      if (!wide || state.copies.containsKey(studyset.publicId)) {
        return open;
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          open,
          if (state.adding.containsKey(studyset.publicId))
            const Center(child: ButtonLoadingIndicator())
          else
            TextButton(onPressed: add, child: Text(l10n.exploreAddCopyAnyway)),
        ],
      );
    }
    if (state.copies[studyset.publicId] case final copy?) {
      return TextButton.icon(
        style: wide
            ? TextButton.styleFrom(minimumSize: const Size.fromHeight(48))
            : compact
            ? TextButton.styleFrom(visualDensity: VisualDensity.compact)
            : null,
        onPressed: () {
          final router = GoRouter.of(context);
          if (wide) {
            Navigator.of(context).pop();
          }
          router.go(RoutePaths.studyset(copy));
        },
        icon: const Icon(LucideIcons.check),
        label: Text(
          compact ? l10n.exploreInLibraryShort : l10n.exploreInLibrary,
        ),
      );
    }
    if (state.adding.containsKey(studyset.publicId)) {
      final progress = state.adding[studyset.publicId];
      return FilledButton.tonal(
        style: style,
        onPressed: null,
        child: progress == null
            ? const ButtonLoadingIndicator()
            : Text(l10n.explorePercent((progress * 100).round())),
      );
    }
    return FilledButton.tonalIcon(
      style: style,
      onPressed: add,
      icon: const Icon(LucideIcons.plus),
      label: Text(compact ? l10n.exploreAdd : l10n.exploreAddToLibrary),
    );
  }
}
