import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/bloc/publish_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/open_license.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/release_material.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/unsettled_item.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the Publish sheet of [studyset], one of [all] the person's
/// studysets: whether it is published and where, its name, whether its
/// licence allows publishing, what changed, and its releases so far, with
/// Continue below, to the step confirming the notes and files that go
/// (ADR 0044, D8 and D9), and Publish there. Publishing goes through [bloc], or else the [PublishBloc]
/// above [context].
Future<void> showPublishSheet(
  BuildContext context, {
  required Studyset studyset,
  required List<Studyset> all,
  PublishBloc? bloc,
}) {
  final publishing = bloc ?? context.read<PublishBloc>();
  return showAdaptiveSheet<void>(
    context,
    builder: (sheetContext) => BlocProvider.value(
      value: publishing,
      child: _PublishSheet(studyset: studyset, all: all),
    ),
  );
}

class const _PublishSheet({
  required final Studyset studyset,
  required final List<Studyset> all,
}) extends StatefulWidget {
  @override
  State<_PublishSheet> createState() => _PublishSheetState();
}

class _PublishSheetState() extends State<_PublishSheet> {
  late final _slug = TextEditingController(
    text: switch (context.read<PublishBloc>().state) {
      PublishStateReady(:final publication?) => publication.slug,
      _ => slugFrom(widget.studyset.content.title),
    },
  );
  final _notes = TextEditingController();

  /// The next release's own tags, separated by commas.
  final _releaseTags = TextEditingController();

  /// The names of the tags the release would send, as read for the sheet;
  /// read again after they changed.
  Future<Map<String, String>>? _tagNames;

  /// Those names as the person saw them: what Publish sends, and nothing
  /// else (the final reading of 22 Oct).
  Map<String, String>? _tagNamesShown;

  /// Whether the step confirming the material shows, in the form's place.
  var _confirming = false;

  /// Whether the studyset is a topic: published with its studyset alone,
  /// so its sheet only shows and withdraws what it published on its own
  /// before (the developer's, 17 Nov 2026).
  bool get _topic => ancestorsOf(widget.studyset.id, widget.all).isNotEmpty;

  /// What Explore shows as its description, once changed here; until then
  /// the latest release's, else the studyset's own ([_aboutIn]).
  RichContent? _about;

  RichContent _aboutIn(PublishState state) =>
      _about ??
      switch (state) {
        PublishStateReady(:final publication?)
            when publication.latest?.description != null =>
          publication.latest!.description!,
        _ => widget.studyset.content.description,
      };

  Future<void> _editAbout() async {
    final l10n = AppLocalizations.of(context);
    final edited = await editRichText(
      context,
      _aboutIn(context.read<PublishBloc>().state),
      title: l10n.publishDescription,
    );
    if (edited != null && mounted) {
      setState(() => _about = edited);
    }
  }

  @override
  void dispose() {
    _slug.dispose();
    _notes.dispose();
    _releaseTags.dispose();
    super.dispose();
  }

  void _confirm() {
    // Said under the field until they would do.
    if (releaseTagsIn(_releaseTags.text) == null) {
      return;
    }
    setState(() => _confirming = true);
    context.read<PublishBloc>().add(
      PublishEventMaterialAsked(
        subtree: subtreeOf(widget.studyset.id, widget.all),
      ),
    );
  }

  void _publish() {
    final bloc = context.read<PublishBloc>();
    bloc.add(
      PublishEventRequested(
        slug: _slug.text,
        notes: _notes.text,
        subtree: subtreeOf(widget.studyset.id, widget.all),
        tagNames: _tagNamesShown,
        description: _aboutIn(bloc.state),
        releaseTags: releaseTagsIn(_releaseTags.text) ?? const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<PublishBloc, PublishState>(
      listenWhen: (before, now) =>
          now is PublishStateReady &&
          (now.outcome != null || (now.problem != null && before != now)),
      listener: (context, state) {
        // A refusal is said in the form, as is a release that went out.
        if (state
            case PublishStateReady(
              :final problem,
              :final outcome,
            )
            when problem != null || outcome == PublishOutcome.published) {
          setState(() => _confirming = false);
        }
        if (state case PublishStateReady(:final problem, outcome: null)
            when problem != PublishProblem.tagNamesChanged) {
          return;
        }
        if (state case PublishStateReady(
          problem: PublishProblem.tagNamesChanged,
          outcome: null,
        )) {
          // Read again, for the person to see what would go now.
          setState(() {
            _tagNames = null;
            _tagNamesShown = null;
          });
          return;
        }
        final message = switch (state) {
          PublishStateReady(
            outcome: PublishOutcome.published,
            :final publication?,
          ) =>
            l10n.publishDone(publication.latest!.version),
          PublishStateReady(outcome: PublishOutcome.withdrawn) =>
            l10n.publishWithdrawnDone,
          _ => l10n.publishFailed,
        };
        if (state case PublishStateReady(
          outcome: PublishOutcome.published,
          :final publication?,
        )) {
          _notes.clear();
          _releaseTags.clear();
          _slug.text = publication.slug;
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      builder: (context, state) => SheetScaffold(
        title: l10n.publishTitle,
        hasSnackBars: true,
        body: switch (state) {
          PublishStateLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: AppLoadingIndicator()),
          ),
          PublishStateUnreachable() => Column(
            children: [
              Text(l10n.publishUnreachable),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => context.read<PublishBloc>().add(
                  const PublishEventStarted(),
                ),
                child: Text(l10n.publishRetry),
              ),
            ],
          ),
          final PublishStateReady ready when _confirming => _MaterialStep(
            studyset: widget.studyset,
            all: widget.all,
            choice: ready.material,
            enabled: !ready.publishing,
          ),
          final PublishStateReady ready => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Form(
                studyset: widget.studyset,
                all: widget.all,
                state: ready,
                slug: _slug,
                notes: _notes,
                releaseTags: _releaseTags,
                about: _aboutIn(ready),
                onEditAbout: _editAbout,
              ),
              if (ready.profile != null && !_topic)
                PublishTagNames(
                  key: ValueKey(
                    // shown only where the instance publishes (`showShareSheet`)
                    _tagNames ??= PersonDependencies.of(
                      context,
                    ).publishing.tagNamesOf(widget.studyset.id),
                  ),
                  names: _tagNames!,
                  onShown: (names) => _tagNamesShown = names,
                ),
            ],
          ),
        },
        footer: switch (state) {
          PublishStateReady() when _topic => null,
          PublishStateReady(profile: _?, :final publishing, :final material)
              when _confirming =>
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: publishing
                      ? null
                      : () => setState(() => _confirming = false),
                  child: Text(l10n.publishBack),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: publishing || material == null ? null : _publish,
                  icon: publishing
                      ? const ButtonLoadingIndicator()
                      : const Icon(LucideIcons.globe),
                  label: Text(
                    l10n.publishButton(state.publication?.nextVersion ?? 1),
                  ),
                ),
              ],
            ),
          PublishStateReady(profile: _?, :final publishing) => Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.icon(
              onPressed: publishing ? null : _confirm,
              icon: const Icon(LucideIcons.arrowRight),
              label: Text(l10n.publishContinue),
            ),
          ),
          _ => null,
        },
      ),
    );
  }
}

/// The step confirming the notes, PDFs and other files of the next
/// release (ADR 0044, D8 and D9): each kind with a box ticking all of it,
/// each item with its own and a menu choosing everything but it or nothing
/// but it; [choice] null while read.
class const _MaterialStep({
  required final Studyset studyset,
  required final List<Studyset> all,
  required final MaterialChoice? choice,
  required final bool enabled,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final choice = this.choice;
    if (choice == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: AppLoadingIndicator()),
      );
    }
    if (choice.items.isEmpty) {
      return Text(l10n.publishMaterialNone);
    }
    final titles = {for (final studyset in all) studyset.id: studyset};
    void choose(MaterialChoice next) =>
        context.read<PublishBloc>().add(PublishEventMaterialChosen(next));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.publishMaterialIntro),
        for (final kind in MaterialKind.values)
          if (choice.of(kind) case final items when items.isNotEmpty) ...[
            const SizedBox(height: 12),
            CheckboxListTile(
              key: ValueKey('material-kind-${kind.name}'),
              tristate: true,
              value: choice.allOf(kind),
              enabled: enabled,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text(
                switch (kind) {
                  MaterialKind.note => l10n.publishMaterialNotes(items.length),
                  MaterialKind.pdf => l10n.publishMaterialPdfs(items.length),
                  MaterialKind.file => l10n.publishMaterialFiles(items.length),
                  MaterialKind.web => l10n.publishMaterialWeb(items.length),
                },
                style: theme.textTheme.titleSmall,
              ),
              onChanged: (_) => choose(
                choice.withKind(kind, ticked: choice.allOf(kind) != true),
              ),
            ),
            for (final item in items)
              CheckboxListTile(
                key: ValueKey('material-${item.id}'),
                value: choice.ticked.contains(item.id),
                enabled: enabled,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsetsDirectional.only(start: 16),
                title: CutText(
                  item.title.trim().isEmpty ? l10n.publishUntitled : item.title,
                  maxLines: 2,
                ),
                subtitle: item.studysetId == studyset.id
                    ? null
                    : CutText(
                        titles[item.studysetId]?.content.title ?? '',
                        maxLines: 1,
                      ),
                secondary: MenuAnchor(
                  menuChildren: [
                    MenuItemButton(
                      onPressed: () => choose(choice.allBut(item.id)),
                      child: Text(l10n.publishMaterialAllBut),
                    ),
                    MenuItemButton(
                      onPressed: () => choose(choice.onlyThis(item.id)),
                      child: Text(l10n.publishMaterialOnlyThis),
                    ),
                  ],
                  builder: (context, menu, _) => IconButton(
                    key: ValueKey('material-menu-${item.id}'),
                    tooltip: l10n.publishMaterialOptions,
                    onPressed: enabled
                        ? () => menu.isOpen ? menu.close() : menu.open()
                        : null,
                    icon: const Icon(LucideIcons.ellipsisVertical),
                  ),
                ),
                onChanged: (_) => choose(choice.toggled(item.id)),
              ),
          ],
        const SizedBox(height: 12),
        Text(
          l10n.publishMaterialCount(choice.ticked.length),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class const _Form({
  required final Studyset studyset,
  required final List<Studyset> all,
  required final PublishStateReady state,
  required final TextEditingController slug,
  required final TextEditingController notes,

  /// The next release's own tags, separated by commas.
  required final TextEditingController releaseTags,

  /// What Explore shows as its description.
  required final RichContent about,
  required final VoidCallback onEditAbout,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final publication = state.publication;
    final profile = state.profile;
    final problem = state.problem;
    final topic = ancestorsOf(studyset.id, all).isNotEmpty;
    String? said(Set<PublishProblem> about) => switch (problem) {
      final problem? when about.contains(problem) => _problemText(
        l10n,
        problem,
        license: state.license,
      ),
      _ => null,
    };
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Status(publication: publication),
        if (publication != null && !publication.withdrawn)
          Text(
            switch (publication.learners) {
              final learners? => l10n.exploreLearners(learners),
              null => l10n.publishLearnersFew,
            },
            style: muted,
          ),
        if (publication != null)
          // Its discussions: what people ask about it, for its author to
          // answer, hide and block in (ADR 0013).
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsetsDirectional.only(end: 8),
              ),
              onPressed: () => context.push(
                RoutePaths.discussions(
                  publication.publicId,
                  version: publication.releases.fold<int>(
                    0,
                    (latest, release) => math.max(latest, release.version),
                  ),
                ),
              ),
              icon: const Icon(LucideIcons.messageCircleQuestionMark),
              label: Text(l10n.discussionsTitle),
            ),
          ),
        const SizedBox(height: 8),
        Text(topic ? l10n.publishTopicOnly : l10n.publishIntro, style: muted),
        const SizedBox(height: 16),
        // A topic gets no release of its own (the developer's, 17 Nov 2026).
        if (topic)
          const SizedBox.shrink()
        else if (profile == null) ...[
          Text(l10n.publishNoProfile),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.go(RoutePaths.profile);
              },
              icon: const Icon(LucideIcons.user),
              label: Text(l10n.publishMakeProfile),
            ),
          ),
        ] else ...[
          ValueListenableBuilder(
            valueListenable: slug,
            builder: (context, value, _) => TextField(
              maxLength: maxSlugLength,
              buildCounter: nearLimitCounter,
              controller: slug,
              readOnly: publication != null,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.publishName,
                hintText: l10n.publishNameHint,
                helperText: publication != null
                    ? l10n.publishNameFixed
                    : l10n.publishLocation(
                        '${_domainOf(profile.address)}/@${profile.handle}/'
                        '${value.text.trim()}',
                      ),
                helperMaxLines: 2,
                errorText: said({
                  PublishProblem.slugInvalid,
                  PublishProblem.slugTaken,
                  PublishProblem.slugFixed,
                }),
                errorMaxLines: 2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _Licence(
            studyset: studyset,
            all: all,
            notOpen: problem == PublishProblem.licenseNotOpen
                ? state.items
                : const [],
          ),
          const SizedBox(height: 16),
          ChevronField(
            label: l10n.publishDescription,
            value: about.isBlank
                ? null
                : about.plainText.trim().isNotEmpty
                ? about.plainText.trim()
                : l10n.studysetSheetDescriptionAdded,
            placeholder: l10n.publishDescriptionAdd,
            helperText: l10n.publishDescriptionHelp,
            onTap: state.publishing ? null : onEditAbout,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: notes,
            minLines: 2,
            maxLines: 6,
            maxLength: maxReleaseNotesLength,
            decoration: InputDecoration(
              labelText: l10n.publishNotes,
              hintText: l10n.publishNotesHint,
              alignLabelWithHint: true,
              errorText: said({PublishProblem.notesTooLong}),
            ),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder(
            valueListenable: releaseTags,
            builder: (context, value, _) => TextField(
              controller: releaseTags,
              maxLength: TextLimits.message,
              buildCounter: nearLimitCounter,
              decoration: InputDecoration(
                labelText: l10n.publishTags,
                hintText: l10n.publishTagsHint,
                errorText: releaseTagsIn(value.text) == null
                    ? l10n.publishTagsInvalid
                    : said({PublishProblem.tagInvalid}),
              ),
            ),
          ),
          if (said({
                PublishProblem.filesMissing,
                PublishProblem.nothingChanged,
                PublishProblem.busy,
                PublishProblem.noProfile,
                PublishProblem.forkForbidden,
                PublishProblem.licenseMustStay,
                PublishProblem.topic,
              })
              case final text?) ...[
            const SizedBox(height: 8),
            Text(text, style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (problem == PublishProblem.conflicts) ...[
            const SizedBox(height: 8),
            _Unsettled(items: state.unsettled),
          ],
        ],
        if (publication != null && !publication.withdrawn) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: state.publishing
                  ? null
                  : () async {
                      final bloc = context.read<PublishBloc>();
                      if (await confirmDestructiveAction(
                        context,
                        title: l10n.publishWithdrawTitle,
                        message: l10n.publishWithdrawMessage,
                        confirmLabel: l10n.publishWithdraw,
                      )) {
                        bloc.add(const PublishEventWithdrawn());
                      }
                    },
              icon: const Icon(LucideIcons.eyeOff),
              label: Text(l10n.publishWithdraw),
            ),
          ),
        ],
        if (publication != null && publication.releases.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.publishReleases, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final release in publication.releases)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                l10n.publishRelease(
                  release.version,
                  _date(context, release.releasedAt),
                ),
              ),
              subtitle: release.notes.isEmpty && release.tags.isEmpty
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (release.tags.isNotEmpty)
                          CutText(
                            release.tags.join(' · '),
                            maxLines: 2,
                            style: TextStyle(color: theme.colorScheme.primary),
                          ),
                        if (release.notes.isNotEmpty)
                          CutText(
                            release.notes,
                            maxLines: 2,
                          ),
                      ],
                    ),
              trailing: topic || profile == null
                  ? null
                  : IconButton(
                      tooltip: l10n.publishReleaseTagsOf(release.version),
                      icon: const Icon(LucideIcons.tag),
                      onPressed: state.publishing
                          ? null
                          : () async {
                              final bloc = context.read<PublishBloc>();
                              final tags = await _askReleaseTags(
                                context,
                                release,
                              );
                              if (tags != null) {
                                bloc.add(
                                  PublishEventReleaseTagged(
                                    version: release.version,
                                    tags: tags,
                                  ),
                                );
                              }
                            },
                    ),
            ),
        ],
      ],
    );
  }
}

/// Whether the studyset is private, or published and where.
class const _Status({required final Publication? publication})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final publication = this.publication;
    final latest = publication?.latest;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(switch (publication) {
        Publication(withdrawn: true) => LucideIcons.eyeOff,
        _ when latest == null => LucideIcons.lockOpen,
        _ => LucideIcons.globe,
      }),
      title: Text(switch (latest) {
        null => l10n.publishPrivate,
        _ when publication!.withdrawn => l10n.publishWithdrawn,
        final latest => l10n.publishPublished(
          latest.version,
          _date(context, latest.releasedAt),
        ),
      }),
      subtitle: publication == null
          ? null
          : SelectableText(
              publication.location,
              style: theme.textTheme.bodySmall,
            ),
      trailing: publication == null
          ? null
          : IconButton(
              tooltip: l10n.publishCopyLocation,
              icon: const Icon(LucideIcons.copy),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(
                  ClipboardData(text: publication.location),
                );
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text(l10n.publishLocationCopied)),
                  );
              },
            ),
    );
  }
}

/// The studyset's licence and whether it allows publishing; with
/// [notOpen], the studysets inside whose licence the instance refused.
class const _Licence({
  required final Studyset studyset,
  required final List<Studyset> all,
  required final List<String> notOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final license = studyset.content.license?.trim() ?? '';
    final open = allowsPublishing(license);
    final others = [
      for (final id in notOpen)
        if (id != studyset.id)
          switch (all.where((each) => each.id == id).firstOrNull) {
            final inside? => inside.content.title,
            null => l10n.publishUntitled,
          },
    ];
    final colour = open && others.isEmpty
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.publishLicence, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(
              open ? LucideIcons.circleCheck : LucideIcons.circleX,
              size: 18,
              color: colour,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(license.isEmpty ? l10n.publishLicenceNone : license),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          switch (license) {
            _ when !open => l10n.publishLicenceClosed,
            _ when forbidsAdaptations(license) =>
              l10n.publishLicenceNoDerivatives,
            _ => l10n.publishLicenceOpen,
          },
          style: theme.textTheme.bodySmall?.copyWith(color: colour),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            l10n.publishLicenceNotOpen(others.join(', ')),
            style: theme.textTheme.bodySmall?.copyWith(color: colour),
          ),
        ],
      ],
    );
  }
}

/// The cards, notes and steps to settle before publishing, each opening
/// where it is settled.
class const _Unsettled({required final List<UnsettledItem> items})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    if (items.isEmpty) {
      return Text(
        l10n.publishConflictsElsewhere,
        style: TextStyle(color: error),
      );
    }
    void open(UnsettledItem item) {
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      switch (item) {
        case UnsettledItem(kind: UnsettledKind.card):
          router.push(RoutePaths.card(item.studysetId, item.id));
        case UnsettledItem(kind: UnsettledKind.note):
          router.go(RoutePaths.note(item.studysetId, item.id));
        case UnsettledItem(kind: UnsettledKind.step, :final pathId?):
          router.go(RoutePaths.pathStep(item.studysetId, pathId, item.id));
        case UnsettledItem(kind: UnsettledKind.step, pathId: null):
          break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.publishConflicts, style: TextStyle(color: error)),
        for (final item in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(switch (item.kind) {
              UnsettledKind.card => LucideIcons.layers,
              UnsettledKind.note => LucideIcons.notebookPen,
              UnsettledKind.step => LucideIcons.route,
            }),
            title: CutText(
              item.title.isEmpty ? l10n.publishUntitled : item.title,
              maxLines: 1,
            ),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: () => open(item),
          ),
      ],
    );
  }
}

/// The domain of a handle's [address] (`ada@halkyon.eu`).
String _domainOf(String address) => address.substring(address.indexOf('@') + 1);

String _date(BuildContext context, DateTime at) => DateFormat.yMMMd(
  AppLocalizations.of(context).localeName,
).format(at.toLocal());

String _problemText(
  AppLocalizations l10n,
  PublishProblem problem, {
  String? license,
}) => switch (problem) {
  PublishProblem.noProfile => l10n.publishNoProfile,
  PublishProblem.licenseNotOpen => l10n.publishLicenceClosed,
  PublishProblem.conflicts => l10n.publishConflictsElsewhere,
  PublishProblem.filesMissing => l10n.publishFilesMissing,
  PublishProblem.nothingChanged => l10n.publishNothingChanged,
  PublishProblem.notesTooLong => l10n.publishNotesTooLong,
  PublishProblem.slugInvalid => l10n.publishSlugInvalid,
  PublishProblem.slugTaken => l10n.publishSlugTaken,
  PublishProblem.slugFixed => l10n.publishNameFixed,
  PublishProblem.busy => l10n.publishBusy,
  PublishProblem.forkForbidden => l10n.publishForkForbidden,
  PublishProblem.licenseMustStay => l10n.publishLicenseMustStay(
    license ?? '',
  ),
  PublishProblem.private => l10n.publishPrivateRefused,
  PublishProblem.tagNamesMismatch => l10n.publishTagNames,
  PublishProblem.topic => l10n.publishTopicRefused,
  PublishProblem.tagNamesChanged => l10n.publishTagNamesChanged,
  PublishProblem.tagInvalid => l10n.publishTagsInvalid,
};

/// The names of the tags a release sends, which the instance learns, shown
/// before Publish (the short reading of 22 Oct): the person sees each name
/// that goes out; none while they can't be had.
class const PublishTagNames({
  required final Future<Map<String, String>> names,

  /// Called with the names once they are shown.
  final void Function(Map<String, String> names)? onShown,
  super.key,
}) extends StatefulWidget {
  @override
  State<PublishTagNames> createState() => _PublishTagNamesState();
}

class _PublishTagNamesState() extends State<PublishTagNames> {
  /// The names sent, sorted; null until known, or where they can't be had.
  List<String>? _sent;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    try {
      final names = await widget.names;
      if (mounted) {
        setState(() => _sent = [...names.values]..sort());
        widget.onShown?.call(names);
      }
    } on Object {
      // Something in it is private: publishing is refused anyway.
    }
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sent;
    if (sent == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        sent.isEmpty
            ? l10n.publishTagsSentNone
            : l10n.publishTagsSent(sent.join(', ')),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Asks for the tags of [release], starting from its own; null when
/// cancelled.
Future<List<String>?> _askReleaseTags(BuildContext context, Release release) =>
    showDialog<List<String>>(
      context: context,
      builder: (context) => _ReleaseTagsDialog(release: release),
    );

/// The tags of [release], separated by commas, to change.
class const _ReleaseTagsDialog({required final Release release})
    extends StatefulWidget {
  @override
  State<_ReleaseTagsDialog> createState() => _ReleaseTagsDialogState();
}

class _ReleaseTagsDialogState() extends State<_ReleaseTagsDialog> {
  late final _tags = TextEditingController(
    text: widget.release.tags.join(', '),
  );

  @override
  void dispose() {
    _tags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: _tags,
      builder: (context, value, _) {
        final tags = releaseTagsIn(value.text);
        return AlertDialog(
          title: Text(l10n.publishReleaseTagsOf(widget.release.version)),
          content: TextField(
            controller: _tags,
            autofocus: true,
            maxLength: TextLimits.message,
            buildCounter: nearLimitCounter,
            decoration: InputDecoration(
              labelText: l10n.publishTags,
              hintText: l10n.publishTagsHint,
              helperText: l10n.publishTagsMove,
              helperMaxLines: 3,
              errorText: tags == null ? l10n.publishTagsInvalid : null,
              errorMaxLines: 2,
            ),
            onSubmitted: tags == null
                ? null
                : (_) => Navigator.of(context).pop(tags),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: tags == null
                  ? null
                  : () => Navigator.of(context).pop(tags),
              child: Text(l10n.commonSave),
            ),
          ],
        );
      },
    );
  }
}
