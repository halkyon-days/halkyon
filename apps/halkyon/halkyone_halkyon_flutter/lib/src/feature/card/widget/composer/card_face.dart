import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A rich field of a card: read-only and compact until tapped, then an
/// editor with the cursor in it and the format bar below (its Insert too,
/// as on phones there is no other way to blocks), compact again once the
/// focus leaves, by a tap anywhere else among them. Only the field being
/// written holds an editor, so a card with many fields stays light.
///
/// The editor opens as tall as the content needs, between
/// [minEditorHeight] and [maxEditorHeight] with its format bar, so a short
/// field doesn't push the rest of the card far down and a long one doesn't
/// take the whole screen; it scrolls within. It grows and shrinks into
/// place ([resizeDuration]).
///
/// On a phone (below medium windows) a tap opens it in the whole window
/// instead, with Save, as a studyset's description opens ([editRichText];
/// the developer's, 27 Nov 2026: written in place it was cramped between
/// the keyboard and the card's other fields), [title] naming it there; a
/// [footer] then stays below the preview.
///
/// With an [accent], it is one answer of several, framed in that colour
/// (green right, red wrong) with [header] above its content: the whole
/// frame is what one taps, filled lightly, more under the pointer; open,
/// the editor sits in it without a frame of its own.
class const CardFace({
  /// The field's content.
  required final RichContent content,

  /// What an empty field invites to write.
  required final String placeholder,

  /// The field's name, the title of its window on a phone.
  required final String title,

  /// Called with the content after every change.
  required final ValueChanged<RichContent> onChanged,

  /// Whether it opens as an editor, e.g. for a card just added.
  final bool startExpanded = false,

  /// How tall the open editor is at least, its format bar included.
  final double minEditorHeight = defaultMinEditorHeight,

  /// The colour of the answer it is; a plain field without.
  final Color? accent,

  /// Above the content within an [accent]'s frame: what the answer is
  /// and what can be done with it.
  final Widget? header,

  /// Below the editor while it is open, as part of it: a tap there doesn't
  /// close it.
  final Widget? footer,

  /// The language its text is checked in as it is written (ADR 0024);
  /// unchecked without.
  final GrammarLanguage? grammar,
  super.key,
}) extends StatefulWidget {
  /// How tall an open editor is at least, its format bar included.
  static const defaultMinEditorHeight = 220.0;

  /// How tall an open editor grows at most, its format bar included.
  static const maxEditorHeight = 400.0;

  /// The room an open editor keeps beyond its content: the format bar with
  /// its line, the editor's padding, and a line to write on.
  static const editorHeadroom = FormatBar.height + 1 + 2 * 8 + 24;

  /// How tall a filled field's preview grows at most.
  static const previewHeight = 120.0;

  /// Over how much of its bottom a preview cut short fades out.
  static const fadeHeight = 30.0;

  /// How long a field takes to open and close.
  static const resizeDuration = Duration(milliseconds: 150);

  @override
  State<CardFace> createState() => _CardFaceState();
}

class _CardFaceState() extends State<CardFace> with WidgetsBindingObserver {
  late var _expanded = widget.startExpanded;
  final _focus = FocusNode();
  var _hovered = false;
  var _keyboardHeight = 0.0;

  /// Whether the preview cuts the content short.
  var _clipped = false;

  /// How tall the content is, as its preview measured it.
  double? _contentHeight;

  /// Where a finger touched down outside the open editor: lifted near
  /// there, it was a tap, which closes it; moved on, it scrolled the page.
  Offset? _outsideDown;

  /// Keeps the preview, the editor showing it included, when it moves in
  /// and out of the fade.
  final _preview = GlobalKey();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    WidgetsBinding.instance.addObserver(this);
    if (widget.startExpanded) {
      // On a phone a field asked for opens in its window at once.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _inWindow) {
          setState(() => _expanded = false);
          unawaited(_openInWindow());
        }
      });
    }
  }

  /// Whether the field opens in the whole window: on a phone.
  bool get _inWindow => !context.windowSize.isAtLeastMedium;

  Future<void> _openInWindow() async {
    if (await editRichText(
          context,
          widget.content,
          title: widget.title,
          grammar: widget.grammar,
        )
        case final edited? when mounted) {
      widget.onChanged(edited);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focus
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final keyboardHeight = View.of(context).viewInsets.bottom;
    if (keyboardHeight > _keyboardHeight && _focus.hasFocus) {
      _keepInView();
    }
    _keyboardHeight = keyboardHeight;
  }

  /// Scrolls the editor wholly into view once laid out, as a text field
  /// does with its caret: the editor scrolls only within itself, so the
  /// keyboard rising over it, or the editor growing out of the face, would
  /// otherwise hide what is being written.
  void _keepInView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _expanded) {
        Scrollable.ensureVisible(
          context,
          duration: CardFace.resizeDuration,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  void _open() {
    if (_inWindow) {
      setState(() => _hovered = false);
      unawaited(_openInWindow());
      return;
    }
    setState(() {
      _expanded = true;
      // The pointer leaves with the preview, which says nothing of it then.
      _hovered = false;
    });
    _keepInView();
  }

  void _onFocusChange() {
    // A dialog opening over the editor takes the focus too, and so does
    // the editor's `/` menu; collapsing then would drop the editor they
    // work for.
    if (!_focus.hasFocus &&
        !RichContentEditor.popupHasFocus &&
        mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      setState(() => _expanded = false);
    }
  }

  /// A click elsewhere closes the editor at once, as it does a text field;
  /// a finger only once lifted without moving, so scrolling the page keeps
  /// it open.
  void _downOutside(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.touch) {
      _outsideDown = event.position;
    } else {
      _leave();
    }
  }

  void _upOutside(PointerUpEvent event) {
    final down = _outsideDown;
    _outsideDown = null;
    if (down != null && (event.position - down).distance <= kTouchSlop) {
      _leave();
    }
  }

  void _leave() {
    // The `/` menu lies outside, over the page.
    if (!RichContentEditor.popupHasFocus) {
      _focus.unfocus();
    }
  }

  /// How tall the open editor is: its content, measured in the preview,
  /// with room to write on, within the bounds.
  double get _editorHeight => switch (_contentHeight) {
    final measured? when !widget.content.isBlank =>
      (measured + CardFace.editorHeadroom).clamp(
        widget.minEditorHeight,
        CardFace.maxEditorHeight,
      ),
    _ => widget.minEditorHeight,
  };

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : CardFace.resizeDuration,
    curve: Curves.easeOut,
    alignment: Alignment.topCenter,
    child: switch ((_expanded, widget.footer)) {
      (true, _) => _editor(context),
      (false, final footer?) when _inWindow => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_face(context), footer],
      ),
      _ => _face(context),
    },
  );

  Widget _editor(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = widget.accent;
    final editor = SizedBox(
      height: _editorHeight,
      child: HalkyonContentEditor(
        initialContent: widget.content,
        onChanged: widget.onChanged,
        focusNode: _focus,
        autofocus: true,
        formatBar: true,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        grammar: widget.grammar,
      ),
    );
    return TapRegion(
      onTapOutside: _downOutside,
      onTapUpOutside: _upOutside,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (accent == null)
            DecoratedBox(
              // On the frame's inside, so the format bar's line meets it.
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: colors.outline),
                borderRadius: BorderRadius.circular(4),
              ),
              child: editor,
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: accent.withValues(alpha: 0.5)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?widget.header,
                    const SizedBox(height: 4),
                    editor,
                  ],
                ),
              ),
            ),
          ?widget.footer,
        ],
      ),
    );
  }

  Widget _face(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = widget.accent;
    final empty = widget.content.isBlank;
    final preview = ClipRect(
      key: _preview,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: HalkyonContentView(content: widget.content),
      ),
    );
    final content = empty
        ? Row(
            children: [
              Icon(LucideIcons.plus, size: 18, color: colors.onSurfaceVariant),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.placeholder,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          )
        // Tall content shows its start, fading out so it reads as cut
        // short (decided 2026-10-02); the editor shows it all.
        : ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: CardFace.previewHeight,
            ),
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (notification) {
                // The preview's own scroll view, not one in the content.
                if (notification.depth > 0) {
                  return false;
                }
                final metrics = notification.metrics;
                // All of it, also what the preview cuts off, for the
                // editor's height.
                _contentHeight =
                    metrics.viewportDimension + metrics.maxScrollExtent;
                final clipped = metrics.maxScrollExtent > 0;
                if (clipped != _clipped) {
                  setState(() => _clipped = clipped);
                }
                return true;
              },
              child: _clipped ? _Fade(child: preview) : preview,
            ),
          );
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: _open,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: double.infinity,
          padding: accent == null
              ? const EdgeInsets.all(12)
              : const EdgeInsets.fromLTRB(12, 8, 8, 12),
          decoration: accent == null
              ? BoxDecoration(
                  color: _hovered
                      ? colors.surfaceContainerHighest
                      : Colors.transparent,
                  border: Border.all(
                    color: _hovered ? colors.outline : colors.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(4),
                )
              : BoxDecoration(
                  color: accent.withValues(alpha: _hovered ? 0.16 : 0.10),
                  border: Border.all(color: accent.withValues(alpha: 0.5)),
                  borderRadius: BorderRadius.circular(8),
                ),
          child: accent == null
              ? content
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?widget.header,
                    const SizedBox(height: 4),
                    content,
                  ],
                ),
        ),
      ),
    );
  }
}

/// Fades [child] out over its last [CardFace.fadeHeight], into whatever is
/// behind it.
class const _Fade({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [Colors.black, Colors.transparent],
      stops: [1 - CardFace.fadeHeight / bounds.height, 1],
    ).createShader(bounds),
    child: child,
  );
}
