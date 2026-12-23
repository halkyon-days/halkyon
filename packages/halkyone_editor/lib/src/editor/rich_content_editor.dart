import 'dart:async';
import 'dart:math' as math;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/basic_blocks.dart';
import 'package:halkyone_editor/src/editor/block_handles.dart';
import 'package:halkyone_editor/src/editor/block_keys.dart';
import 'package:halkyone_editor/src/editor/block_menu.dart';
import 'package:halkyone_editor/src/editor/code_block.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:halkyone_editor/src/editor/editor_clipboard.dart';
import 'package:halkyone_editor/src/editor/editor_outline.dart';
import 'package:halkyone_editor/src/editor/editor_style.dart';
import 'package:halkyone_editor/src/editor/format_bar.dart';
import 'package:halkyone_editor/src/editor/keyboard_panel.dart';
import 'package:halkyone_editor/src/editor/link.dart';
import 'package:halkyone_editor/src/editor/rich_content_document.dart';
import 'package:halkyone_editor/src/editor/slash_menu.dart';
import 'package:material_ui/material_ui.dart';

/// What an app puts around an editor: [editor] within whatever it adds,
/// knowing the editor's state and focus (Learn's check of the spelling, say).
typedef EditorWrapper = Widget Function(
  BuildContext context,
  EditorState editorState,
  FocusNode focusNode,
  Widget editor,
);

/// Edits [initialContent] and reports each change as new [RichContent].
///
/// Empty content opens with an empty paragraph, so there is somewhere to type.
/// With [formatBar], a [FormatBar] is docked below the editor while it has
/// the focus, its Insert button first; the editor then takes what height is
/// left. On desktops, `/` opens the same blocks as Insert ([blocks]). On
/// phones the bar sits on the keyboard, and Insert and the block's button
/// open their lists in its place, at its height, the bar staying put; a
/// choice brings the keyboard back, and the bar's last button hides it, or
/// closes a list for it (Halkyon's ADR 0076, after Notion's).
/// Copying and pasting keep the formats between the app's editors
/// ([EditorClipboard]): with the keys on desktops, and on phones from the
/// bar that shows over selected text (Copy, Cut, Paste, Select all).
class const RichContentEditor({
  /// The content the editor opens with; later changes to it are ignored.
  required final RichContent initialContent,

  /// Called with the whole content after every change to the document.
  required final ValueChanged<RichContent> onChanged,

  /// Whether the editor takes the focus as it opens, its cursor at the end.
  final bool autofocus = false,

  /// The editor's focus, to follow or move it; one of its own otherwise.
  final FocusNode? focusNode,

  /// Whether a [FormatBar] shows below the editor while it has the focus.
  final bool formatBar = false,

  /// The room around the text, within the editor's scrolling.
  final EdgeInsets padding = EdgeInsets.zero,

  /// Whether the editor fills a page of its own, as a description's or a
  /// note's, as Notion's (Halkyon's developer's, 19 Dec 2026): under a mouse,
  /// room beside the text for the block handles at its start and, with two
  /// headings or more, their outline at its end ([EditorOutline]).
  final bool page = false,

  /// The blocks it knows; those above it ([editorBlocksOf]) without.
  final EditorBlocks? blocks,

  /// Puts what an app adds around the editor itself, inside its bars.
  final EditorWrapper? wrapEditor,
  super.key,
}) extends StatefulWidget {
  /// Whether an editor's popup (its `/` menu) has the focus for now: it
  /// gives the focus back to its editor as it closes, so the editor losing
  /// the focus meanwhile hasn't been left, and must stay.
  static bool get popupHasFocus => keepEditorFocusNotifier.shouldKeepFocus;

  /// How far a page indents its text from either side where the handles
  /// show (a mouse's platforms), for what stands beside it to line up:
  /// nothing on phones.
  static EdgeInsetsDirectional pageInset() => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => EdgeInsetsDirectional.zero,
    _ => const EdgeInsetsDirectional.only(
      start: _pageStart,
      end: _pageEnd,
    ),
  };

  @override
  State<RichContentEditor> createState() => _RichContentEditorState();
}

class _RichContentEditorState()
    extends State<RichContentEditor>
    with WidgetsBindingObserver {
  late final EditorState _editorState = EditorState(
    document: _editable(widget.initialContent.toDocument()),
  );
  late final StreamSubscription<EditorTransactionValue> _changes;
  // Shared with the bar over selected text on phones, which follows it.
  late final _scroll = EditorScrollController(editorState: _editorState);
  FocusNode? _ownFocus;
  var _focused = false;
  // As of the last build, for what happens outside one.
  late EditorBlocks _blocks;
  // The headings a page's outline lists, as of the last change.
  late final _headings = ValueNotifier(outlineOf(_editorState.document));

  // On phones, the list shown in the keyboard's place, if any.
  FormatBarPanel? _panel;
  // Where the caret was as it opened: a list stays while it stays there.
  Selection? _panelOpenedAt;
  // Whether the keyboard is coming back where a list was: its room is kept
  // meanwhile, so that the bar stays put.
  var _rising = false;
  Timer? _risingEnd;
  // How far the keyboard reaches into the window now.
  var _inset = 0.0;

  /// How tall the keyboard was last seen open, by any editor.
  static var _keyboardHeight = 0.0;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  static bool get _phone => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => false,
  };

  @override
  void initState() {
    super.initState();
    _changes = _editorState.transactionStream.listen(_onTransaction);
    _focus.addListener(_onFocus);
    if (_phone) {
      WidgetsBinding.instance.addObserver(this);
      _editorState.selectionNotifier.addListener(_onSelection);
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    }
  }

  @override
  void didChangeMetrics() => _measure();

  /// Follows the keyboard: how far it reaches in now, and how tall it is
  /// open, taken as it opens rather than as it closes.
  void _measure() {
    if (!mounted) {
      return;
    }
    final view = View.maybeOf(context);
    if (view == null) {
      return;
    }
    final inset = view.viewInsets.bottom / view.devicePixelRatio;
    final rose = _rising && inset >= _keyboardHeight - 1;
    if (_panel == null && inset > 0 && inset >= _inset) {
      _keyboardHeight = inset;
    }
    if (_panel != null || _rising) {
      setState(() {
        _inset = inset;
        if (rose) {
          _rising = false;
        }
      });
    } else {
      _inset = inset;
    }
  }

  /// A tap in the text while a list shows brings the keyboard back there.
  void _onSelection() {
    if (_panel != null && _editorState.selection != _panelOpenedAt) {
      setState(() => _panel = null);
      _keepRoom();
    }
  }

  /// Shows [panel] in the keyboard's place, or, shown already, the
  /// keyboard again.
  void _togglePanel(FormatBarPanel panel) {
    if (_panel == panel) {
      _backToKeyboard();
      return;
    }
    // A field written in place, with more below it, has no room for a list
    // there: its menu opens as a sheet.
    if (!_onKeyboard()) {
      unawaited(switch (panel) {
        FormatBarPanel.insert => _insert(),
        FormatBarPanel.block => _blockMenu(),
      });
      return;
    }
    setState(() {
      _panel = panel;
      _panelOpenedAt = _editorState.selection;
      _rising = false;
    });
    _editorState.service.keyboardService?.closeKeyboard();
  }

  /// Whether the editor reaches down to the keyboard, or to the window's
  /// foot where none shows: then its bar sits on the keyboard, and a list
  /// takes the keyboard's place below it.
  bool _onKeyboard() {
    final box = context.findRenderObject();
    final view = View.maybeOf(context);
    if (box is! RenderBox || !box.hasSize || view == null) {
      return false;
    }
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    final ratio = view.devicePixelRatio;
    final keyboardTop =
        (view.physicalSize.height - view.viewInsets.bottom) / ratio;
    // A screen kept clear of the system's bar ends that much higher.
    return (keyboardTop - bottom).abs() <= view.viewPadding.bottom / ratio + 1;
  }

  /// Closes the list shown for the keyboard.
  void _backToKeyboard() {
    setState(() => _panel = null);
    _showKeyboard();
  }

  /// Does what was chosen in a list, which closes, then brings the
  /// keyboard back.
  Future<void> _choose(Future<void> Function() run) async {
    setState(() => _panel = null);
    _keepRoom();
    await run();
    if (mounted) {
      _showKeyboard();
    }
  }

  void _showKeyboard() {
    _focus.requestFocus();
    if (_editorState.selection case final selection?) {
      _editorState.service.keyboardService?.enableKeyBoard(selection);
    }
    _keepRoom();
  }

  /// Keeps the list's room while the keyboard comes up into it; at most a
  /// moment, for a keyboard that doesn't.
  void _keepRoom() {
    setState(() => _rising = true);
    _risingEnd?.cancel();
    _risingEnd = Timer(const Duration(milliseconds: 600), () {
      if (mounted && _rising) {
        setState(() => _rising = false);
      }
    });
  }

  /// The bar's last button: hides the keyboard, leaving the editor, or
  /// closes a list for it.
  void _keyboardButton() {
    if (_panel != null) {
      _backToKeyboard();
    } else {
      _focus.unfocus();
    }
  }

  @override
  void didUpdateWidget(RichContentEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
      _onFocus();
    }
  }

  @override
  void dispose() {
    // What its text showed outside it may be under the pointer.
    for (final closed in _blocks.onEditorClosed) {
      closed();
    }
    _focus.removeListener(_onFocus);
    if (_phone) {
      WidgetsBinding.instance.removeObserver(this);
      _editorState.selectionNotifier.removeListener(_onSelection);
    }
    _risingEnd?.cancel();
    _ownFocus?.dispose();
    unawaited(_changes.cancel());
    _scroll.dispose();
    _headings.dispose();
    _editorState.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus != _focused) {
      setState(() {
        _focused = _focus.hasFocus;
        if (!_focused) {
          _panel = null;
          _rising = false;
        }
      });
    }
    // Focus given without a click (asked for, or Tab from the field before)
    // leaves the editor without a caret, and what is typed goes nowhere: it
    // goes to the end of the text then.
    if (_focus.hasFocus && _editorState.selection == null) {
      if (_lastText(_editorState.document.root) case final node?) {
        _editorState.selection = Selection.collapsed(
          Position(path: node.path, offset: node.delta!.length),
        );
      }
    }
  }

  /// The last node under [node] holding text, if any.
  static Node? _lastText(Node node) {
    for (final child in node.children.reversed) {
      if (_lastText(child) case final found?) {
        return found;
      }
    }
    return node.delta != null ? node : null;
  }

  void _onTransaction(EditorTransactionValue value) {
    final (time, transaction, _) = value;
    // Selection changes arrive as transactions too; only report the document.
    if (time == TransactionTime.after && transaction.operations.isNotEmpty) {
      widget.onChanged(_editorState.document.toRichContent());
      if (widget.page) {
        _headings.value = outlineOf(_editorState.document);
      }
    }
  }

  /// Whether the selection lies in text only, where the bar over it on
  /// phones belongs.
  bool get _inText {
    final selection = _editorState.selection;
    return selection != null &&
        _editorState
            .getNodesInSelection(selection)
            .every((node) => node.delta != null);
  }

  /// Lets the person choose a block and inserts it where the caret was.
  /// The caret comes back after the block, or where it was when nothing was
  /// inserted: the menu took the focus, and the editor's selection with it.
  Future<void> _insert() async {
    final at = _editorState.selection;
    final block = await chooseBlock(context, _blocks.insertable);
    if (!mounted) {
      return;
    }
    await _insertBlock(block, at);
  }

  /// Inserts [block], if any, at [at], and gives the editor its caret and
  /// focus back.
  Future<void> _insertBlock(InsertableBlock? block, Selection? at) async {
    if (block != null) {
      await block.insert(context, _editorState, at);
    }
    if (!mounted) {
      return;
    }
    if (_editorState.selection == null && at != null) {
      _editorState.selection = at;
    }
    _focus.requestFocus();
  }

  /// The menu of the blocks selected (Halkyon's ADR 0076); the editor has
  /// its focus back after.
  Future<void> _blockMenu() async {
    await showBlockMenu(context, _editorState, _blocks);
    if (mounted) {
      _focus.requestFocus();
    }
  }

  /// Does [action]; the editor's focus comes back after any screen of its.
  Future<void> _run(FormatAction action) async {
    await action.run(context, _editorState);
    if (action.refocus && mounted) {
      _focus.requestFocus();
    }
  }

  /// Scrolls the heading at [position] in the outline to the top.
  void _goToHeading(int position) {
    final headings = _headings.value;
    if (position >= headings.length ||
        !_scroll.itemScrollController.isAttached) {
      return;
    }
    unawaited(
      _scroll.itemScrollController.scrollTo(
        index: headings[position].index,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      ),
    );
  }

  /// The page's outline at its end, while it has two headings or more.
  Widget _outline() => ValueListenableBuilder(
    valueListenable: _headings,
    builder: (context, headings, _) => headings.length < 2
        ? const SizedBox.shrink()
        : ValueListenableBuilder(
            valueListenable: _scroll.visibleRangeNotifier,
            builder: (context, range, _) => EditorOutline(
              headings: headings,
              current: currentHeading(
                headings,
                first: range.$1,
                last: range.$2,
                count: _editorState.document.root.children.length,
              ),
              onChosen: _goToHeading,
            ),
          ),
  );

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks = widget.blocks ?? editorBlocksOf(context);
    final mouse = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => false,
      _ => true,
    };
    final page = widget.page && mouse;
    final appFlowyEditor = LayoutBuilder(
      builder: (context, constraints) => AppFlowyEditor(
        editorState: _editorState,
        editorScrollController: _scroll,
        editorStyle:
            editorStyleOf(
              context,
              blocks: blocks,
            ).copyWith(
              padding: page
                  ? widget.padding +
                        RichContentEditor.pageInset().resolve(
                          Directionality.of(context),
                        )
                  : widget.padding,
            ),
        commandShortcutEvents: [
          // Before the editor's own: Ctrl+Shift and an arrow selects to an
          // end there, and moves blocks here, as in Notion.
          ...blockShortcuts(
            context,
            blocks,
            onMenu: () => unawaited(_blockMenu()),
          ),
          ...clipboardShortcuts(link: linkShortcut(context)),
        ],
        blockComponentBuilders: buildersWithUnknown(
          blocks,
          HalkyonEditorLocalizations.of(context),
        ),
        characterShortcutEvents: [
          if (blocks.insertable.contains(codeBlock)) codeFence(context),
          ...characterShortcutsOf(blocks, slashMenu(context, blocks)),
        ],
        autoFocus: widget.autofocus,
        focusNode: _focus,
        // The box the editor keeps around the selection while scrolling it
        // into view has to fit inside the editor: a taller one, as the
        // default is for a card's field, sticks out at both ends, and the
        // editor then scrolls up and down for ever, the app frozen.
        autoScrollEdgeOffset: constraints.hasBoundedHeight
            ? math.min(
                appFlowyEditorAutoScrollEdgeOffset,
                constraints.maxHeight / 2,
              )
            : appFlowyEditorAutoScrollEdgeOffset,
      ),
    );
    final inked = EditorInk(
      child: switch (defaultTargetPlatform) {
        // Handles under a mouse alone (Halkyon's ADR 0076, D1, D4).
        TargetPlatform.android || TargetPlatform.iOS => appFlowyEditor,
        _ => BlockHandles(
          editorState: _editorState,
          onAdd: () => unawaited(_insert()),
          onMenu: () => unawaited(_blockMenu()),
          child: appFlowyEditor,
        ),
      },
    );
    final wrapped = switch (widget.wrapEditor?.call(
      context,
      _editorState,
      _focus,
      inked,
    )) {
      final editor? when page => Stack(
        children: [
          Positioned.fill(child: editor),
          PositionedDirectional(top: 8, end: 4, child: _outline()),
        ],
      ),
      final editor? => editor,
      null when page => Stack(
        children: [
          Positioned.fill(child: inked),
          PositionedDirectional(top: 8, end: 4, child: _outline()),
        ],
      ),
      null => inked,
    };
    final editor = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => MobileFloatingToolbar(
        editorState: _editorState,
        editorScrollController: _scroll,
        floatingToolbarHeight: _selectionBarHeight,
        toolbarBuilder: (context, anchor, close) => !_inText
            // Over a block taken whole (a video, a formula…), its own
            // buttons are what a tap is for.
            ? const SizedBox.shrink()
            : AdaptiveTextSelectionToolbar.editable(
                clipboardStatus: ClipboardStatus.pasteable,
                onCopy: () {
                  EditorClipboard.copy(_editorState);
                  close();
                },
                onCut: () {
                  unawaited(EditorClipboard.cut(_editorState));
                  close();
                },
                onPaste: () {
                  unawaited(EditorClipboard.paste(_editorState));
                  close();
                },
                onSelectAll: () => selectAllCommand.execute(_editorState),
                onLiveTextInput: null,
                onLookUp: null,
                onSearchWeb: null,
                onShare: null,
                anchors: TextSelectionToolbarAnchors(primaryAnchor: anchor),
              ),
        child: wrapped,
      ),
      _ => wrapped,
    };
    if (!widget.formatBar) {
      return editor;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: editor),
        if (_focused) ...[
          Divider(
            height: 1,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          FormatBar(
            editorState: _editorState,
            onInsert: _phone
                ? () => _togglePanel(FormatBarPanel.insert)
                : _insert,
            onBlockMenu: _phone
                ? () => _togglePanel(FormatBarPanel.block)
                : () => unawaited(_blockMenu()),
            panel: _panel,
            onKeyboardButton: _phone ? _keyboardButton : null,
            actions: blocks.formatActions,
            onAction: (action) => unawaited(_run(action)),
            pinned: [
              for (final block in blocks.insertable)
                if (block.inFormatBar) block,
            ],
            onPinned: (block) =>
                unawaited(_insertBlock(block, _editorState.selection)),
          ),
          if (_panel != null || _rising) _belowBar(context),
        ],
      ],
    );
  }

  /// What is below the bar on a phone, in the keyboard's place: the list
  /// shown, or its room while the keyboard comes back.
  Widget _belowBar(BuildContext context) {
    final most = MediaQuery.sizeOf(context).height / 2;
    final keyboard = _keyboardHeight > 0 ? _keyboardHeight : _noKeyboardYet;
    final height = math.max<double>(0, math.min(keyboard, most) - _inset);
    final panel = _panel;
    if (panel == null) {
      return SizedBox(height: height);
    }
    final shown = KeyboardPanel(
      height: height,
      sections: _sections(context, panel),
    );
    // Back closes the list, as it would hide the keyboard.
    return Router.maybeOf(context)?.backButtonDispatcher == null
        ? shown
        : BackButtonListener(
            onBackButtonPressed: () async {
              if (mounted) {
                setState(() => _panel = null);
              }
              return true;
            },
            child: shown,
          );
  }

  List<PanelSection> _sections(BuildContext context, FormatBarPanel panel) {
    final l10n = HalkyonEditorLocalizations.of(context);
    switch (panel) {
      case FormatBarPanel.insert:
        return [
          for (final group in InsertGroup.values)
            if (_blocks.insertable.where((block) => block.group == group)
                case final inGroup when inGroup.isNotEmpty)
              (
                heading: insertGroupName(l10n, group),
                entries: [
                  for (final block in inGroup)
                    (
                      icon: block.icon,
                      name: block.name(context),
                      onChosen: () => unawaited(
                        _choose(
                          () => _insertBlock(block, _editorState.selection),
                        ),
                      ),
                    ),
                ],
              ),
        ];
      case FormatBarPanel.block:
        PanelEntry entry(BlockChoice choice) => (
          icon: choice.icon,
          name: choice.name,
          onChosen: () => unawaited(_choose(() => choice.run(_editorState))),
        );
        final choices = blockChoices(context, _editorState, _blocks);
        return [
          if (choices.turnInto.isNotEmpty)
            (
              heading: l10n.blockTurnInto,
              entries: [for (final choice in choices.turnInto) entry(choice)],
            ),
          (
            heading: null,
            entries: [for (final choice in choices.actions) entry(choice)],
          ),
        ];
    }
  }
}

/// How tall a phone's lists are before any keyboard was seen (one plugged
/// in, say).
const _noKeyboardYet = 300;

/// The room a page gives its text at its start, for the block handles, and
/// at its end, for its outline.
const _pageStart = 56.0;
const _pageEnd = 48.0;

/// How tall the bar over selected text on phones is.
const _selectionBarHeight = 44.0;

Document _editable(Document document) {
  if (document.root.children.isEmpty) {
    document.insert([0], [paragraphNode()]);
  }
  return document;
}
