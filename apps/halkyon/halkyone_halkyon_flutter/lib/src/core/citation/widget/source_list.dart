import 'dart:async';
import 'dart:math';

import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_view.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [sources] in a sheet titled [title], [intro] above them. With
/// [onChanged] the person can change them: the sheet opens for that when
/// there are none yet, and otherwise by its edit button, and it reports every
/// change as it happens.
Future<void> showSourcesSheet(
  BuildContext context, {
  required String title,
  required List<Source> sources,
  String? intro,
  ValueChanged<List<Source>>? onChanged,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => _SourcesSheet(
    title: title,
    intro: intro,
    sources: sources,
    onChanged: onChanged,
  ),
);

class const _SourcesSheet({
  required final String title,
  required final String? intro,
  required final List<Source> sources,
  required final ValueChanged<List<Source>>? onChanged,
}) extends StatefulWidget {
  @override
  State<_SourcesSheet> createState() => _SourcesSheetState();
}

class _SourcesSheetState() extends State<_SourcesSheet> {
  late var _sources = widget.sources;
  late var _editing = widget.onChanged != null && widget.sources.isEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onChanged = widget.onChanged;
    final intro = widget.intro;
    return SheetScaffold(
      title: widget.title,
      // Removing offers an Undo, which has to show on the sheet.
      hasSnackBars: onChanged != null,
      action: onChanged == null
          ? null
          : IconButton(
              tooltip: _editing ? l10n.sourcesEditDone : l10n.sourcesEdit,
              isSelected: _editing,
              icon: const Icon(LucideIcons.pencil),
              selectedIcon: const Icon(LucideIcons.check),
              onPressed: () => setState(() => _editing = !_editing),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (intro != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                intro,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 16),
          SourceList(
            sources: _sources,
            onChanged: onChanged == null || !_editing
                ? null
                : (sources) {
                    setState(() => _sources = sources);
                    onChanged(sources);
                  },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// [sources] as cards, in the order of a reference list: alphabetical, as
/// each style lists them, whatever order they were added in. With
/// [onChanged], while [editing], each can be changed and removed (with an
/// Undo), and sources added unless what is around it does ([adds]).
class const SourceList({
  /// The sources, in the order they were added.
  required final List<Source> sources,

  /// Takes the sources changed; null where they can't be.
  final ValueChanged<List<Source>>? onChanged,

  /// Whether they are being changed, where they can be.
  final bool editing = true,

  /// Whether it has the button adding one.
  final bool adds = true,

  /// Whether the sources come in as a wave as it first shows.
  final bool entrance = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<SourceList> createState() => _SourceListState();
}

class _SourceListState() extends State<SourceList> {
  /// The sources as they are now, also while a change is on its way to
  /// [SourceList.sources]: an Undo puts a source back among these.
  late var _sources = widget.sources;

  @override
  void didUpdateWidget(SourceList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.sources, oldWidget.sources)) {
      _sources = widget.sources;
    }
  }

  void _change(List<Source> sources) {
    setState(() => _sources = sources);
    widget.onChanged?.call(sources);
  }

  Future<void> _add() async {
    if (await showSourceSheet(context) case final source? when mounted) {
      _change([..._sources, source]);
    }
  }

  Future<void> _edit(Source source) async {
    if (await showSourceSheet(context, source: source) case final edited?
        when mounted) {
      final at = _sources.indexOf(source);
      if (at >= 0) {
        _change([..._sources]..[at] = edited);
      }
    }
  }

  void _remove(Source source) {
    final at = _sources.indexOf(source);
    if (at < 0) {
      return;
    }
    _change([..._sources]..removeAt(at));
    showUndoSnackBar(
      context,
      message: AppLocalizations.of(context).sourceRemoved,
      onUndo: () {
        if (mounted && widget.onChanged != null) {
          _change([..._sources]..insert(min(at, _sources.length), source));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = citationStyleOf(context);
    final editable = widget.onChanged != null && widget.editing;
    String sortKey(Source source) => switch (formatCitation(source, style)) {
      [] => source.raw,
      final runs => runs.map((run) => run.text).join(),
    }.toLowerCase();
    final sorted = [..._sources]
      ..sort((a, b) => sortKey(a).compareTo(sortKey(b)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sorted.isEmpty)
          Text(
            l10n.sourcesNone,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        for (final (index, source) in sorted.indexed)
          _Entering(
            entrance: widget.entrance,
            index: index,
            child: Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    editable ? 4 : 16,
                    editable ? 4 : 16,
                    editable ? 4 : 16,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: editable ? 12 : 0,
                          ),
                          child: SourceView(source: source),
                        ),
                      ),
                      if (editable) ...[
                        IconButton(
                          tooltip: l10n.sourceEdit,
                          icon: const Icon(LucideIcons.pencil, size: 20),
                          onPressed: () => _edit(source),
                        ),
                        IconButton(
                          tooltip: l10n.sourceRemove,
                          icon: const Icon(LucideIcons.x, size: 20),
                          onPressed: () => _remove(source),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (editable && widget.adds)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FilledButton.tonalIcon(
                icon: const Icon(LucideIcons.plus),
                label: Text(l10n.sourceAdd),
                onPressed: () => unawaited(_add()),
              ),
            ),
          ),
      ],
    );
  }
}

/// [child], as row [index] of a wave coming in where [entrance] says,
/// keyed by its place; else as it is.
class const _Entering({
  required final bool entrance,
  required final int index,
  required final Widget child,
}) extends StatelessWidget {
  /// How many come in one after another; those after, with the last.
  static const _wave = 12;

  @override
  Widget build(BuildContext context) => entrance
      ? StaggeredEntrance(index: min(index, _wave), child: child)
      : child;
}
