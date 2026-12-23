import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/tags_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/manage_tags_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What [showEditTagsSheet] ends with: the tags to give every chosen card,
/// and those to take from every one.
typedef TagEdit = ({Set<String> add, Set<String> remove});

/// Asks which tags [count] chosen cards should have, among those of the
/// studyset [within] (the developer's feedback of 18 Dec 2026, in place of adding
/// and removing apart): those all of them have ticked, those only some
/// have ([onSome]) with a dash, the rest not; a tap ticks a tag for all of
/// them, or takes a ticked one from all. Completes with what changed, or
/// with null when the sheet closes.
Future<TagEdit?> showEditTagsSheet(
  BuildContext context, {
  required String within,
  required int count,
  required Set<String> onAll,
  required Set<String> onSome,
}) => showAdaptiveSheet<TagEdit>(
  context,
  builder: (context) => BlocProvider(
    create: (context) => tagsBlocWithin(context, within),
    child: _EditTagsSheet(
      within: within,
      count: count,
      onAll: onAll,
      onSome: onSome,
    ),
  ),
);

class const _EditTagsSheet({
  required final String within,
  required final int count,
  required final Set<String> onAll,
  required final Set<String> onSome,
}) extends StatefulWidget {
  @override
  State<_EditTagsSheet> createState() => _EditTagsSheetState();
}

class _EditTagsSheetState() extends State<_EditTagsSheet> {
  /// Each tag changed by a tap: true for every card, false for none.
  final _chosen = <String, bool>{};

  bool? _stateOf(String id) =>
      _chosen[id] ??
      (widget.onAll.contains(id)
          ? true
          : widget.onSome.contains(id)
          ? null
          : false);

  void _toggle(String id) => setState(() {
    final on = _stateOf(id) != true;
    final was = widget.onAll.contains(id)
        ? true
        : widget.onSome.contains(id)
        ? null
        : false;
    if (on == was) {
      _chosen.remove(id);
    } else {
      _chosen[id] = on;
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget chips(List<Tag> tags) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: tags.isEmpty
          ? Text(
              l10n.cardBrowserNoTags,
              style: muted,
              textAlign: TextAlign.center,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.onSome.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(l10n.cardBrowserEditTagsSome, style: muted),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in [
                      ...tags,
                    ]..sort((a, b) => compareTagNames(a.name, b.name)))
                      SelectableTagChip(
                        tag: tag,
                        selected: _stateOf(tag.id) ?? false,
                        some: _stateOf(tag.id) == null,
                        onSelected: (_) => _toggle(tag.id),
                      ),
                  ],
                ),
              ],
            ),
    );
    return SheetScaffold(
      title: l10n.cardBrowserEditTagsTitle(widget.count),
      heightFactor: 0.7,
      footer: Row(
        children: [
          TextButton.icon(
            onPressed: () =>
                showManageTagsSheet(context, within: widget.within),
            icon: const Icon(LucideIcons.settings2, size: 16),
            label: Text(l10n.tagPickerManage),
          ),
          const Spacer(),
          FilledButton(
            onPressed: _chosen.isEmpty
                ? null
                : () => Navigator.of(context).pop((
                    add: {
                      for (final MapEntry(:key, :value) in _chosen.entries)
                        if (value) key,
                    },
                    remove: {
                      for (final MapEntry(:key, :value) in _chosen.entries)
                        if (!value) key,
                    },
                  )),
            child: Text(l10n.cardBrowserEditTagsApply),
          ),
        ],
      ),
      body: BlocBuilder<TagsBloc, TagsState>(
        builder: (context, state) => switch (state) {
          TagsStateLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: AppLoadingIndicator()),
          ),
          TagsStateFailed() => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(l10n.tagsReadFailed, style: muted),
          ),
          TagsStateLoaded(:final shown) => chips(shown),
        },
      ),
    );
  }
}
