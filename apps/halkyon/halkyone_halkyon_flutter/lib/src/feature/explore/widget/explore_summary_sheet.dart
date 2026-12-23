import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/bloc/explore_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/bloc/explore_releases_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/widget/explore_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_threads.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/license_footer.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the summary of the published [studyset]: its title, author, whole
/// description, languages, what it holds, its latest release and its
/// licence with the credits; Add to library below, through the
/// [ExploreBloc] above [context].
Future<void> showExploreSummary(
  BuildContext context,
  ExploreStudyset studyset,
) {
  final bloc = context.read<ExploreBloc>();
  final explore = PersonDependencies.of(context).explore;
  return showAdaptiveSheet<void>(
    context,
    builder: (sheetContext) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: bloc),
        BlocProvider(
          create: (cubitContext) =>
              ExploreReleasesCubit(explore)..load(studyset.publicId),
        ),
      ],
      child: _Summary(studyset: studyset),
    ),
  );
}

class const _Summary({required final ExploreStudyset studyset})
    extends StatefulWidget {
  @override
  State<_Summary> createState() => _SummaryState();
}

class _SummaryState() extends State<_Summary> {
  /// The release picked to add; null for the latest.
  int? _version;

  @override
  Widget build(BuildContext context) {
    final studyset = widget.studyset;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    String? nameOf(String? tag) =>
        tag == null ? null : contentLanguageName(l10n, tag);
    final languages = [
      ?nameOf(studyset.frontLanguage),
      ?nameOf(studyset.backLanguage),
    ];
    return BlocBuilder<ExploreBloc, ExploreState>(
      builder: (context, state) => SheetScaffold(
        // Its title is in the first block, under its secondary title, as
        // the library's cards set it.
        title: '',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // What it is, in its colour along the top as on its card.
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(height: 4, color: exploreColor(context, studyset)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TitleWithKicker(
                          title: studyset.title,
                          kicker: studyset.secondaryTitle,
                          titleStyle: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        // The author, whose profile it opens.
                        InkWell(
                          onTap: () => showProfileOf(context, studyset.handle),
                          child: Text(
                            l10n.exploreBy(authorLine(studyset)),
                            style: muted?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        if (studyset.basedOn case final original?)
                          Text(l10n.exploreBasedOn(original), style: muted),
                        const SizedBox(height: 12),
                        if (studyset.description.isBlank)
                          Text(
                            l10n.exploreNoDescription,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontStyle: FontStyle.italic,
                            ),
                          )
                        else
                          HalkyonContentView(content: studyset.description),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // What it holds.
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.exploreMaterial, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  if (languages.isNotEmpty)
                    Text(
                      languages.length == 2
                          ? l10n.exploreLanguagePair(languages[0], languages[1])
                          : languages.single,
                      style: muted,
                    ),
                  ExploreCounts(studyset: studyset),
                  if (studyset.learners case final learners?)
                    Text(l10n.exploreLearners(learners), style: muted),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Its releases, the one to add picked where there are several
            // (the developer's, 27 Nov 2026), and what people say about it.
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._release(context, muted),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    // Its icon on the edge the lines above start at.
                    style: TextButton.styleFrom(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                    ),
                    icon: const Icon(LucideIcons.messagesSquare, size: 18),
                    label: Text(l10n.studysetFeedback),
                    onPressed: () => showStudysetFeedback(
                      context,
                      publicId: studyset.publicId,
                      title: studyset.title,
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                    ),
                    icon: const Icon(
                      LucideIcons.messageCircleQuestionMark,
                      size: 18,
                    ),
                    label: Text(l10n.discussionsTitle),
                    onPressed: () => context.push(
                      RoutePaths.discussions(
                        studyset.publicId,
                        version: studyset.version,
                        title: studyset.title,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Its credits beneath the blocks, as at the foot of a studyset.
            LicenseFooter(
              content: StudysetContent(
                title: studyset.title,
                description: studyset.description,
                license: studyset.license,
                licenseHolder: studyset.licenseHolder,
                licenseYear: studyset.licenseYear,
              ),
            ),
          ],
        ),
        footer: ExploreAddButton(
          studyset: studyset,
          state: state,
          wide: true,
          version: _version,
        ),
      ),
    );
  }

  /// The release to add: the latest alone, or a dropdown of every release
  /// with the tags its author gave it; and what changed in it.
  List<Widget> _release(BuildContext context, TextStyle? muted) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final studyset = widget.studyset;
    final releases = context.watch<ExploreReleasesCubit>().state ?? const [];
    final notes = switch (releases.where(
      (release) => release.version == _version,
    )) {
      Iterable(isNotEmpty: true, :final first) => first.notes,
      _ => studyset.notes,
    };
    return [
      if (releases.length < 2)
        Text(
          l10n.exploreLatestRelease(
            studyset.version,
            releaseDate(context, studyset.releasedAt),
          ),
          style: theme.textTheme.titleSmall,
        )
      else ...[
        const SizedBox(height: 4),
        DropdownMenu<int>(
          expandedInsets: EdgeInsets.zero,
          label: Text(l10n.exploreVersion),
          initialSelection: _version ?? releases.first.version,
          onSelected: (version) => setState(
            () => _version = version == releases.first.version ? null : version,
          ),
          dropdownMenuEntries: [
            for (final (index, release) in releases.indexed)
              DropdownMenuEntry(
                value: release.version,
                label: [
                  if (index == 0)
                    l10n.exploreVersionLatest(release.version)
                  else
                    l10n.exploreVersionOf(release.version),
                  ...release.tags,
                  releaseDate(context, release.releasedAt),
                ].join(' · '),
              ),
          ],
        ),
      ],
      if (notes.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(notes, style: muted),
      ],
    ];
  }
}
