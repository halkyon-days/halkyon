import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The study feature's blocks for the editors: the study button.
final studyEditorBlocks = EditorBlocks(
  builders: {studyButtonBlockType: _StudyButtonBuilder()},
  insertable: [_studyButtonBlock],
);

/// A button starting a study session of a studyset, all its cards or those
/// with a tag, with its topics or without, front or back first: in a lesson,
/// say, to practise what it just taught. What it asks of the session leaves
/// the person's settings as they are (`StudyFocus`).
final _studyButtonBlock = InsertableBlock(
  name: (context) => AppLocalizations.of(context).blockStudyButton,
  icon: LucideIcons.graduationCap,
  group: InsertGroup.blocks,
  keywords: const ['study', 'button', 'session', 'review', 'practice'],
  insert: (context, editorState, at) async {
    final attributes = await _askForButton(context, const {});
    if (attributes == null) {
      return;
    }
    await insertBlock(
      editorState,
      Node(type: studyButtonBlockType, attributes: attributes),
      at: at,
    );
  },
);

Future<Map<String, Object?>?> _askForButton(
  BuildContext context,
  Map<String, Object?> initial,
) {
  final person = PersonDependencies.of(context);
  // The studyset whose screen the editor is on: the one a new button
  // studies first.
  final parameters = GoRouter.maybeOf(
    context,
  )?.routerDelegate.currentConfiguration.pathParameters;
  return showDialog<Map<String, Object?>>(
    context: context,
    builder: (context) => _StudyButtonDialog(
      initial: initial,
      here: parameters?['studysetId'] ?? parameters?['id'],
      studysets: person.studysets.all(),
      tags: person.tags.read().then((tagging) => tagging.all),
    ),
  );
}

/// What the button in [attributes] asks of a session.
StudyFocus _focusOf(Map<String, Object?> attributes) {
  final tagId = attributes[studyButtonTagKey];
  final tagName = attributes[studyButtonTagNameKey];
  return StudyFocus(
    tag: tagId is String && tagName is String
        ? (id: tagId, name: tagName)
        : null,
    topics: attributes[studyButtonTopicsKey] != false,
    backFirst: attributes[studyButtonBackFirstKey] == true,
  );
}

class _StudyButtonBuilder() extends AtomicBlockBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _StudyButton(
      key: node.key,
      node: node,
      configuration: configuration,
    );
  }
}

class const _StudyButton({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_StudyButton> createState() => _StudyButtonState();
}

class _StudyButtonState()
    extends State<_StudyButton>
    with
        SelectableMixin,
        BlockComponentConfigurable,
        AtomicBlock<_StudyButton> {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  Future<void> _edit() async {
    final attributes = await _askForButton(context, node.attributes);
    if (attributes != null && mounted) {
      final transaction = editorState.transaction
        ..updateNode(node, {
          for (final key in node.attributes.keys) key: null,
          ...attributes,
        });
      await editorState.apply(transaction);
    }
  }

  /// Studies the studyset [id] as the button says, if it is still there.
  Future<void> _study(String id) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final gone = AppLocalizations.of(context).studyButtonGone;
    final studysets = await PersonDependencies.of(context).studysets.all();
    if (!mounted) {
      return;
    }
    if (!studysets.any((studyset) => studyset.id == id)) {
      messenger?.showSnackBar(SnackBar(content: Text(gone)));
      return;
    }
    unawaited(
      context.push(
        RoutePaths.study(id, query: _focusOf(node.attributes).toQuery()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final studysetId = node.attributes[studyButtonStudysetKey];
    final label = (node.attributes[studyButtonLabelKey] as String? ?? '')
        .trim();
    final focus = _focusOf(node.attributes);
    final Widget child;
    if (studysetId is! String) {
      child = BlockNotice(
        icon: LucideIcons.graduationCap,
        text: l10n.studyButtonBroken,
      );
    } else if (!editing) {
      child = Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.icon(
          icon: const Icon(LucideIcons.graduationCap, size: 18),
          label: Text(label.isEmpty ? l10n.studyButtonDefaultLabel : label),
          onPressed: () => unawaited(_study(studysetId)),
        ),
      );
    } else {
      child = Tooltip(
        message: l10n.studyButtonEdit,
        child: Material(
          color: theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => unawaited(_edit()),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.graduationCap,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label.isEmpty ? l10n.studyButtonDefaultLabel : label,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          [
                            if (focus.tag case final tag?)
                              l10n.studyButtonWithTag(tag.name),
                            if (!focus.topics) l10n.studyButtonAlone,
                            if (focus.backFirst ?? false)
                              l10n.studyButtonBackFirst,
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return buildAtomic(removeLabel: l10n.studyButtonRemove, child: child);
  }
}

/// Asks what a study button studies: a studyset (from the tree), a tag or
/// all cards, with its topics or alone, back first or not, and its label.
class const _StudyButtonDialog({
  required final Map<String, Object?> initial,
  required final String? here,
  required final Future<List<Studyset>> studysets,
  required final Future<List<Tag>> tags,
}) extends StatefulWidget {
  @override
  State<_StudyButtonDialog> createState() => _StudyButtonDialogState();
}

class _StudyButtonDialogState() extends State<_StudyButtonDialog> {
  late String? _studyset =
      widget.initial[studyButtonStudysetKey] as String? ?? widget.here;
  late String? _tag = widget.initial[studyButtonTagKey] as String?;
  late var _topics = widget.initial[studyButtonTopicsKey] != false;
  late var _backFirst = widget.initial[studyButtonBackFirstKey] == true;
  late final _label = TextEditingController(
    text: widget.initial[studyButtonLabelKey] as String? ?? '',
  );

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  /// The studysets in the tree's order, each with how deep it is.
  List<(Studyset, int)> _inTreeOrder(List<Studyset> all) {
    final ordered = <(Studyset, int)>[];
    void visit(List<Studyset> level, int depth) {
      for (final studyset in level) {
        ordered.add((studyset, depth));
        visit(childrenOf(studyset.id, all), depth + 1);
      }
    }

    visit(topLevel(all), 0);
    return ordered;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder(
      future: Future.wait([widget.studysets, widget.tags]),
      builder: (context, snapshot) {
        final studysets = snapshot.data?[0] as List<Studyset>?;
        final tags = snapshot.data?[1] as List<Tag>?;
        final chosen = studysets?.any((s) => s.id == _studyset) ?? false;
        final tag = tags?.where((tag) => tag.id == _tag).firstOrNull;
        return AlertDialog(
          title: Text(l10n.blockStudyButton),
          content: SizedBox(
            width: 420,
            child: studysets == null || tags == null
                ? const Center(child: AppLoadingIndicator())
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: chosen ? _studyset : null,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.studyButtonStudyset,
                          ),
                          items: [
                            for (final (studyset, depth) in _inTreeOrder(
                              studysets,
                            ))
                              DropdownMenuItem(
                                value: studyset.id,
                                child: Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    start: 16.0 * depth,
                                  ),
                                  child: CutText(
                                    studyset.content.title,
                                  ),
                                ),
                              ),
                          ],
                          onChanged: (id) => setState(() => _studyset = id),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String?>(
                          initialValue: tag?.id,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.studyButtonTag,
                          ),
                          items: [
                            DropdownMenuItem(
                              child: Text(l10n.studyButtonAllCards),
                            ),
                            for (final tag in tags)
                              DropdownMenuItem(
                                value: tag.id,
                                child: Text(tag.name),
                              ),
                          ],
                          onChanged: (id) => setState(() => _tag = id),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          maxLength: TextLimits.name,
                          buildCounter: nearLimitCounter,
                          controller: _label,
                          decoration: InputDecoration(
                            labelText: l10n.studyButtonLabel,
                            hintText: l10n.studyButtonDefaultLabel,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.studyButtonTopics),
                          value: _topics,
                          onChanged: (value) => setState(() => _topics = value),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: ExplainedTitle(
                            l10n.studyButtonBackFirst,
                            help: l10n.studyButtonBackFirstHelper,
                          ),
                          value: _backFirst,
                          onChanged: (value) =>
                              setState(() => _backFirst = value),
                        ),
                      ],
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: !chosen
                  ? null
                  : () => Navigator.of(context).pop({
                      studyButtonStudysetKey: _studyset,
                      if (tag != null) ...{
                        studyButtonTagKey: tag.id,
                        studyButtonTagNameKey: tag.name,
                      },
                      if (_label.text.trim().isNotEmpty)
                        studyButtonLabelKey: _label.text.trim(),
                      studyButtonTopicsKey: _topics,
                      studyButtonBackFirstKey: _backFirst,
                    }),
              child: Text(l10n.commonSave),
            ),
          ],
        );
      },
    );
  }
}
