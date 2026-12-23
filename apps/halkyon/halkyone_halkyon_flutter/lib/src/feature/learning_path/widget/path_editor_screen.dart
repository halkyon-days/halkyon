import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_editor_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/step_kind_labels.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_picker_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Writes a learning path of the studyset [studysetId] in the whole window,
/// over the tabs: a card of its title, secondary title, description and
/// tags, and a card of its steps, added by kind, reordered and deleted with
/// an undo (`PathEditorBloc`). A step added opens at once.
class const PathEditorScreen({
  required final String studysetId,
  required final String pathId,
  super.key,
}) extends StatefulWidget {
  @override
  State<PathEditorScreen> createState() => _PathEditorScreenState();
}

class _PathEditorScreenState() extends State<PathEditorScreen> {
  final _title = TextEditingController();
  final _secondary = TextEditingController();
  var _reordering = false;

  @override
  void dispose() {
    _title.dispose();
    _secondary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<PathEditorBloc, PathEditorState>(
      listenWhen: (before, now) =>
          before.added != now.added || before.saved != now.saved,
      listener: (context, state) {
        if (state.added case final added? when added != _opened) {
          _opened = added;
          context.push(
            RoutePaths.pathStep(widget.studysetId, widget.pathId, added),
          );
        }
        // Stored content the person hasn't changed shows in the fields.
        if (!state.isDirty) {
          _sync(_title, state.content.title);
          _sync(_secondary, state.content.secondaryTitle ?? '');
        }
      },
      builder: (context, state) => TopGradient(
        background: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            title: Text(l10n.pathEditTitle),
          ),
          body: switch (state) {
            PathEditorState(loaded: false) => const Center(
              child: AppLoadingIndicator(),
            ),
            PathEditorState(gone: true) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.notFoundGone, textAlign: TextAlign.center),
              ),
            ),
            _ => _form(context, state),
          },
        ),
      ),
    );
  }

  String? _opened;

  void _sync(TextEditingController controller, String text) {
    if (controller.text != text) {
      controller.text = text;
    }
  }

  /// The path in two cards on the tinted ground: its details (title,
  /// secondary title, description, tags), and below them its steps, filling
  /// the window at least.
  Widget _form(BuildContext context, PathEditorState state) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<PathEditorBloc>();
    final chosenTags = [
      for (final tag in state.tagging.all)
        if (state.tagIds.contains(tag.id)) tag,
    ];
    final label = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final details = SectionCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _title,
              style: theme.textTheme.headlineSmall,
              decoration: requiredDecoration(
                context,
                InputDecoration(
                  hintText: l10n.pathTitleLabel,
                  border: InputBorder.none,
                ),
                missing: state.content.title.trim().isEmpty,
              ),
              onChanged: (text) => bloc.add(PathEditorEventTitleChanged(text)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              // A book's subtitle fits, as long as a title (the developer's,
              // 19 Dec 2026).
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _secondary,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              decoration: InputDecoration(
                hintText: l10n.pathSecondaryTitleLabel,
                isDense: true,
                border: InputBorder.none,
              ),
              onChanged: (text) =>
                  bloc.add(PathEditorEventSecondaryTitleChanged(text)),
            ),
          ),
          const Divider(height: 1),
          _DescriptionRow(
            description: state.content.description,
            onTap: () async {
              final edited = await editRichText(
                context,
                state.content.description,
                title: l10n.pathDescriptionEditTitle,
              );
              if (edited != null) {
                bloc.add(PathEditorEventDescriptionChanged(edited));
              }
            },
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.pathTags, style: label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final tag in chosenTags) TagChip(tag: tag),
                    ActionChip(
                      avatar: const Icon(LucideIcons.pencil, size: 16),
                      label: Text(
                        chosenTags.isEmpty
                            ? l10n.pathAddTags
                            : l10n.pathEditTags,
                      ),
                      onPressed: () => showTagPicker(
                        context,
                        selected: state.tagIds,
                        onChanged: (tagIds) =>
                            bloc.add(PathEditorEventTagsChanged(tagIds)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final steps = SectionCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.pathSteps,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (state.steps.length > 1)
                  TextButton(
                    onPressed: () => setState(() => _reordering = !_reordering),
                    child: Text(
                      _reordering ? l10n.pathReorderDone : l10n.pathReorder,
                    ),
                  ),
                MenuAnchor(
                  menuChildren: [
                    for (final kind in StepKind.values)
                      MenuItemButton(
                        leadingIcon: Icon(stepKindIcon(kind)),
                        onPressed: () =>
                            bloc.add(PathEditorEventStepAdded(kind)),
                        child: Text(stepKindLabel(l10n, kind)),
                      ),
                  ],
                  builder: (context, menu, _) => FilledButton.tonalIcon(
                    icon: const Icon(LucideIcons.plus),
                    label: Text(l10n.pathAddStep),
                    onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (state.steps.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(l10n.pathStepsEmpty, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    l10n.pathStepsEmptyHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else if (_reordering)
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: (from, to) => bloc.add(
                PathEditorEventStepMoved(state.steps[from].id, to),
              ),
              children: [
                for (final (index, step) in state.steps.indexed)
                  ListTile(
                    key: ValueKey(step.id),
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: const Icon(LucideIcons.gripVertical),
                    ),
                    title: _StepTitle(step: step),
                  ),
              ],
            )
          else
            for (final (index, step) in state.steps.indexed) ...[
              if (index > 0) const Divider(height: 1),
              ListTile(
                leading: Icon(stepKindIcon(step.kind)),
                title: _StepTitle(step: step),
                subtitle: Text(stepKindLabel(l10n, step.kind)),
                onTap: () => context.push(
                  RoutePaths.pathStep(
                    widget.studysetId,
                    widget.pathId,
                    step.id,
                  ),
                ),
                trailing: IconButton(
                  icon: Icon(
                    LucideIcons.trash2,
                    color: theme.colorScheme.error,
                  ),
                  tooltip: l10n.pathStepDelete,
                  onPressed: () => _deleteStep(context, step),
                ),
              ),
            ],
        ],
      ),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              sliver: SliverToBoxAdapter(child: details),
            ),
            // Padded inside: the sliver fills to the window's edge.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: steps,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Hands the step's deletion to the person's step deletions and offers to
  /// undo it for a moment.
  void _deleteStep(BuildContext context, LearningPathStep step) {
    final deletions = PersonDependencies.of(context).stepDeletions
      ..delete(step.id);
    showUndoSnackBar(
      context,
      message: AppLocalizations.of(context).pathStepDeleted,
      onUndo: () => deletions.undo(step.id),
    );
  }
}

/// The path's description, a few lines of it or an invitation to write
/// one, opening its editor.
class const _DescriptionRow({
  required final RichContent description,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final text = description.plainText.trim();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.pathDescription,
                    style: theme.textTheme.labelMedium?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 4),
                  CutText(
                    text.isEmpty ? l10n.pathAddDescription : text,
                    maxLines: 3,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: text.isEmpty ? muted : null,
                      fontStyle: text.isEmpty ? FontStyle.italic : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(LucideIcons.chevronRight, size: 18, color: muted),
          ],
        ),
      ),
    );
  }
}

/// A step's title, or "Untitled step".
class const _StepTitle({required final LearningPathStep step})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CutText(
    step.content.title.isEmpty
        ? AppLocalizations.of(context).stepUntitled
        : step.content.title,
    maxLines: 1,
  );
}
