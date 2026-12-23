import 'dart:async';
import 'dart:math' as math;

// The editor's `Path` is a node's; the painter's is dart:ui's.
import 'package:appflowy_editor/appflowy_editor.dart' hide Path;
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_check_controller.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Red wavy lines under what [controller] found (ADR 0024), drawn over the
/// editor, whose document stays as it is; a tap on one offers its
/// suggestions in a menu, and the one chosen replaces the words. A muted
/// check in the corner says a check found nothing.
///
/// Fills the editor's box, over it in a `Stack`. Where the lines go is
/// worked out as the editor draws a selection
/// (`getRectsInSelection(…, shiftWithBaseOffset: true)`, then from the
/// node's box to this one), and anew whenever it could have moved: a
/// result or an edit, the editor's own scrolling, and this box changing
/// size as the text wraps anew (the keyboard, a pane resized).
class const GrammarOverlay({
  required final EditorState editorState,
  required final GrammarCheckController controller,
  super.key,
}) extends StatefulWidget {
  @override
  State<GrammarOverlay> createState() => _GrammarOverlayState();
}

class _GrammarOverlayState() extends State<GrammarOverlay> {
  final _stack = GlobalKey();
  List<_Squiggle> _squiggles = const [];

  /// The status drawn last: the check in the corner follows it, and only a
  /// change of lines or status draws anew.
  GrammarCheckStatus? _drawnStatus;

  /// The editor's own scrolling, which moves the text under this box.
  ScrollPosition? _scroll;
  var _scheduled = false;
  Size? _size;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_schedule);
    _schedule();
  }

  @override
  void didUpdateWidget(GrammarOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_schedule);
      widget.controller.addListener(_schedule);
      _schedule();
    }
    if (oldWidget.editorState != widget.editorState) {
      _scroll?.removeListener(_schedule);
      _scroll = null;
      _schedule();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_schedule);
    _scroll?.removeListener(_schedule);
    super.dispose();
  }

  /// Works the lines out after the next frame, once laid out (a scroll's
  /// offset only reaches the render objects then), once per frame.
  void _schedule() {
    if (_scheduled) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _scheduled = false;
        _place();
      })
      // A callback after a frame asks for none: a result arriving on a
      // still screen would wait.
      ..ensureVisualUpdate();
  }

  /// Follows the editor's scrolling, which it makes as it first builds and
  /// may replace.
  void _followScroll() {
    final scroll = widget.editorState.scrollableState?.position;
    if (identical(scroll, _scroll)) {
      return;
    }
    _scroll?.removeListener(_schedule);
    _scroll = scroll?..addListener(_schedule);
  }

  void _place() {
    if (!mounted) {
      return;
    }
    _followScroll();
    final box = _stack.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) {
      return;
    }
    final squiggles = <_Squiggle>[];
    for (final span in widget.controller.spans) {
      final node = widget.editorState.getNodeAtPath(span.selection.start.path);
      final selectable = node?.selectable;
      final nodeBox = node?.renderBox;
      if (selectable == null || nodeBox == null) {
        continue;
      }
      for (final rect in selectable.getRectsInSelection(
        span.selection,
        shiftWithBaseOffset: true,
      )) {
        squiggles.add(
          _Squiggle(
            rect:
                box.globalToLocal(nodeBox.localToGlobal(rect.topLeft)) &
                rect.size,
            span: span,
          ),
        );
      }
    }
    final status = widget.controller.status;
    if (status == _drawnStatus && _same(_squiggles, squiggles)) {
      return;
    }
    setState(() {
      _squiggles = squiggles;
      _drawnStatus = status;
    });
  }

  static bool _same(List<_Squiggle> a, List<_Squiggle> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      // A new result is a new list of new spans.
      if (a[i].rect != b[i].rect || !identical(a[i].span, b[i].span)) {
        return false;
      }
    }
    return true;
  }

  Future<void> _suggest(_Squiggle squiggle, Offset at) async {
    final match = squiggle.span.match;
    final overlay = Overlay.of(context).context.findRenderObject();
    if (overlay is! RenderBox) {
      return;
    }
    final theme = Theme.of(context);
    final chosen = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        at & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<String>(
          enabled: false,
          child: Text(
            match.title,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (match.replacements.isEmpty)
          PopupMenuItem<String>(
            enabled: false,
            child: Text(
              AppLocalizations.of(context).grammarNoSuggestions,
              style: theme.textTheme.bodyMedium,
            ),
          )
        else
          for (final replacement in match.replacements)
            PopupMenuItem<String>(value: replacement, child: Text(replacement)),
      ],
    );
    if (chosen != null) {
      await widget.controller.applyReplacement(squiggle.span, chosen);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.biggest != _size) {
        // The text wrapped anew under the lines.
        _size = constraints.biggest;
        _schedule();
      }
      final theme = Theme.of(context);
      return Stack(
        key: _stack,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SquigglePainter(
                  rects: [for (final squiggle in _squiggles) squiggle.rect],
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ),
          // Taps only over the underlined words; elsewhere they reach the
          // editor.
          for (final squiggle in _squiggles)
            Positioned.fromRect(
              rect: squiggle.rect,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (details) =>
                    unawaited(_suggest(squiggle, details.globalPosition)),
                child: const SizedBox.expand(),
              ),
            ),
          if (widget.controller.status == GrammarCheckStatus.clean)
            Positioned(
              right: 4,
              bottom: 4,
              child: IgnorePointer(
                child: Semantics(
                  label: AppLocalizations.of(context).grammarNothingFound,
                  child: Icon(
                    LucideIcons.circleCheck,
                    size: 14,
                    color: theme.colorScheme.outline,
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// An underline: where it goes, and what it is under.
final class const _Squiggle({
  required final Rect rect,
  required final GrammarSpan span,
});

class _SquigglePainter({
  required final List<Rect> rects,
  required final Color color,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final rect in rects) {
      const amplitude = 1.6;
      const period = 6.0;
      final y = rect.bottom - amplitude;
      final wave = Path()..moveTo(rect.left, y);
      for (var x = rect.left; x <= rect.right; x += 1) {
        wave.lineTo(
          x,
          y + amplitude * math.sin((x - rect.left) / period * 2 * math.pi),
        );
      }
      canvas.drawPath(wave, paint);
    }
  }

  @override
  bool shouldRepaint(_SquigglePainter oldDelegate) =>
      oldDelegate.color != color || !_sameRects(oldDelegate.rects, rects);

  static bool _sameRects(List<Rect> a, List<Rect> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}
