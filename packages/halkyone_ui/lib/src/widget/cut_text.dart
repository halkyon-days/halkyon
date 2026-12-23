import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// A [Text] that, where its lines cut it short, shows the whole of it in a
/// tooltip under the mouse or held down with a finger (Halkyon's developer's
/// feedback of 18 Dec 2026); where it fits, a plain [Text]. Cut with an
/// ellipsis unless [overflow] says otherwise.
///
/// Held down, the tooltip shows without taking the press: a card's or a
/// button's own long press still opens what it opens. Screen readers read
/// the whole text anyway, so the tooltip isn't read out.
class const CutText(
  final String data, {
  final TextStyle? style,
  final StrutStyle? strutStyle,
  final TextAlign? textAlign,
  final TextDirection? textDirection,
  final Locale? locale,
  final bool? softWrap,
  final TextOverflow overflow = TextOverflow.ellipsis,
  final TextScaler? textScaler,
  final int? maxLines,
  final String? semanticsLabel,
  final TextWidthBasis? textWidthBasis,
  final TextHeightBehavior? textHeightBehavior,
  final Color? selectionColor,
  super.key,
}) extends StatefulWidget {
  @override
  State<CutText> createState() => _CutTextState();
}

class _CutTextState() extends State<CutText> {
  final _tooltip = GlobalKey<TooltipState>();
  var _cut = false;
  Timer? _holding;
  Timer? _hiding;
  Offset? _down;

  void _cutChanged(bool cut) {
    if (mounted && cut != _cut) {
      setState(() => _cut = cut);
    }
  }

  void _pressed(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse) {
      return;
    }
    _down = event.position;
    _holding?.cancel();
    _holding = Timer(kLongPressTimeout, () {
      _hiding?.cancel();
      _tooltip.currentState?.ensureTooltipVisible();
    });
  }

  void _moved(PointerMoveEvent event) {
    if (_down case final down?
        when (event.position - down).distance > kTouchSlop) {
      _released();
    }
  }

  void _released([PointerEvent? event]) {
    _down = null;
    if (_holding?.isActive ?? false) {
      _holding?.cancel();
      return;
    }
    _holding = null;
    // Shown while held, and a moment after, as a held tooltip stays.
    if (event != null) {
      _hiding?.cancel();
      _hiding = Timer(
        const Duration(milliseconds: 1500),
        Tooltip.dismissAllToolTips,
      );
    }
  }

  @override
  void dispose() {
    _holding?.cancel();
    _hiding?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _CutWatch(
      onCut: _cutChanged,
      child: Text(
        widget.data,
        style: widget.style,
        strutStyle: widget.strutStyle,
        textAlign: widget.textAlign,
        textDirection: widget.textDirection,
        locale: widget.locale,
        softWrap: widget.softWrap,
        overflow: widget.overflow,
        textScaler: widget.textScaler,
        maxLines: widget.maxLines,
        semanticsLabel: widget.semanticsLabel,
        textWidthBasis: widget.textWidthBasis,
        textHeightBehavior: widget.textHeightBehavior,
        selectionColor: widget.selectionColor,
      ),
    );
    if (!_cut || Overlay.maybeOf(context) == null) {
      return text;
    }
    return Listener(
      onPointerDown: _pressed,
      onPointerMove: _moved,
      onPointerUp: _released,
      onPointerCancel: _released,
      child: Tooltip(
        key: _tooltip,
        message: widget.data,
        triggerMode: TooltipTriggerMode.manual,
        excludeFromSemantics: true,
        child: text,
      ),
    );
  }
}

/// Tells [onCut], after the frame, whether the [Text] it holds is cut short
/// as last laid out.
class const _CutWatch({
  required final ValueChanged<bool> onCut,
  required Widget super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCutWatch(onCut);

  @override
  void updateRenderObject(BuildContext context, _RenderCutWatch renderObject) {
    renderObject.onCut = onCut;
  }
}

class _RenderCutWatch(var ValueChanged<bool> onCut) extends RenderProxyBox {
  bool? _reported;

  RenderParagraph? get _paragraph {
    var node = child;
    while (node != null) {
      if (node is RenderParagraph) {
        return node;
      }
      node = node is RenderObjectWithChildMixin<RenderObject>
          ? (node as RenderObjectWithChildMixin<RenderObject>).child
                as RenderBox?
          : null;
    }
    return null;
  }

  @override
  void performLayout() {
    super.performLayout();
    final paragraph = _paragraph;
    if (paragraph == null) {
      return;
    }
    final cut =
        paragraph.didExceedMaxLines ||
        (!paragraph.softWrap &&
            paragraph.getMaxIntrinsicWidth(double.infinity) >
                paragraph.size.width + 0.5);
    if (cut != _reported) {
      _reported = cut;
      final report = onCut;
      SchedulerBinding.instance.addPostFrameCallback((_) => report(cut));
    }
  }
}
