import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_draft_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_stack_tile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Writes a studyset's cards, many in one sitting: the stack of cards on
/// the left (new ones on top, then the stored ones), the card being written
/// on the right. A card is saved as the person leaves it (another card, the
/// pane, the screen, the app); the title says how saving stands. Cards that
/// couldn't be saved are kept on the device and there again next time (ADR
/// 0064); leaving asks first only where that fails too.
///
/// Opens on [initialCardId] when given; a studyset without cards opens on a
/// new one.
class const CardComposerScreen({
  /// The studyset's title, for the screen's.
  required final String studysetTitle,

  /// The card to open on.
  final String? initialCardId,
  super.key,
}) extends StatefulWidget {
  @override
  State<CardComposerScreen> createState() => _CardComposerScreenState();
}

/// How wide the stack is when extended and when collapsed.
const _stackWidth = 240.0;
const _collapsedStackWidth = 72.0;

class _CardComposerScreenState() extends State<CardComposerScreen> {
  String? _selected;

  /// The card just asked of the bloc (a new or duplicated one), until its
  /// state has it.
  String? _awaited;
  bool? _stackExpanded;
  var _focusFront = false;
  var _seeded = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialCardId;
    // The app going to the background leaves the card too.
    _lifecycle = AppLifecycleListener(onHide: _leaveSelected);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  CardComposerBloc get _bloc => context.read<CardComposerBloc>();

  void _leaveSelected() {
    if (_selected case final id?) {
      _bloc.add(CardComposerEventLeft(id));
    }
  }

  void _select(String id) {
    if (id == _selected) {
      return;
    }
    _leaveSelected();
    setState(() {
      _selected = id;
      _focusFront = false;
    });
  }

  void _addDraft() {
    _leaveSelected();
    final id = _bloc.newDraftId();
    _bloc.add(CardComposerEventDraftAdded(id, after: _selected));
    setState(() {
      _selected = id;
      _awaited = id;
      _focusFront = true;
    });
  }

  void _duplicate(CardDraft draft) {
    _leaveSelected();
    final id = _bloc.newDraftId();
    _bloc.add(CardComposerEventDuplicated(draft.id, id));
    setState(() {
      _selected = id;
      _awaited = id;
      _focusFront = true;
    });
  }

  Future<void> _delete(CardDraft draft) async {
    final l10n = AppLocalizations.of(context);
    // A new card with nothing in it has nothing to lose.
    final nothingToLose = draft.cardId == null && !draft.isDirty;
    if (!nothingToLose &&
        !await confirmDestructiveAction(
          context,
          title: l10n.composerDeleteTitle,
          message: draft.cardId == null
              ? l10n.composerDeleteDraftMessage
              : l10n.composerDeleteSavedMessage,
          confirmLabel: l10n.composerDelete,
        )) {
      return;
    }
    _bloc.add(CardComposerEventDeleted(draft.id));
    setState(() => _selected = null);
  }

  /// Leaves the screen once the card being written is saved, asking first
  /// when cards couldn't be.
  Future<void> _close() async {
    final navigator = Navigator.of(context);
    final leaving = _selected;
    _leaveSelected();
    // Saving the card left takes moments; wait for it, but not forever.
    bool settled(CardComposerState state) =>
        state.saving != CardComposerSaving.saving &&
        !(state.byId(leaving)?.canSave ?? false);
    // Listening starts at once, before the bloc handles the leaving, so no
    // state of the saving is missed.
    final state = settled(_bloc.state)
        ? _bloc.state
        : await _bloc.stream
              .firstWhere(settled)
              .timeout(
                const Duration(seconds: 5),
                onTimeout: () => _bloc.state,
              );
    if (!mounted) {
      return;
    }
    if (state.saving == CardComposerSaving.saving) {
      // Something holds the database (a first sync): the card is stored
      // once it lets go, if Halkyon is still open then.
      final l10n = AppLocalizations.of(context);
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.composerStillSavingTitle),
          content: Text(l10n.composerStillSavingMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.composerStillSavingLeave),
            ),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.composerStillSavingStay),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) {
        return;
      }
    }
    // What isn't saved is kept on the device (ADR 0064), unless it can't be.
    final unsaved = _bloc.state.unsaved;
    if (unsaved > 0 && !await _bloc.keepUnsaved()) {
      if (!mounted) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      if (!await confirmDestructiveAction(
        context,
        title: l10n.composerDiscardTitle(unsaved),
        message: l10n.composerDiscardMessage(unsaved),
        confirmLabel: l10n.composerDiscardConfirm,
      )) {
        return;
      }
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expanded = _stackExpanded ?? context.windowSize.isAtLeastMedium;
    return BlocConsumer<CardComposerBloc, CardComposerState>(
      listener: (context, state) {
        if (!state.loaded) {
          return;
        }
        // A studyset without cards opens on a new one, once.
        // A new card to start with where there are none, and for a
        // Viewer suggesting one (Halkyon's ADR 0044, D48), who has no
        // button to add one.
        if (!_seeded &&
            (state.items.isEmpty ||
                (widget.initialCardId == null &&
                    StudysetAccess.viewOnlyNow(context)))) {
          _seeded = true;
          _addDraft();
          return;
        }
        _seeded = true;
        // A card asked for isn't gone while it isn't there yet: leaving the
        // card before it changes the state first.
        if (_awaited case final id?) {
          if (state.byId(id) == null) {
            return;
          }
          _awaited = null;
        }
        // Nothing open, or the open card gone (deleted, here or elsewhere):
        // open the first.
        if (state.byId(_selected) == null && state.items.isNotEmpty) {
          setState(() {
            _selected = state.items.first.id;
            _focusFront = false;
          });
        }
      },
      builder: (context, state) {
        final selected = state.byId(_selected);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              unawaited(_close());
            }
          },
          child: TopGradient(
            background: Theme.of(context).colorScheme.surface,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                systemOverlayStyle: TopGradient.overlayStyle(context),
                leading: BackButton(onPressed: _close),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // By how it opened: to write new cards, or on a stored one
                    // (decided 2026-10-02); it holds both either way.
                    CutText(
                      switch ((widget.initialCardId, widget.studysetTitle)) {
                        (null, '') => l10n.composerTitle,
                        (null, final title) => l10n.composerTitleFor(title),
                        (_, '') => l10n.composerEditTitle,
                        (_, final title) => l10n.composerEditTitleFor(title),
                      },
                    ),
                    if (switch (state.saving) {
                          CardComposerSaving.idle => null,
                          CardComposerSaving.saving => l10n.composerSaving,
                          CardComposerSaving.failed => l10n.composerSaveFailed,
                          CardComposerSaving.saved => l10n.composerAllSaved,
                        }
                        case final status?)
                      Text(
                        status,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: expanded ? _stackWidth : _collapsedStackWidth,
                    child: _Stack(
                      state: state,
                      selected: _selected,
                      expanded: expanded,
                      // A Viewer adds none (Halkyon's ADR 0044, D35).
                      onAdd: StudysetAccess.of(context).viewOnly
                          ? null
                          : _addDraft,
                      onSelect: _select,
                      onToggle: () =>
                          setState(() => _stackExpanded = !expanded),
                    ),
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(
                    // The person leaving the pane leaves the card, which saves
                    // it; moving between its fields doesn't.
                    child: FocusTraversalGroup(
                      child: Focus(
                        skipTraversal: true,
                        onFocusChange: (focused) {
                          if (!focused) {
                            _leaveSelected();
                          }
                        },
                        child: selected == null
                            ? Center(child: Text(l10n.composerEmptyPane))
                            : CardDraftEditor(
                                key: ValueKey(selected.id),
                                draft: selected,
                                pins: state.pins,
                                tagging: state.tagging,
                                mapRegions: state.mapRegions,
                                focusFront: _focusFront,
                                onDuplicate: () => _duplicate(selected),
                                onDelete: () => _delete(selected),
                                onSuggest:
                                    fromRelease(selected.content.published)
                                    ? () => suggestToAuthor(
                                        context,
                                        studysetId: context
                                            .read<CardComposerBloc>()
                                            .studysetId,
                                        send: (feedback, body) =>
                                            feedback.suggestCard(
                                              selected.content.normalized,
                                              body: body,
                                              itemId: selected.cardId,
                                            ),
                                      )
                                    : null,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The stack: "New flashcard" on top, the cards below, and collapsing the
/// stack at the bottom.
class const _Stack({
  required final CardComposerState state,
  required final String? selected,
  required final bool expanded,

  /// Adds a new card; null for a Viewer, who adds none.
  required final VoidCallback? onAdd,
  required final ValueChanged<String> onSelect,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = state.items;
    return FocusTraversalGroup(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: expanded ? 12 : 8,
          vertical: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onAdd != null) ...[
              if (expanded)
                FilledButton.tonalIcon(
                  onPressed: onAdd,
                  icon: const Icon(LucideIcons.plus),
                  label: Text(l10n.composerNewFlashcard),
                )
              else
                Center(
                  child: IconButton.filledTonal(
                    tooltip: l10n.composerNewFlashcard,
                    onPressed: onAdd,
                    icon: const Icon(LucideIcons.plus),
                  ),
                ),
              const SizedBox(height: 16),
            ],
            Expanded(
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (context, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) => CardStackTile(
                  key: ValueKey(items[i].id),
                  draft: items[i],
                  position: i + 1,
                  selected: items[i].id == selected,
                  collapsed: !expanded,
                  onTap: () => onSelect(items[i].id),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: expanded ? Alignment.centerRight : Alignment.center,
              child: IconButton(
                tooltip: expanded
                    ? l10n.composerCollapseStack
                    : l10n.composerExpandStack,
                onPressed: onToggle,
                icon: Icon(
                  expanded ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
