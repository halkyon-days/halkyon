import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/jellyfin_tags_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/tags_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows every tag with how many flashcards, notes and paths have it, to
/// add, rename,
/// recolour and delete tags; a deletion can be undone for a few seconds.
/// With tags made for Jellyfin, a switch hides those on cards being
/// studied, which then show faint here. Given a studyset [within], those
/// of it and what is inside it alone, or with [wholeTree] those of its
/// whole tree ([tagsBlocWithin]).
Future<void> showManageTagsSheet(
  BuildContext context, {
  String? within,
  bool wholeTree = false,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (context) =>
            tagsBlocWithin(context, within, wholeTree: wholeTree),
      ),
      BlocProvider(
        create: (context) =>
            JellyfinTagsBloc(PersonDependencies.of(context).settings)
              ..add(const JellyfinTagsEventStarted()),
      ),
    ],
    child: const _ManageTags(),
  ),
);

/// A [TagsBloc] following the person's tags, those of the studyset
/// [within] and everything inside it alone where one is given (the
/// developer's, 18 Dec 2026: a book's chapter tags stay in its studyset),
/// or with [wholeTree] those of its whole tree.
TagsBloc tagsBlocWithin(
  BuildContext context,
  String? within, {
  bool wholeTree = false,
}) {
  final person = PersonDependencies.of(context);
  return TagsBloc(
    person.tags,
    scope: switch (within) {
      final id? => (
        studysetId: id,
        studysets: person.studysets,
        cards: person.cards,
        notes: person.notes,
        paths: person.paths,
        wholeTree: wholeTree,
      ),
      null => null,
    },
  )..add(const TagsEventStarted());
}

class const _ManageTags() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<TagsBloc, TagsState>(
      builder: (context, state) => SheetScaffold(
        title: l10n.tagManageTitle,
        heightFactor: 0.8,
        // The Undo of a deletion shows on the sheet, where it can be tapped.
        hasSnackBars: true,
        footer: switch (state) {
          TagsStateLoaded(:final tagging) => Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _add(context, tagging),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.tagManageAdd),
            ),
          ),
          _ => null,
        },
        body: switch (state) {
          TagsStateLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: AppLoadingIndicator()),
          ),
          TagsStateFailed() => Text(l10n.tagsReadFailed),
          TagsStateLoaded(shown: []) => Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 20),
            child: Text(
              l10n.tagManageEmpty,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          final TagsStateLoaded loaded => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (loaded.shown.any((tag) => tag.fromJellyfin))
                const _HideJellyfinTags(),
              const SizedBox(height: 8),
              for (final tag in loaded.shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _TagRow(
                    tag: tag,
                    tagging: loaded.tagging,
                    count: loaded.countOf(tag.id),
                  ),
                ),
            ],
          ),
        },
      ),
    );
  }

  Future<void> _add(BuildContext context, Tagging tagging) async {
    final bloc = context.read<TagsBloc>();
    if (await showTagSheet(context, tagging: tagging) case final content?) {
      bloc.add(TagsEventCreateRequested(content));
    }
  }
}

/// Whether cards being studied leave out the tags made for Jellyfin
/// (decided 2026-10-13): the shows, episodes, artists and songs words were
/// met in, which would crowd a common word's card.
class const _HideJellyfinTags() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: ExplainedTitle(
        l10n.tagManageHideJellyfin,
        help: l10n.tagManageHideJellyfinHint,
      ),
      value: context.watch<JellyfinTagsBloc>().state ?? false,
      onChanged: (hidden) => context.read<JellyfinTagsBloc>().add(
        JellyfinTagsEventHidingChosen(hidden),
      ),
    );
  }
}

/// A tag with its count of flashcards, and editing and deleting it; faint
/// while cards being studied leave it out.
class const _TagRow({
  required final Tag tag,
  required final Tagging tagging,

  /// How many cards, notes and paths have it.
  required final int count,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = tagColor(tag);
    final hidden =
        tag.fromJellyfin &&
        (context.select<JellyfinTagsBloc, bool?>((bloc) => bloc.state) ??
            false);
    return Row(
      children: [
        Expanded(
          child: Opacity(
            opacity: hidden ? hiddenTagOpacity : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: color.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: CutText(
                l10n.tagManageRow(tag.name, count),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color.foreground,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.tagManageEdit,
          onPressed: () => _edit(context),
          icon: const Icon(LucideIcons.pencil, size: 18),
        ),
        IconButton(
          tooltip: l10n.tagManageDelete,
          onPressed: () => _delete(context),
          icon: Icon(
            LucideIcons.trash2,
            size: 18,
            color: theme.colorScheme.error,
          ),
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context) async {
    final bloc = context.read<TagsBloc>();
    if (await showTagSheet(context, tagging: tagging, initial: tag)
        case final content?) {
      bloc.add(TagsEventUpdateRequested(tag.id, content));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<TagsBloc>();
    if (!await confirmDestructiveAction(
          context,
          title: l10n.tagDeleteTitle(tag.name),
          message: l10n.tagDeleteMessage(tagging.cardsWith(tag.id).length),
          confirmLabel: l10n.tagDeleteConfirm,
        ) ||
        !context.mounted) {
      return;
    }
    bloc.add(TagsEventDeleteRequested(tag.id));
    showUndoSnackBar(
      context,
      message: l10n.tagDeleted(tag.name),
      onUndo: () => bloc.add(const TagsEventUndoDeleteRequested()),
    );
  }
}
