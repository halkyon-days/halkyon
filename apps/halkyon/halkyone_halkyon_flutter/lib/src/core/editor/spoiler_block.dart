import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A spoiler: a line of text hidden until revealed, such as an answer. In
/// the editor it is written in place, like a quote, in plain sight; shown
/// read-only, a Reveal button stands in for it until tapped (or hovered with
/// a mouse), for that view alone.
final spoilerBlock = InsertableBlock(
  name: (context) => AppLocalizations.of(context).blockSpoiler,
  icon: LucideIcons.eyeOff,
  group: InsertGroup.blocks,
  keywords: const ['spoiler', 'hidden', 'reveal', 'answer'],
  insert: (context, editorState, at) => insertBlock(
    editorState,
    Node(type: spoilerBlockType, attributes: {'delta': Delta().toJson()}),
    at: at,
    caretIn: const [],
    lineAfter: true,
  ),
);

/// A spoiler as a kind blocks of text turn into, by Ctrl+Shift+7, the key of
/// Notion's toggle, our nearest to it (Halkyon's ADR 0076, D3).
final spoilerKind = BlockKind(
  name: (context) => AppLocalizations.of(context).blockSpoiler,
  icon: LucideIcons.eyeOff,
  type: spoilerBlockType,
  key: 7,
);

/// How spoilers are built.
final Map<String, BlockComponentBuilder> spoilerBlockBuilders = {
  spoilerBlockType: _SpoilerBuilder(),
};

class _SpoilerBuilder() extends BlockComponentBuilder {
  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _Spoiler(key: node.key, node: node, configuration: configuration);
  }

  @override
  BlockComponentValidate get validate =>
      (node) => node.delta != null && node.children.isEmpty;
}

class const _Spoiler({
  required super.node,
  required super.configuration,
  super.key,
}) extends BlockComponentStatefulWidget {
  @override
  State<_Spoiler> createState() => _SpoilerState();
}

class _SpoilerState()
    extends State<_Spoiler>
    with
        SelectableMixin,
        DefaultSelectableMixin,
        BlockComponentConfigurable,
        BlockComponentTextDirectionMixin,
        BlockComponentAlignMixin {
  @override
  final forwardKey = GlobalKey(debugLabel: 'spoiler_text');

  @override
  GlobalKey<State<StatefulWidget>> get containerKey => widget.node.key;

  @override
  GlobalKey<State<StatefulWidget>> blockComponentKey = GlobalKey(
    debugLabel: spoilerBlockType,
  );

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  @override
  late final editorState = context.read<EditorState>();

  /// Whether it shows its text, read-only: tapped open, or hovered.
  var _revealed = false;
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final editing = editorState.editable;
    final shown = editing || _revealed || _hovered;

    final Widget child;
    if (!shown) {
      child = Align(
        alignment: AlignmentDirectional.centerStart,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          child: OutlinedButton.icon(
            icon: const Icon(LucideIcons.eye, size: 18),
            label: Text(l10n.spoilerReveal),
            onPressed: () => setState(() => _revealed = true),
          ),
        ),
      );
    } else {
      final textDirection = calculateTextDirection(
        layoutDirection: Directionality.maybeOf(context),
      );
      child = MouseRegion(
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          // Read-only, a tap hides it again; in the editor taps place the
          // caret.
          onTap: editing ? null : () => setState(() => _revealed = false),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.primary.withValues(alpha: 0.4)),
            ),
            child: Row(
              textDirection: textDirection,
              children: [
                Icon(
                  editing ? LucideIcons.eyeOff : LucideIcons.eye,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppFlowyRichText(
                    key: forwardKey,
                    delegate: this,
                    node: node,
                    editorState: editorState,
                    textAlign: alignment?.toTextAlign ?? textAlign,
                    placeholderText: l10n.spoilerPlaceholder,
                    textSpanDecorator: (textSpan) => textSpan.updateTextStyle(
                      textStyleWithTextSpan(textSpan: textSpan),
                    ),
                    placeholderTextSpanDecorator: (textSpan) =>
                        textSpan.updateTextStyle(
                          placeholderTextStyleWithTextSpan(textSpan: textSpan),
                        ),
                    textDirection: textDirection,
                    cursorColor: editorState.editorStyle.cursorColor,
                    selectionColor: editorState.editorStyle.selectionColor,
                    cursorWidth: editorState.editorStyle.cursorWidth,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: margin,
      child: BlockSelectionContainer(
        node: node,
        delegate: this,
        listenable: editorState.selectionNotifier,
        remoteSelection: editorState.remoteSelections,
        blockColor: editorState.editorStyle.selectionColor,
        supportTypes: const [BlockSelectionType.block],
        child: Container(
          key: blockComponentKey,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
