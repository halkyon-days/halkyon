import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Asks which studyset something is for, under [title], a tap picking
/// it: every one not archived, as the move sheet shows them (the
/// developer's list of 17 Dec 2026), the top level first, each opening to
/// what is inside; a search above lists what matches at any depth, flat,
/// each with the studysets it is in as a small line above it.
Future<String?> pickStudyset(
  BuildContext context, {
  required String title,
}) async {
  final all = await PersonDependencies.of(context).studysets.all();
  if (!context.mounted) {
    return null;
  }
  return await showAdaptiveSheet<String>(
    context,
    builder: (context) => _StudysetPicker(all: all, title: title),
  );
}

class const _StudysetPicker({
  required final List<Studyset> all,
  required final String title,
}) extends StatefulWidget {
  @override
  State<_StudysetPicker> createState() => _StudysetPickerState();
}

class _StudysetPickerState() extends State<_StudysetPicker> {
  final _search = TextEditingController();

  /// The studysets whose children show.
  final _open = <String>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Studyset> _childrenOf(String id) => [
    for (final child in childrenOf(id, widget.all))
      if (!child.isArchived && !child.isLocked) child,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roots = [
      for (final root in topLevel(widget.all))
        if (!root.isArchived && !root.isLocked) root,
    ];
    final query = _search.text.trim().toLowerCase();
    return SheetScaffold(
      title: widget.title,
      body: roots.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.booksNoStudysets, textAlign: TextAlign.center),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListSearchBar(
                    controller: _search,
                    hintText: l10n.studysetPickerSearch,
                    compact: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (query.isEmpty)
                  for (final root in roots) ..._branch(root, 0)
                else
                  ..._found(roots, query),
              ],
            ),
    );
  }

  /// What matches [query] at any depth, those whose title starts with it
  /// first, each with the studysets it is in above it.
  List<Widget> _found(List<Studyset> roots, String query) {
    final l10n = AppLocalizations.of(context);
    final found = <(Studyset, List<String>, int)>[];
    void look(Studyset studyset, List<String> within) {
      final titles = [
        studyset.content.title.toLowerCase(),
        ?studyset.content.secondaryTitle?.toLowerCase(),
      ];
      if (titles.any((each) => each.contains(query))) {
        found.add((
          studyset,
          within,
          titles.first.startsWith(query) ? 0 : 1,
        ));
      }
      for (final child in _childrenOf(studyset.id)) {
        look(child, [...within, studyset.content.title]);
      }
    }

    for (final root in roots) {
      look(root, const []);
    }
    if (found.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.studysetPickerNoMatches,
            textAlign: TextAlign.center,
          ),
        ),
      ];
    }
    // Stable: tree order within each rank.
    final ranked = [
      for (final rank in [0, 1])
        for (final each in found)
          if (each.$3 == rank) each,
    ];
    return [
      for (final (studyset, within, _) in ranked)
        _Row(
          studyset: studyset,
          depth: 0,
          within: within.isEmpty ? null : within.join(' › '),
          onTap: () => Navigator.of(context).pop(studyset.id),
        ),
    ];
  }

  /// [studyset]'s row and, while it is open, its children's, indented by
  /// [depth].
  List<Widget> _branch(Studyset studyset, int depth) {
    final l10n = AppLocalizations.of(context);
    final children = _childrenOf(studyset.id);
    final open = _open.contains(studyset.id);
    return [
      _Row(
        studyset: studyset,
        depth: depth,
        onTap: () => Navigator.of(context).pop(studyset.id),
        trailing: children.isEmpty
            ? null
            : IconButton(
                icon: Icon(
                  open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                ),
                tooltip: open
                    ? l10n.studysetMoveHideInside
                    : l10n.studysetMoveShowInside,
                onPressed: () => setState(
                  () =>
                      open ? _open.remove(studyset.id) : _open.add(studyset.id),
                ),
              ),
      ),
      if (open)
        for (final child in children) ..._branch(child, depth + 1),
    ];
  }
}

/// A studyset to pick, indented by [depth]: a folder and its title, the
/// studysets it is in ([within]) small above it in a search's list, and
/// [trailing] opening what is inside, or room keeping the rows aligned.
class const _Row({
  required final Studyset studyset,
  required final int depth,
  required final VoidCallback onTap,
  final String? within,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final within = this.within;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(8.0 + depth * 20, 4, 4, 4),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                LucideIcons.folder,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (within != null)
                      CutText(
                        within,
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    CutText(
                      studyset.content.title,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
            trailing ?? const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }
}
