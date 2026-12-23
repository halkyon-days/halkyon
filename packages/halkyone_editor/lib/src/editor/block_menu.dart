import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the person choose one of [blocks] to insert, listed by their
/// [InsertGroup]; completes with it, or with null when they close the menu.
Future<InsertableBlock?> chooseBlock(
  BuildContext context,
  List<InsertableBlock> blocks,
) => showAdaptiveSheet<InsertableBlock>(
  context,
  builder: (context) => _BlockMenu(blocks: blocks),
);

class const _BlockMenu({required final List<InsertableBlock> blocks})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.editorInsert,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final group in InsertGroup.values)
            if (blocks.where((block) => block.group == group).toList()
                case final inGroup when inGroup.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  switch (group) {
                    InsertGroup.text => l10n.blockGroupText,
                    InsertGroup.blocks => l10n.blockGroupBlocks,
                    InsertGroup.media => l10n.blockGroupMedia,
                  },
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              for (final block in inGroup)
                ListTile(
                  leading: Icon(block.icon),
                  title: Text(block.name(context)),
                  onTap: () => Navigator.of(context).pop(block),
                ),
            ],
        ],
      ),
    );
  }
}

/// What [group] is called above its blocks.
String insertGroupName(HalkyonEditorLocalizations l10n, InsertGroup group) =>
    switch (group) {
      InsertGroup.text => l10n.blockGroupText,
      InsertGroup.blocks => l10n.blockGroupBlocks,
      InsertGroup.media => l10n.blockGroupMedia,
    };
