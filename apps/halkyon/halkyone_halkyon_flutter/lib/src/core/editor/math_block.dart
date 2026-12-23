import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/formula_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/math_view.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A formula on a line of its own, written on its own screen
/// ([editFormula]) and inserted once saved; a tap on it in the editor opens
/// it again.
final mathBlock = InsertableBlock(
  name: (context) => AppLocalizations.of(context).blockFormula,
  icon: LucideIcons.sigma,
  group: InsertGroup.blocks,
  keywords: const ['formula', 'math', 'equation', 'latex', 'tex'],
  insert: (context, editorState, at) async {
    final formula = await editFormula(
      context,
      initial: '',
      title: AppLocalizations.of(context).formulaTitle,
    );
    if (formula == null || formula.trim().isEmpty) {
      return;
    }
    await insertBlock(
      editorState,
      Node(type: mathBlockType, attributes: {mathFormulaKey: formula}),
      at: at,
    );
  },
);

/// How formulas on their own lines are built.
final Map<String, BlockComponentBuilder> mathBlockBuilders = {
  mathBlockType: _MathBlockBuilder(),
};

/// The format bar's button for formulas within lines (Σ).
final inlineMathFormatAction = FormatAction(
  icon: LucideIcons.sigma,
  tooltip: (context) => AppLocalizations.of(context).formatInlineMath,
  active: (editorState) =>
      editorState.selection != null &&
      (editorState.getDeltaAttributeValueInSelection<bool>(inlineMathKey) ??
          false),
  run: toggleInlineMath,
  refocus: true,
);

/// Makes the selection of [editorState] a formula within its line, or
/// plain text again if it is one; at a caret, writes a new formula on its
/// own screen and puts it there. A formula within a line is text marked
/// [inlineMathKey], its text the LaTeX: written as its source, shown set.
Future<void> toggleInlineMath(
  BuildContext context,
  EditorState editorState,
) async {
  final selection = editorState.selection;
  if (selection == null) {
    return;
  }
  if (!selection.isCollapsed) {
    await editorState.toggleAttribute(inlineMathKey);
    return;
  }
  final formula = await editFormula(
    context,
    initial: '',
    title: AppLocalizations.of(context).formulaInLineTitle,
  );
  final node = editorState.getNodeAtPath(selection.end.path);
  if (formula == null || formula.trim().isEmpty || node?.delta == null) {
    editorState.selection = selection;
    return;
  }
  final offset = selection.end.offset;
  final transaction = editorState.transaction
    ..insertText(node!, offset, formula, attributes: {inlineMathKey: true})
    ..afterSelection = Selection.collapsed(
      Position(path: node.path, offset: offset + formula.length),
    );
  await editorState.apply(transaction);
}

/// [base], the way marked text is drawn, with formulas within lines drawn
/// too: while [editing], as their LaTeX in the code font, which the caret
/// moves through as text; else set, as a widget within the line.
TextSpanDecoratorForAttribute withInlineMath(
  TextSpanDecoratorForAttribute base, {
  required bool editing,
}) => (context, node, index, text, before, after) {
  final span = base(context, node, index, text, before, after);
  if (text.attributes?[inlineMathKey] != true) {
    return span;
  }
  final colors = Theme.of(context).colorScheme;
  final style = span.style ?? before.style ?? const TextStyle();
  if (editing) {
    return TextSpan(
      text: text.text,
      style: style.copyWith(
        fontFamily: appMonoFontFamily,
        color: colors.primary,
      ),
    );
  }
  return WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: MathView(
      formula: text.text,
      display: false,
      fontSize: style.fontSize,
    ),
  );
};

class _MathBlockBuilder() extends AtomicBlockBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _MathBlock(key: node.key, node: node, configuration: configuration);
  }
}

class const _MathBlock({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_MathBlock> createState() => _MathBlockState();
}

class _MathBlockState()
    extends State<_MathBlock>
    with SelectableMixin, BlockComponentConfigurable, AtomicBlock<_MathBlock> {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  Future<void> _edit() async {
    final formula = await editFormula(
      context,
      initial: node.attributes[mathFormulaKey] as String? ?? '',
      title: AppLocalizations.of(context).formulaTitle,
    );
    if (formula != null && mounted) {
      final transaction = editorState.transaction
        ..updateNode(node, {mathFormulaKey: formula});
      await editorState.apply(transaction);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final formula = node.attributes[mathFormulaKey] as String? ?? '';
    final Widget shown = formula.trim().isEmpty
        ? BlockNotice(icon: LucideIcons.sigma, text: l10n.formulaEmpty)
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: MathView(formula: formula),
          );
    return buildAtomic(
      removeLabel: l10n.formulaRemove,
      child: !editing
          ? shown
          : Tooltip(
              message: l10n.formulaEdit,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _edit,
                child: Ink(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: shown,
                ),
              ),
            ),
    );
  }
}
