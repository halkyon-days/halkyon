import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_browser_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_browser_sheets.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_filters_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_text_import_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/made_by_assistant_mark.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/vocabulary_senses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/hint_readings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/dictionary_corrections.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/hint_readings_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_readings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_move_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/manage_tags_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Card;

/// The card browser of [studyset]: its cards, with [subtree] also those of
/// every studyset inside it, as a grid or one at a time beside a list (as
/// last left on this device), searched, filtered and sorted; and chosen,
/// to be moved, tagged, untagged, started afresh or deleted together.
/// Tapping a card opens it.
class const CardBrowserScreen({
  required final Studyset studyset,

  /// All the person's studysets, for those inside it and where to move to.
  required final List<Studyset> all,
  final bool subtree = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    return BlocProvider(
      create: (context) => CardBrowserBloc(
        person.cards,
        person.tags,
        person.reviews,
        person.cardDeletions,
        subtree ? subtreeOf(studyset.id, all) : [studyset.id],
      )..add(const CardBrowserEventStarted()),
      child: _Browser(studyset: studyset, all: all, subtree: subtree),
    );
  }
}

class const _Browser({
  required final Studyset studyset,
  required final List<Studyset> all,
  required final bool subtree,
}) extends StatefulWidget {
  @override
  State<_Browser> createState() => _BrowserState();
}

class _BrowserState() extends State<_Browser> {
  final _query = TextEditingController();
  Timer? _debounce;

  /// The card shown in the detail view, by id: it stays as cards come and
  /// go; the first while none is.
  String? _current;

  @override
  void initState() {
    super.initState();
    // Manual order means nothing across studysets: the newest first there.
    if (widget.subtree) {
      context.read<CardBrowserBloc>().add(
        const CardBrowserEventSortChanged(CardBrowserSort.newest),
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  CardBrowserBloc get _bloc => context.read<CardBrowserBloc>();

  void _search(String query) {
    _debounce?.cancel();
    // Emptied, everything shows at once.
    if (query.isEmpty) {
      _bloc.add(const CardBrowserEventQueryChanged(''));
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        _bloc.add(CardBrowserEventQueryChanged(query));
      }
    });
  }

  void _clearFilters() {
    _debounce?.cancel();
    _query.clear();
    _bloc.add(const CardBrowserEventFiltersCleared());
  }

  bool _detailed(DeviceSettings settings) =>
      settings.detailedBrowsers.contains(widget.studyset.id);

  void _setDetailed(bool detailed) => context.read<DeviceSettingsBloc>().add(
    DeviceSettingsEventBrowserViewChosen(
      widget.studyset.id,
      detailed: detailed,
    ),
  );

  void _open(BrowsedCard card) =>
      context.push(RoutePaths.card(card.studysetId, card.card.id));

  CardFilterChoice _choiceOf(CardBrowserFilter filter) =>
      (kind: filter.kind, tagId: filter.tagId, states: filter.states);

  void _filter(CardFilterChoice chosen) => _bloc.add(
    CardBrowserEventFilterChanged(
      kind: chosen.kind,
      tagId: chosen.tagId,
      states: chosen.states,
    ),
  );

  /// Asks whether to make [title], where private cards are to go, private
  /// first.
  Future<bool> _makePrivateFirst(String title) async {
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(LucideIcons.lock),
            title: Text(l10n.cardMovePrivateTitle(title)),
            content: Text(l10n.cardMovePrivateBody(title)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.cardMovePrivateAction),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _move(CardBrowserState state) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final person = PersonDependencies.of(context);
    final count = state.selected.length;
    final destination = await showCardMoveSheet(
      context,
      count: count,
      from: widget.studyset,
      all: widget.all,
    );
    if (destination == null || !mounted) {
      return;
    }
    final target = switch (destination) {
      (into: final into?, parentId: _) => await person.studysets.create(into),
      (into: null, parentId: final parentId?) => parentId,
      _ => null,
    };
    if (target == null || !mounted) {
      return;
    }
    final title = switch (destination.into) {
      final into? => into.title,
      null =>
        widget.all
                .where((each) => each.id == target)
                .firstOrNull
                ?.content
                .title ??
            '',
    };
    // Private cards never move into a readable studyset (the reading of 22
    // Oct): the person is asked to make it private first.
    final into = (await person.studysets.all())
        .where((each) => each.id == target)
        .firstOrNull;
    if (widget.studyset.isPrivate && into != null && !into.isPrivate) {
      if (!mounted || !await _makePrivateFirst(title)) {
        return;
      }
      await person.studysets.setPrivate(target, private: true);
    }
    if (!mounted) {
      return;
    }
    _bloc.add(CardBrowserEventMoved(target));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.cardBrowserMoved(count, title))),
      );
  }

  /// Asks which tags the chosen cards should have, and gives and takes
  /// them (the developer's feedback of 18 Dec 2026).
  Future<void> _editTags(CardBrowserState state) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final chosen = [
      for (final each in state.cards)
        if (state.selected.contains(each.card.id)) each,
    ];
    final count = chosen.length;
    final times = <String, int>{};
    for (final each in chosen) {
      for (final tag in {for (final tag in each.tags) tag.id}) {
        times[tag] = (times[tag] ?? 0) + 1;
      }
    }
    final edit = await showEditTagsSheet(
      context,
      within: widget.studyset.id,
      count: count,
      onAll: {
        for (final MapEntry(:key, :value) in times.entries)
          if (value == count) key,
      },
      onSome: {
        for (final MapEntry(:key, :value) in times.entries)
          if (value < count) key,
      },
    );
    if (edit == null || !mounted) {
      return;
    }
    if (edit.add.isNotEmpty) {
      _bloc.add(CardBrowserEventTagsAdded(edit.add));
    }
    if (edit.remove.isNotEmpty) {
      _bloc.add(CardBrowserEventTagsRemoved(edit.remove));
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.cardBrowserTagsEdited(count))),
      );
  }

  Future<void> _resetProgress(CardBrowserState state) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final count = state.selected.length;
    if (!await confirmDestructiveAction(
          context,
          title: l10n.cardBrowserResetTitle(count),
          message: l10n.cardBrowserResetMessage,
          confirmLabel: l10n.cardBrowserResetConfirm,
        ) ||
        !mounted) {
      return;
    }
    _bloc.add(const CardBrowserEventProgressReset());
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.cardBrowserReset(count))));
  }

  /// Deletes the chosen cards at once, without asking: Undo brings them
  /// back for a moment (the person's card deletions wait that long).
  void _delete(CardBrowserState state) {
    final l10n = AppLocalizations.of(context);
    final deletions = PersonDependencies.of(context).cardDeletions;
    final ids = {...state.selected}..forEach(deletions.delete);
    _bloc.add(const CardBrowserEventAllDeselected());
    showUndoSnackBar(
      context,
      message: l10n.cardBrowserDeleted(ids.length),
      onUndo: () => ids.forEach(deletions.undo),
    );
  }

  Future<void> _import() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final count = await importCardsFromText(
      context,
      studysetId: widget.studyset.id,
    );
    if (count != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.cardTextImported(count))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = widget.studyset.content.title;
    final base = title.isEmpty
        ? l10n.cardBrowserTitle
        : l10n.cardBrowserTitleWithName(title);
    final detailed = context.select<DeviceSettingsBloc, bool>(
      (bloc) => _detailed(bloc.state),
    );
    final expanded = context.windowSize.isAtLeastExpanded;
    final compact = context.windowSize == WindowSize.compact;
    final allTags = context.select<CardBrowserBloc, List<Tag>>(
      (bloc) => {
        for (final each in bloc.state.cards) ...each.tags,
      }.toList(),
    );
    void study() => context.push(RoutePaths.study(widget.studyset.id));
    void write() => context.push(RoutePaths.newCard(widget.studyset.id));
    // A Viewer adds, moves and deletes nothing (Halkyon's ADR 0044, D35).
    final viewOnly = StudysetAccess.of(context).viewOnly;
    // Readings over the hints of the cards shown, in Japanese or Chinese
    // (the developer's, 27 Nov 2026: out of the studyset's menu).
    final readings =
        !viewOnly &&
        HintReadingsLanguage.of(ContentLanguages.of(context)) != null;
    // Cards moved show where they go at once; a move that fails puts them
    // back, and says so in place of the message that they moved.
    return BlocListener<CardBrowserBloc, CardBrowserState>(
      listenWhen: (before, now) => now.moveFailures > before.moveFailures,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.cardBrowserMoveFailed))),
      child: BlocBuilder<CardBrowserBloc, CardBrowserState>(
        builder: (context, state) {
          final body = switch (state) {
            CardBrowserState(failed: true, loaded: false) => _Failure(
              onRetry: () => _bloc.add(const CardBrowserEventStarted()),
            ),
            CardBrowserState(loaded: false) => const Center(
              child: AppLoadingIndicator(),
            ),
            CardBrowserState(cards: []) => _Empty(
              onCreate: viewOnly
                  ? null
                  : () => context.push(RoutePaths.newCard(widget.studyset.id)),
            ),
            _ => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Toolbar(
                  detailed: detailed && !state.selecting,
                  // Choosing cards is the grid's: the view comes back after.
                  onDetailed: state.selecting ? null : _setDetailed,
                  sort: state.sort,
                  manualSort: !widget.subtree,
                  onSort: (sort) =>
                      _bloc.add(CardBrowserEventSortChanged(sort)),
                  selecting: state.selecting,
                  onSelect: () =>
                      _bloc.add(const CardBrowserEventSelectingToggled()),
                  narrowing: narrowingCount(_choiceOf(state.filter)),
                  onFilter: () => showCardFiltersSheet(
                    context,
                    chosen: _choiceOf(state.filter),
                    tags: allTags,
                    onChanged: _filter,
                  ),
                ),
                // What narrows them goes while reading onwards, back on
                // scrolling up (the developer's, 27 Nov 2026).
                Expanded(
                  child: ScrollHidingHeader(
                    header: narrowingCount(_choiceOf(state.filter)) == 0
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: CardFiltersInUse(
                              chosen: _choiceOf(state.filter),
                              tags: allTags,
                              onChanged: _filter,
                            ),
                          ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.selecting)
                          _SelectionControls(
                            state: state,
                            actions: expanded ? _actions(state) : null,
                          ),
                        // Keyed: rows coming and going above don't make it anew.
                        DictionaryCorrections(
                          key: const ValueKey('corrections'),
                          cards: [for (final each in state.cards) each.card],
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: state.shown.isEmpty
                              ? _NoMatches(onClear: _clearFilters)
                              // Cards are chosen in the grid, where each shows whether
                              // it is chosen; the detail's tap opens a card.
                              : detailed && !state.selecting
                              ? CardDetailView(
                                  cards: state.shown,
                                  current: _current,
                                  onCurrent: (id) =>
                                      setState(() => _current = id),
                                  onOpen: _open,
                                )
                              : _Grid(
                                  state: state,
                                  onOpen: _open,
                                  onSelect: (id, {required range}) => _bloc.add(
                                    CardBrowserEventCardSelected(
                                      id,
                                      range: range,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          };
          return TopGradient(
            background: Theme.of(context).colorScheme.surface,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              // The search grows out of its button, Ctrl+K opening it too
              // (the developer's, 27 Nov and 17 Dec 2026), once there are
              // cards to search.
              appBar: SearchAppBar(
                backgroundColor: Colors.transparent,
                systemOverlayStyle: TopGradient.overlayStyle(context),
                searchable: state.loaded && state.cards.isNotEmpty,
                controller: _query,
                hintText: l10n.cardBrowserSearchHint,
                searchTooltip: l10n.cardBrowserSearch,
                onChanged: _search,
                // How many cards there are beside the name, as the material's
                // tabs say it; with the sub-studysets' cards, a line below
                // says so rather than a suffix lengthening the name.
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: CutText(base),
                        ),
                        if (context.select<CardBrowserBloc, int?>(
                              (bloc) => bloc.state.loaded
                                  ? bloc.state.cards.length
                                  : null,
                            )
                            case final count?) ...[
                          const SizedBox(width: 8),
                          CountBadge(count: count),
                        ],
                      ],
                    ),
                    if (widget.subtree)
                      CutText(
                        l10n.cardBrowserWithSubstudysets,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                // Study and Editor before the search, which opens over
                // them; on a phone they sit at the screen's foot (the
                // developer's feedback of 18 Dec 2026, as Vaia has them).
                leadingActions: [
                  if (!widget.subtree && !compact) ...[
                    FilledButton.icon(
                      onPressed: study,
                      icon: const Icon(LucideIcons.play, size: 18),
                      label: Text(l10n.cardBrowserStudy),
                    ),
                    const SizedBox(width: 8),
                    if (!viewOnly)
                      TextButton.icon(
                        onPressed: write,
                        icon: const Icon(LucideIcons.squarePen, size: 18),
                        label: Text(l10n.cardBrowserEditor),
                      ),
                  ],
                ],
                actions: [
                  if (!widget.subtree) ...[
                    PopupMenuButton<_Menu>(
                      icon: const Icon(LucideIcons.ellipsisVertical),
                      tooltip: l10n.cardBrowserMore,
                      onSelected: (item) => switch (item) {
                        _Menu.import => unawaited(_import()),
                        _Menu.tags => unawaited(
                          showManageTagsSheet(
                            context,
                            within: widget.studyset.id,
                          ),
                        ),
                        _Menu.readings => unawaited(
                          showHintReadingsSheet(
                            context,
                            widget.studyset,
                            only: {
                              for (final shown in state.shown) shown.card.id,
                            },
                          ),
                        ),
                      },
                      itemBuilder: (context) => [
                        if (!viewOnly)
                          PopupMenuItem(
                            value: _Menu.import,
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(LucideIcons.fileInput),
                              title: Text(l10n.cardBrowserImport),
                            ),
                          ),
                        PopupMenuItem(
                          value: _Menu.tags,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(LucideIcons.tags),
                            title: Text(l10n.tagPickerManage),
                          ),
                        ),
                        if (readings)
                          PopupMenuItem(
                            value: _Menu.readings,
                            enabled: state.shown.isNotEmpty,
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(LucideIcons.languages),
                              title: Text(l10n.hintReadingsMenu),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(width: 4),
                ],
              ),
              body: body,
              bottomNavigationBar: state.selecting && !expanded
                  ? _SelectionBar(actions: _actions(state))
                  : compact && !widget.subtree && state.loaded
                  ? _StudyBar(onStudy: study, onWrite: viewOnly ? null : write)
                  : null,
            ),
          );
        },
      ),
    );
  }

  _Actions _actions(CardBrowserState state) {
    final some = state.selected.isNotEmpty;
    // Tags and progress are the person's own; the cards a Viewer's to
    // view (Halkyon's ADR 0044, D35).
    final writes = some && !StudysetAccess.of(context).viewOnly;
    return (
      move: writes ? () => _move(state) : null,
      editTags: some ? () => _editTags(state) : null,
      reset: some ? () => _resetProgress(state) : null,
      delete: writes ? () => _delete(state) : null,
      done: () => _bloc.add(const CardBrowserEventSelectingToggled()),
    );
  }
}

enum _Menu() {
  import,
  tags,
  readings,
}

/// What can be done to the chosen cards; null where nothing is chosen.
typedef _Actions = ({
  VoidCallback? move,
  VoidCallback? editTags,
  VoidCallback? reset,
  VoidCallback? delete,
  VoidCallback done,
});

/// On a phone, at the screen's foot: Editor beside Study, as Vaia has them.
class const _StudyBar({
  required final VoidCallback onStudy,
  required final VoidCallback? onWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onWrite = this.onWrite;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              if (onWrite != null) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onWrite,
                    icon: const Icon(LucideIcons.squarePen, size: 18),
                    label: Text(l10n.cardBrowserEditor),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: onStudy,
                  icon: const Icon(LucideIcons.play, size: 18),
                  label: Text(l10n.cardBrowserStudy),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The row of the browser's controls: grid or detail, sort and choosing
/// cards, each tinted while it is at work; the search is the app bar's.
class const _Toolbar({
  required final bool detailed,

  /// Switches between grid and detail; off while cards are chosen.
  required final ValueChanged<bool>? onDetailed,
  required final CardBrowserSort sort,
  required final bool manualSort,
  required final ValueChanged<CardBrowserSort> onSort,
  required final bool selecting,
  required final VoidCallback onSelect,

  /// How many filters narrow the cards, and the sheet setting them.
  required final int narrowing,
  required final VoidCallback onFilter,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final wide = context.windowSize.isAtLeastMedium;
    Color? tint(bool on) => on ? primary : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              // On a phone the cards are a list, one a row, as Vaia's (the
              // developer's feedback of 18 Dec 2026); wider, a grid.
              ButtonSegment(
                value: false,
                icon: Icon(
                  wide ? LucideIcons.layoutGrid : LucideIcons.stretchHorizontal,
                  size: 18,
                ),
                tooltip: wide ? l10n.cardBrowserGrid : l10n.cardBrowserList,
              ),
              ButtonSegment(
                value: true,
                // The card beside the list on the wide screen, above the
                // strip of cards on a phone.
                icon: wide
                    ? const RotatedBox(
                        quarterTurns: 2,
                        child: Icon(LucideIcons.layoutPanelLeft, size: 18),
                      )
                    : const Icon(LucideIcons.layoutPanelTop, size: 18),
                tooltip: l10n.cardBrowserDetail,
              ),
            ],
            selected: {detailed},
            onSelectionChanged: switch (onDetailed) {
              final change? => (chosen) => change(chosen.single),
              null => null,
            },
          ),
          const Spacer(),
          // The filters behind one button, left of the sort (the
          // developer's feedback of 18 Dec 2026).
          CardFilterButton(narrowing: narrowing, onPressed: onFilter),
          PopupMenuButton<CardBrowserSort>(
            icon: const Icon(LucideIcons.arrowUpDown),
            tooltip: l10n.cardBrowserSort,
            initialValue: sort,
            onSelected: onSort,
            itemBuilder: (context) => [
              for (final each in CardBrowserSort.values)
                if (manualSort || each != CardBrowserSort.manual)
                  CheckedPopupMenuItem(
                    value: each,
                    checked: each == sort,
                    child: Text(_sortName(l10n, each)),
                  ),
            ],
          ),
          IconButton(
            icon: Icon(LucideIcons.listChecks, color: tint(selecting)),
            tooltip: l10n.cardBrowserSelect,
            onPressed: onSelect,
          ),
        ],
      ),
    );
  }
}

String _sortName(AppLocalizations l10n, CardBrowserSort sort) => switch (sort) {
  CardBrowserSort.manual => l10n.cardBrowserSortManual,
  CardBrowserSort.newest => l10n.cardBrowserSortNewest,
  CardBrowserSort.oldest => l10n.cardBrowserSortOldest,
  CardBrowserSort.alphabetical => l10n.cardBrowserSortAlphabetical,
  CardBrowserSort.due => l10n.cardBrowserSortDue,
};

/// The cards as a grid of tiles, each a card's two sides; while choosing,
/// with a box to tick.
class const _Grid({
  required final CardBrowserState state,
  required final ValueChanged<BrowsedCard> onOpen,
  required final void Function(String id, {required bool range}) onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cards = state.shown;
    final startOfToday = startOfLocalDay(clock.now());
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      // On a phone one a row, as a list.
      gridDelegate: context.windowSize == WindowSize.compact
          ? const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1,
              mainAxisExtent: 200,
              mainAxisSpacing: 12,
            )
          : const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 360,
              mainAxisExtent: 220,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
      itemCount: cards.length,
      findChildIndexCallback: (key) {
        if (key case ValueKey<String>(:final value)) {
          final index = cards.indexWhere((each) => each.card.id == value);
          return index < 0 ? null : index;
        }
        return null;
      },
      itemBuilder: (context, index) {
        final card = cards[index];
        final id = card.card.id;
        final preview = CardPreview(
          card: card.card,
          buried: card.card.isBuried(startOfToday),
          onTap: state.selecting
              ? () => onSelect(
                  id,
                  range: HardwareKeyboard.instance.isShiftPressed,
                )
              : () => onOpen(card),
          onLongPress: state.selecting ? () => onSelect(id, range: true) : null,
        );
        if (!state.selecting) {
          return KeyedSubtree(key: ValueKey(id), child: preview);
        }
        final selected = state.selected.contains(id);
        final colors = Theme.of(context).colorScheme;
        return Stack(
          key: ValueKey(id),
          children: [
            Positioned.fill(child: preview),
            if (selected)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.primary, width: 2),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  // The filled box Lucide lacks (AGENTS.md).
                  child: Icon(
                    selected ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 22,
                    color: selected ? colors.primary : colors.outline,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A card's two sides as a tile: its question, a line, its answer; a
/// buried card faded, saying so.
class const CardPreview({
  required final Card card,
  final VoidCallback? onTap,
  final VoidCallback? onLongPress,

  /// Whether the two sides take a half each, centred, as one card shows
  /// at a time; else they follow each other.
  final bool halves = false,
  final bool buried = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final content = card.content;
    final style = theme.textTheme.bodyMedium;
    final front = _Front(content: content, style: style, centred: halves);
    final back = _Back(content: content, style: style, centred: halves);
    final divider = Divider(height: 1, color: colors.outlineVariant);
    Widget body = halves
        ? Column(
            children: [
              Expanded(child: _Half(child: front)),
              divider,
              Expanded(child: _Half(child: back)),
            ],
          )
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                front,
                const SizedBox(height: 12),
                divider,
                const SizedBox(height: 12),
                back,
              ],
            ),
          );
    if (buried) {
      body = Stack(
        children: [
          Opacity(opacity: 0.5, child: body),
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.eyeOff,
                    size: 13,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.cardBrowserBuried,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (card.madeByAssistant) {
      body = Stack(
        children: [
          body,
          const PositionedDirectional(
            top: 8,
            end: 8,
            child: MadeByAssistantMark(),
          ),
        ],
      );
    }
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: body,
        ),
      ),
    );
  }
}

/// One side of a card shown on its own half, scrolling there and centred.
class const _Half({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - 32).clamp(0, double.infinity),
        ),
        child: Center(child: child),
      ),
    ),
  );
}

/// A card's question: a word with its reading over it, a character large,
/// else its front.
class const _Front({
  required final CardContent content,
  required final TextStyle? style,
  required final bool centred,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (content.type == CardType.character) {
      return Align(
        alignment: centred
            ? Alignment.center
            : AlignmentDirectional.centerStart,
        child: Text(
          content.front.plainText.trim(),
          style: theme.textTheme.headlineMedium,
        ),
      );
    }
    if (content.type == CardType.vocabulary) {
      final word = content.front.plainText.trim();
      final reading = content.reading.trim();
      final big = theme.textTheme.titleLarge ?? const TextStyle();
      return Align(
        alignment: centred
            ? Alignment.center
            : AlignmentDirectional.centerStart,
        child: reading.isEmpty || reading == word
            ? Text(word, style: big)
            : RubyText(
                base: TextSpan(text: word),
                reading: reading,
                style: big,
              ),
      );
    }
    return HalkyonContentView(
      content: content.front,
      textStyle: style,
      textAlign: centred ? TextAlign.center : null,
    );
  }
}

/// A card's answer as its type has it: a word's meanings, a character's
/// meanings and readings, a choice's answers lettered (the right ones
/// marked), a sorting's targets with their items, else its back.
class const _Back({
  required final CardContent content,
  required final TextStyle? style,
  required final bool centred,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    switch (content.type) {
      case CardType.vocabulary when content.senses.isNotEmpty:
        // Each sense with its grammar notes, as an answer shows them.
        return VocabularySensesView(
          senses: content.senses,
          style: style,
          centred: centred,
        );
      case CardType.vocabulary:
        final meanings = content.meanings;
        return Text(
          [
            for (final (i, meaning) in meanings.indexed)
              if (meanings.length > 1) '${i + 1}. $meaning' else meaning,
          ].join('\n'),
          style: style,
          textAlign: centred ? TextAlign.center : null,
        );
      case CardType.character:
        final l10n = AppLocalizations.of(context);
        final language = ContentLanguages.of(context).front;
        final names = characterReadingNames(l10n, language);
        return Text(
          [
            content.meanings.where((each) => each.trim().isNotEmpty).join('; '),
            if (content.onReadings.isNotEmpty)
              '${names.on}: ${joinReadings(content.onReadings, language)}',
            if (content.kunReadings.isNotEmpty)
              [
                '${names.kun ?? l10n.characterKun}:',
                joinReadings(content.kunReadings, language),
              ].join(' '),
          ].where((line) => line.isNotEmpty).join('\n'),
          style: style,
          textAlign: centred ? TextAlign.center : null,
        );
      case CardType.multipleChoice:
        final success = theme.extras.success;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            for (final (i, answer) in content.answers.indexed)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: answer.correct ? success.withValues(alpha: 0.1) : null,
                  border: Border.all(
                    color: answer.correct ? success : colors.outlineVariant,
                    width: answer.correct ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      String.fromCharCode(0x41 + i),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: answer.correct
                            ? success
                            : colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        answer.content.plainText.trim(),
                        style: small?.copyWith(
                          color: answer.correct
                              ? null
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (answer.correct)
                      Icon(LucideIcons.check, size: 16, color: success),
                  ],
                ),
              ),
          ],
        );
      case CardType.matching:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, target) in content.matching.targets.indexed) ...[
              Text(target, style: style?.copyWith(fontWeight: FontWeight.w600)),
              for (final item in content.matching.items)
                if (item.target == i)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 2),
                    child: Text(
                      '• ${item.text}',
                      style: small?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
            ],
          ],
        );
      case CardType.frontBack:
        return HalkyonContentView(
          content: content.back,
          textStyle: style,
          textAlign: centred ? TextAlign.center : null,
        );
    }
  }
}

/// One card at a time: beside the list of them on the wide screen, with
/// the previous and the next; on a phone above a strip of them, swiped
/// through. A walk through cards ([above], [tile], [preview]) marks each
/// as it pleases: what shows above the card shown, and each tile and the
/// card itself wrapped (Halkyon's ADR 0065, D17: a suggestion's cards).
class const CardDetailView({
  required final List<BrowsedCard> cards,
  required final String? current,
  required final ValueChanged<String> onCurrent,
  required final ValueChanged<BrowsedCard> onOpen,
  final Widget Function(BrowsedCard card)? above,
  final Widget Function(BrowsedCard card, Widget tile)? tile,
  final Widget Function(BrowsedCard card, Widget preview)? preview,
  super.key,
}) extends StatelessWidget {
  Widget _tile(BrowsedCard card, Widget built) =>
      tile == null ? built : tile!(card, built);

  Widget _preview(BrowsedCard card, Widget built) =>
      preview == null ? built : preview!(card, built);

  @override
  Widget build(BuildContext context) {
    final index = switch (cards.indexWhere((each) => each.card.id == current)) {
      < 0 => 0,
      final found => found,
    };
    if (!context.windowSize.isAtLeastMedium) {
      return _Carousel(
        cards: cards,
        index: index,
        onCurrent: onCurrent,
        onOpen: onOpen,
        above: above,
        tile: _tile,
        preview: _preview,
      );
    }
    final l10n = AppLocalizations.of(context);
    final card = cards[index];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 280,
          // Tab goes through one column, then the other.
          child: FocusTraversalGroup(
            child: _DetailList(
              cards: cards,
              index: index,
              onCurrent: onCurrent,
              tile: _tile,
            ),
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          child: FocusTraversalGroup(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (above case final above?)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: above(card),
                    ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: _preview(
                          card,
                          CardPreview(
                            key: ValueKey(card.card.id),
                            card: card.card,
                            halves: true,
                            onTap: () => onOpen(card),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        icon: const Icon(LucideIcons.chevronLeft),
                        tooltip: l10n.cardBrowserPrevious,
                        onPressed: index > 0
                            ? () => onCurrent(cards[index - 1].card.id)
                            : null,
                      ),
                      const SizedBox(width: 16),
                      IconButton.filledTonal(
                        icon: const Icon(LucideIcons.chevronRight),
                        tooltip: l10n.cardBrowserNext,
                        onPressed: index < cards.length - 1
                            ? () => onCurrent(cards[index + 1].card.id)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The list beside the card on the wide screen, following it: the card
/// shown, by the next or the one before, is scrolled into view.
class const _DetailList({
  required final List<BrowsedCard> cards,
  required final int index,
  required final ValueChanged<String> onCurrent,
  required final Widget Function(BrowsedCard card, Widget tile) tile,
}) extends StatefulWidget {
  @override
  State<_DetailList> createState() => _DetailListState();
}

class _DetailListState() extends State<_DetailList> {
  final _scroll = ScrollController();

  /// The tile of the card shown.
  final _shown = GlobalKey();

  static const _duration = Duration(milliseconds: 200);

  @override
  void didUpdateWidget(_DetailList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      final down = widget.index > oldWidget.index;
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(down: down));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Brings the card shown into view, at the list's end when going [down],
  /// else at its start; where its tile isn't built, being far from what
  /// shows, first near it by the tiles' average height.
  void _follow({required bool down}) {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    if (_shown.currentContext case final tile?) {
      Scrollable.ensureVisible(
        tile,
        duration: _duration,
        curve: Curves.easeOut,
        alignmentPolicy: down
            ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
      return;
    }
    final position = _scroll.position;
    final perTile =
        (position.maxScrollExtent + position.viewportDimension) /
        widget.cards.length;
    _scroll.jumpTo(
      (widget.index * perTile - position.viewportDimension / 2).clamp(
        0,
        position.maxScrollExtent,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_shown.currentContext case final tile? when mounted) {
        Scrollable.ensureVisible(tile, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListView.separated(
    controller: _scroll,
    padding: const EdgeInsets.all(12),
    itemCount: widget.cards.length,
    separatorBuilder: (context, _) => const SizedBox(height: 8),
    itemBuilder: (context, i) => KeyedSubtree(
      key: i == widget.index ? _shown : null,
      child: widget.tile(
        widget.cards[i],
        _StackTile(
          card: widget.cards[i].card,
          selected: i == widget.index,
          onTap: () => widget.onCurrent(widget.cards[i].card.id),
        ),
      ),
    ),
  );
}

/// On a phone: the card, swiped to the next or the one before, above a
/// strip of all of them, the current one centred.
class const _Carousel({
  required final List<BrowsedCard> cards,
  required final int index,
  required final ValueChanged<String> onCurrent,
  required final ValueChanged<BrowsedCard> onOpen,
  required final Widget Function(BrowsedCard card)? above,
  required final Widget Function(BrowsedCard card, Widget tile) tile,
  required final Widget Function(BrowsedCard card, Widget preview) preview,
}) extends StatefulWidget {
  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState() extends State<_Carousel> {
  late final _pages = PageController(initialPage: widget.index);
  final _strip = ScrollController();

  static const _tileWidth = 140.0;

  @override
  void didUpdateWidget(_Carousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _follow(widget.index);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _strip.dispose();
    super.dispose();
  }

  /// Brings the card at [index] to the page and the strip's middle.
  void _follow(int index) {
    const duration = Duration(milliseconds: 200);
    if (_pages.hasClients && _pages.page?.round() != index) {
      _pages.animateToPage(index, duration: duration, curve: Curves.easeOut);
    }
    if (_strip.hasClients) {
      final position = _strip.position;
      final middle =
          12 +
          index * (_tileWidth + 8) -
          (position.viewportDimension - _tileWidth) / 2;
      _strip.animateTo(
        middle.clamp(0, position.maxScrollExtent),
        duration: duration,
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cards = widget.cards;
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pages,
            itemCount: cards.length,
            onPageChanged: (index) => widget.onCurrent(cards[index].card.id),
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.above case final above?) above(cards[index]),
                  Expanded(
                    child: widget.preview(
                      cards[index],
                      CardPreview(
                        card: cards[index].card,
                        halves: true,
                        onTap: () => widget.onOpen(cards[index]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Divider(height: 1, color: colors.outlineVariant),
        SafeArea(
          top: false,
          child: SizedBox(
            height: 112,
            child: ListView.separated(
              controller: _strip,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: cards.length,
              separatorBuilder: (context, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => SizedBox(
                width: _tileWidth,
                child: widget.tile(
                  cards[index],
                  _StackTile(
                    card: cards[index].card,
                    selected: index == widget.index,
                    onTap: () => widget.onCurrent(cards[index].card.id),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A card in a list of them: its front and its back, a line each, framed
/// in the primary colour while it is the one shown.
class const _StackTile({
  required final Card card,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final content = card.content;
    final back = switch (content.type) {
      CardType.vocabulary =>
        content.senses.isEmpty
            ? content.meanings.join('; ')
            : content.senses.first.glosses.join('; '),
      CardType.multipleChoice => [
        for (final answer in content.answers)
          if (answer.correct) answer.content.plainText.trim(),
      ].join('; '),
      CardType.matching => content.matching.targets.join(', '),
      CardType.character => content.answerPreview,
      CardType.frontBack => content.back.plainText.trim(),
    };
    Widget line(String text) => CutText(
      text.replaceAll('\n', ' '),
      maxLines: 1,
      style: theme.textTheme.bodyMedium,
    );
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line(content.front.plainText.trim()),
            const SizedBox(height: 8),
            Divider(height: 1, color: colors.outlineVariant),
            const SizedBox(height: 8),
            line(back),
          ],
        ),
      ),
    );
  }
}

/// While choosing cards: choose all or none, how many are chosen, and
/// from the expanded window on, what can be done to them ([actions]).
class const _SelectionControls({
  required final CardBrowserState state,
  final _Actions? actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = state.selected.length;
    final all = selected >= state.shown.length;
    final actions = this.actions;
    // Choosing, at the start; on a narrow phone, in a longer language, its
    // buttons shorten.
    final choosing = Row(
      children: [
        Flexible(
          child: TextButton(
            onPressed: all
                ? null
                : () => context.read<CardBrowserBloc>().add(
                    const CardBrowserEventAllSelected(),
                  ),
            child: CutText(
              l10n.cardBrowserSelectAll,
              maxLines: 1,
            ),
          ),
        ),
        Flexible(
          child: TextButton(
            onPressed: selected == 0
                ? null
                : () => context.read<CardBrowserBloc>().add(
                    const CardBrowserEventAllDeselected(),
                  ),
            child: CutText(
              l10n.cardBrowserDeselectAll,
              maxLines: 1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _CountPill(count: selected),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: actions == null
          ? choosing
          // As many actions as fit at the row's end, the rest folding into
          // ⋮ from the last (the developer's feedback of 18 Dec 2026).
          : CollapsingRow(
              leading: choosing,
              levels: [
                for (
                  var shown = _rowActions(l10n, actions).length;
                  shown >= 0;
                  shown--
                )
                  _ActionsLevel(actions: actions, shown: shown),
              ],
            ),
    );
  }
}

/// The chosen cards' actions, in the order they fold from the last: each
/// its icon, its name and what it does (null greyed).
List<(IconData, String, VoidCallback?)> _rowActions(
  AppLocalizations l10n,
  _Actions actions,
) => [
  (LucideIcons.folderInput, l10n.cardBrowserMove, actions.move),
  (LucideIcons.tags, l10n.cardBrowserEditTags, actions.editTags),
  (LucideIcons.trash2, l10n.cardBrowserDelete, actions.delete),
  (LucideIcons.rotateCcw, l10n.cardBrowserResetProgress, actions.reset),
];

/// The first [shown] of the chosen cards' actions as outlined buttons, the
/// others in ⋮, and Done, the only one filled.
class const _ActionsLevel({
  required final _Actions actions,
  required final int shown,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final all = _rowActions(l10n, actions);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (icon, label, onPressed) in all.take(shown)) ...[
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: Text(label),
          ),
        ],
        if (shown < all.length) ...[
          const SizedBox(width: 4),
          _MoreActions(entries: all.skip(shown).toList()),
        ],
        const SizedBox(width: 8),
        FilledButton(
          onPressed: actions.done,
          child: Text(l10n.cardBrowserDone),
        ),
      ],
    );
  }
}

/// The actions that don't fit the row ([entries]), in a ⋮ menu.
class const _MoreActions({
  required final List<(IconData, String, VoidCallback?)> entries,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final (icon, label, onPressed) in entries)
        MenuItemButton(
          leadingIcon: Icon(icon),
          onPressed: onPressed,
          child: Text(label),
        ),
    ],
    builder: (context, menu, _) => IconButton(
      icon: const Icon(LucideIcons.ellipsisVertical),
      tooltip: AppLocalizations.of(context).cardBrowserMoreActions,
      onPressed: entries.every((entry) => entry.$3 == null)
          ? null
          : () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}

/// How many cards are chosen, as a pill.
class const _CountPill({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        AppLocalizations.of(context).cardBrowserSelected(count),
        style: theme.textTheme.labelLarge?.copyWith(
          color: colors.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// Below the expanded window: what can be done to the chosen cards, at the
/// screen's foot.
class const _SelectionBar({required final _Actions actions})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: _BarButton(
                      icon: LucideIcons.folderInput,
                      label: l10n.cardBrowserMove,
                      onPressed: actions.move,
                    ),
                  ),
                  Expanded(
                    child: _BarButton(
                      icon: LucideIcons.tags,
                      label: l10n.cardBrowserEditTags,
                      onPressed: actions.editTags,
                    ),
                  ),
                  Expanded(
                    child: _BarButton(
                      icon: LucideIcons.trash2,
                      label: l10n.cardBrowserDelete,
                      onPressed: actions.delete,
                    ),
                  ),
                  _MoreActions(
                    entries: [
                      (
                        LucideIcons.rotateCcw,
                        l10n.cardBrowserResetProgress,
                        actions.reset,
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: actions.done,
                    child: Text(l10n.cardBrowserDone),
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

class const _BarButton({
  required final IconData icon,
  required final String label,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 8),
    ),
    onPressed: onPressed,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20),
        const SizedBox(height: 2),
        CutText(
          label,
          style: Theme.of(context).textTheme.labelMedium,
          maxLines: 1,
        ),
      ],
    ),
  );
}

/// A studyset without cards: none to browse, and a way to make some.
class const _Empty({required final VoidCallback? onCreate})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.cardBrowserEmptyTitle,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.cardBrowserEmptyHint,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (onCreate != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.cardBrowserCreate),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A search or filter that finds nothing, and a way to clear them.
class const _NoMatches({required final VoidCallback onClear})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.searchX,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text(l10n.cardBrowserNoMatches, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              l10n.cardBrowserNoMatchesHint,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onClear,
              icon: const Icon(LucideIcons.x, size: 18),
              label: Text(l10n.cardBrowserClearFilters),
            ),
          ],
        ),
      ),
    );
  }
}

/// The cards couldn't be read, and a way to try again.
class const _Failure({required final VoidCallback onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.circleAlert,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 8),
            Text(l10n.cardListFailed, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: Text(l10n.cardBrowserRetry),
            ),
          ],
        ),
      ),
    );
  }
}
