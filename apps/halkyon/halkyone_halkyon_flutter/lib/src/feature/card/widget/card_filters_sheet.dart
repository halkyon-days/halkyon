import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/pill_switch.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The parts of the filters' sheet.
enum _Part() {
  type,
  tag,
  status,
}

/// Opens the filters of flashcards, the card browser's and the flashcards
/// tab's alike (the developer's feedback of 18 Dec 2026, in place of a chip
/// each): one sheet, its parts Type, Tag and Status in a switch as a
/// studyset's parts are, every change applying at once ([onChanged]), as
/// every list's filters do (ADR 0061). [tags] are those to narrow to: the
/// Tag part shows while there are any, or one is chosen.
Future<void> showCardFiltersSheet(
  BuildContext context, {
  required CardFilterChoice chosen,
  required List<Tag> tags,
  required ValueChanged<CardFilterChoice> onChanged,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) =>
      _FiltersSheet(chosen: chosen, tags: tags, onChanged: onChanged),
);

class const _FiltersSheet({
  required final CardFilterChoice chosen,
  required final List<Tag> tags,
  required final ValueChanged<CardFilterChoice> onChanged,
}) extends StatefulWidget {
  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState() extends State<_FiltersSheet> {
  late var _chosen = widget.chosen;
  var _part = _Part.type;

  void _set(CardFilterChoice chosen) {
    setState(() => _chosen = chosen);
    widget.onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tags = [...widget.tags]
      ..sort((a, b) => compareTagNames(a.name, b.name));
    final (:kind, :tagId, :states) = _chosen;
    final parts = [
      _Part.type,
      // A tag narrowed to that no card has any more still shows, so that
      // it can be taken off.
      if (tags.isNotEmpty || tagId != null) _Part.tag,
      _Part.status,
    ];
    final part = parts.contains(_part) ? _part : _Part.type;
    String partName(_Part part) {
      final name = switch (part) {
        _Part.type => l10n.cardBrowserFilterType,
        _Part.tag => l10n.cardBrowserFilterTag,
        _Part.status => l10n.cardBrowserFilterStatus,
      };
      final narrows = switch (part) {
        _Part.type => kind != null,
        _Part.tag => tagId != null,
        _Part.status => states.isNotEmpty,
      };
      // A dot after a part that narrows, as a badge would mark it.
      return narrows ? '$name •' : name;
    }

    return SheetScaffold(
      title: l10n.cardFilter,
      heightFactor: 0.7,
      footer: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: narrowingCount(_chosen) == 0
              ? null
              : () => _set(noCardFilterChoice),
          child: Text(l10n.cardFiltersClear),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PillSwitch<_Part>(
            values: parts,
            current: part,
            label: partName,
            onChosen: (part) => setState(() => _part = part),
          ),
          const SizedBox(height: 8),
          // Every part laid out, the one chosen shown: the sheet keeps the
          // tallest one's height, so that the switch above holds still as
          // they take turns (the developer's, 19 Dec 2026).
          IndexedStack(
            index: parts.indexOf(part),
            children: [
              for (final part in parts)
                switch (part) {
                  _Part.type => FilterChoices<CardBrowserKind>(
                    choices: [
                      for (final kind in [null, ...CardBrowserKind.values])
                        (kind, cardKindName(l10n, kind)),
                    ],
                    chosen: kind,
                    onChanged: (kind) =>
                        _set((kind: kind, tagId: tagId, states: states)),
                  ),
                  _Part.tag => FilterChoices<String>(
                    choices: [
                      (null, l10n.cardFilterAllTags),
                      // One narrowed to that the last card lost stays, to be
                      // taken off.
                      if (tagId != null && !tags.any((tag) => tag.id == tagId))
                        (tagId, l10n.cardBrowserFilterTag),
                      for (final tag in tags) (tag.id, tag.name),
                    ],
                    chosen: tagId,
                    onChanged: (tagId) =>
                        _set((kind: kind, tagId: tagId, states: states)),
                  ),
                  _Part.status => Column(
                    children: [
                      for (final status in CardStatus.values)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(cardStatusName(l10n, status)),
                          value: states.contains(status),
                          onChanged: (on) => _set((
                            kind: kind,
                            tagId: tagId,
                            states: on ?? false
                                ? {...states, status}
                                : ({...states}..remove(status)),
                          )),
                        ),
                    ],
                  ),
                },
            ],
          ),
        ],
      ),
    );
  }
}

/// One of [choices] to pick, [chosen] picked, as every list's filters offer
/// them.
class const FilterChoices<T extends Object>({
  required final List<(T? value, String label)> choices,
  required final T? chosen,
  required final ValueChanged<T?> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RadioGroup<int>(
    // The place of what is picked: a radio button's value may not be null.
    groupValue: choices.indexWhere((choice) => choice.$1 == chosen),
    onChanged: (index) {
      if (index != null) {
        onChanged(choices[index].$1);
      }
    },
    child: Column(
      children: [
        for (final (index, (_, label)) in choices.indexed)
          RadioListTile<int>(
            contentPadding: EdgeInsets.zero,
            value: index,
            title: CutText(label, maxLines: 2),
          ),
      ],
    ),
  );
}

/// The filter button of flashcards: a funnel with how many filters narrow
/// on it, opening the filters' sheet ([onPressed]).
class const CardFilterButton({
  required final int narrowing,
  required final VoidCallback onPressed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    isSelected: narrowing > 0,
    icon: const Icon(LucideIcons.listFilter),
    selectedIcon: Badge(
      label: Text('$narrowing'),
      child: Icon(
        LucideIcons.listFilter,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
    tooltip: AppLocalizations.of(context).cardFilter,
  );
}

/// What narrows the flashcards, while anything does, each a chip that a tap
/// takes off ([onChanged]), so that the list always shows that it is
/// narrowed. [tags] name the tag.
class const CardFiltersInUse({
  required final CardFilterChoice chosen,
  required final List<Tag> tags,
  required final ValueChanged<CardFilterChoice> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:kind, :tagId, :states) = chosen;
    if (narrowingCount(chosen) == 0) {
      return const SizedBox.shrink();
    }
    Widget chip(IconData icon, String label, CardFilterChoice without) {
      void remove() => onChanged(without);
      return InputChip(
        avatar: Icon(icon, size: 18),
        label: CutText(label, maxLines: 1),
        selected: true,
        showCheckmark: false,
        onPressed: remove,
        onDeleted: remove,
        deleteIcon: const Icon(LucideIcons.x, size: 18),
        deleteButtonTooltipMessage: l10n.cardFilterOff,
      );
    }

    final tag = tags.where((tag) => tag.id == tagId).firstOrNull;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          if (kind != null)
            chip(
              LucideIcons.layers,
              cardKindName(l10n, kind),
              (kind: null, tagId: tagId, states: states),
            ),
          if (tagId != null)
            chip(
              LucideIcons.tag,
              tag?.name ?? l10n.cardBrowserFilterTag,
              (kind: kind, tagId: null, states: states),
            ),
          for (final status in states)
            chip(
              LucideIcons.chartNoAxesColumn,
              cardStatusName(l10n, status),
              (kind: kind, tagId: tagId, states: {...states}..remove(status)),
            ),
        ],
      ),
    );
  }
}

/// A kind of card as the filters name it; null for all.
String cardKindName(AppLocalizations l10n, CardBrowserKind? kind) =>
    switch (kind) {
      null => l10n.cardBrowserTypeAll,
      CardBrowserKind.frontBack => l10n.cardBrowserTypeFrontBack,
      CardBrowserKind.multipleChoice => l10n.cardBrowserTypeMultipleChoice,
      CardBrowserKind.vocabulary => l10n.cardBrowserTypeVocabulary,
      CardBrowserKind.matching => l10n.cardBrowserTypeMatching,
      CardBrowserKind.map => l10n.cardBrowserTypeMap,
      CardBrowserKind.character => l10n.cardBrowserTypeCharacter,
    };

/// A card's state as the filters name it.
String cardStatusName(AppLocalizations l10n, CardStatus status) =>
    switch (status) {
      CardStatus.fresh => l10n.cardBrowserStatusNew,
      CardStatus.learning => l10n.cardBrowserStatusLearning,
      CardStatus.due => l10n.cardBrowserStatusDue,
      CardStatus.buried => l10n.cardBrowserStatusBuried,
      CardStatus.reported => l10n.cardBrowserStatusReported,
      CardStatus.withdrawn => l10n.cardBrowserStatusWithdrawn,
    };
