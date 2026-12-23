import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/pill_switch.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_filters_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/material_filters_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/model/material_filters.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Which list's filters: the notes' or the learning paths'.
enum FilteredList() {
  notes,
  paths,
}

/// The filter button of the notes or the paths ([list]), as the
/// flashcards' (a funnel with how many filters narrow on it), opening their
/// filters; [tags] are those to narrow to (the developer's, 19 Dec 2026).
class const MaterialFilterButton({
  required final FilteredList list,
  required final List<Tag> tags,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final filters = context.watch<MaterialFiltersCubit>().state;
    return CardFilterButton(
      narrowing: switch (list) {
        FilteredList.notes => filters.notesNarrowing,
        FilteredList.paths => filters.pathsNarrowing,
      },
      onPressed: () => showMaterialFiltersSheet(context, list, tags: tags),
    );
  }
}

/// Opens the filters of the notes or the paths ([list]): the notes' tags;
/// the paths' tags and progress in a switch, as the flashcards' parts.
/// Each choice narrows at once.
Future<void> showMaterialFiltersSheet(
  BuildContext context,
  FilteredList list, {
  required List<Tag> tags,
}) {
  final cubit = context.read<MaterialFiltersCubit>();
  return showAdaptiveSheet<void>(
    context,
    builder: (context) => BlocProvider.value(
      value: cubit,
      child: _FiltersSheet(list: list, tags: tags),
    ),
  );
}

/// The parts of the paths' filters.
enum _Part() {
  tag,
  progress,
}

class const _FiltersSheet({
  required final FilteredList list,
  required final List<Tag> tags,
}) extends StatefulWidget {
  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState() extends State<_FiltersSheet> {
  var _part = _Part.tag;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.watch<MaterialFiltersCubit>();
    final filters = cubit.state;
    final notes = widget.list == FilteredList.notes;
    final tagId = notes ? filters.noteTag : filters.pathTag;
    final tags = FilterChoices<String>(
      choices: [
        (null, l10n.cardFilterAllTags),
        // One narrowed to that the last item lost stays, to be taken off.
        if (tagId != null && !widget.tags.any((tag) => tag.id == tagId))
          (tagId, l10n.cardBrowserFilterTag),
        for (final tag in widget.tags) (tag.id, tag.name),
      ],
      chosen: tagId,
      onChanged: notes ? cubit.noteTagChosen : cubit.pathTagChosen,
    );
    final narrowing = notes ? filters.notesNarrowing : filters.pathsNarrowing;
    return SheetScaffold(
      title: l10n.cardFilter,
      heightFactor: 0.7,
      footer: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: narrowing == 0
              ? null
              : () {
                  if (notes) {
                    cubit.noteTagChosen(null);
                  } else {
                    cubit
                      ..pathTagChosen(null)
                      ..pathProgressChosen(const {});
                  }
                },
          child: Text(l10n.cardFiltersClear),
        ),
      ),
      body: notes
          ? tags
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PillSwitch<_Part>(
                  values: _Part.values,
                  current: _part,
                  label: (part) {
                    final (name, narrows) = switch (part) {
                      _Part.tag => (l10n.cardBrowserFilterTag, tagId != null),
                      _Part.progress => (
                        l10n.pathFilterProgress,
                        filters.pathProgress.isNotEmpty,
                      ),
                    };
                    // A dot after a part that narrows, as the flashcards'.
                    return narrows ? '$name •' : name;
                  },
                  onChosen: (part) => setState(() => _part = part),
                ),
                const SizedBox(height: 8),
                // Both laid out, so the switch holds still between them.
                IndexedStack(
                  index: _part.index,
                  children: [
                    tags,
                    Column(
                      children: [
                        for (final progress in PathProgress.values)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(pathProgressName(l10n, progress)),
                            value: filters.pathProgress.contains(progress),
                            onChanged: (on) => cubit.pathProgressChosen(
                              on ?? false
                                  ? {...filters.pathProgress, progress}
                                  : ({...filters.pathProgress}
                                      ..remove(progress)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// What narrows the notes or the paths ([list]), while anything does, each
/// a chip that a tap takes off, so that the list shows it is narrowed.
class const MaterialFiltersInUse({
  required final FilteredList list,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.watch<MaterialFiltersCubit>();
    final filters = cubit.state;
    final notes = list == FilteredList.notes;
    final tagId = notes ? filters.noteTag : filters.pathTag;
    final progress = notes ? const <PathProgress>{} : filters.pathProgress;
    if (tagId == null && progress.isEmpty) {
      return const SizedBox.shrink();
    }
    Widget chip(IconData icon, String label, VoidCallback remove) => InputChip(
      avatar: Icon(icon, size: 18),
      label: CutText(label, maxLines: 1),
      selected: true,
      showCheckmark: false,
      onPressed: remove,
      onDeleted: remove,
      deleteIcon: const Icon(LucideIcons.x, size: 18),
      deleteButtonTooltipMessage: l10n.cardFilterOff,
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          if (tagId != null)
            chip(
              LucideIcons.tag,
              filters.tagging.byId(tagId)?.name ?? l10n.cardBrowserFilterTag,
              () =>
                  notes ? cubit.noteTagChosen(null) : cubit.pathTagChosen(null),
            ),
          for (final each in progress)
            chip(
              LucideIcons.chartNoAxesColumn,
              pathProgressName(l10n, each),
              () => cubit.pathProgressChosen({...progress}..remove(each)),
            ),
        ],
      ),
    );
  }
}

/// How far a path has come, as the filters name it.
String pathProgressName(AppLocalizations l10n, PathProgress progress) =>
    switch (progress) {
      PathProgress.notStarted => l10n.pathProgressNotStarted,
      PathProgress.underWay => l10n.pathProgressUnderWay,
      PathProgress.done => l10n.pathProgressDone,
    };
