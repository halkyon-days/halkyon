import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A canvas [child] of [size] lies on, as n8n's (the developer's, 18 Dec
/// 2026): dragged, or a trackpad's two fingers, move it; a pinch, or the
/// wheel with Ctrl (Cmd on a Mac), zooms it about the pointer; the wheel
/// alone moves it, with Shift sideways. It opens fitted into view, the
/// whole of it at once where it is no larger, but never smaller than
/// [readable], from its start then; a button at its lower start fits it
/// whole.
///
/// Not Flutter's `InteractiveViewer`, whose wheel zooms.
class const BoardCanvas({
  required final Size size,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// The most it zooms in, and out.
  static const maxScale = 2.0;
  static const minScale = 0.3;

  /// Room around the board, fitted into view.
  static const margin = 24.0;

  /// The smallest a board opens at, its text still read with ease.
  static const readable = 0.8;

  @override
  State<BoardCanvas> createState() => BoardCanvasState();
}

/// [BoardCanvas]'s state: where the board lies and how large.
class BoardCanvasState() extends State<BoardCanvas> {
  /// Where the board's top left lies in the canvas, and its scale.
  var _offset = Offset.zero;
  var _scale = 1.0;
  Size? _viewport;

  /// Where a pinch or drag began: the board's point under the fingers, and
  /// the scale.
  Offset? _boardFocal;
  var _startScale = 1.0;

  /// The scale the board is shown at.
  double get scale => _scale;

  /// Where the board's top left lies in the canvas.
  Offset get offset => _offset;

  /// Fits the whole board into view, at most at its own size and at least
  /// at [atLeast], centred across and from the top, or from its start
  /// where it is wider than the view at [atLeast].
  void fit({double atLeast = BoardCanvas.minScale}) {
    final viewport = _viewport;
    if (viewport == null) {
      return;
    }
    final size = widget.size;
    final room = Size(
      math.max(1, viewport.width - 2 * BoardCanvas.margin),
      math.max(1, viewport.height - 2 * BoardCanvas.margin),
    );
    final fitted = size.isEmpty
        ? 1.0
        : math
              .min(
                1,
                math.min(room.width / size.width, room.height / size.height),
              )
              .clamp(BoardCanvas.minScale, 1.0)
              .toDouble();
    final scale = math.max(fitted, math.min(atLeast, 1)).toDouble();
    final wider = size.width * scale > room.width;
    final rightToLeft = Directionality.of(context) == TextDirection.rtl;
    setState(() {
      _scale = scale;
      _offset = Offset(
        switch (wider) {
          true when rightToLeft =>
            viewport.width - BoardCanvas.margin - size.width * scale,
          true => BoardCanvas.margin,
          false => math.max(
            BoardCanvas.margin,
            (viewport.width - size.width * scale) / 2,
          ),
        },
        BoardCanvas.margin,
      );
    });
  }

  /// Zooms to [scale] keeping the board's point under [focal] there.
  void _zoom(double scale, Offset focal) {
    final next = scale.clamp(BoardCanvas.minScale, BoardCanvas.maxScale);
    final boardPoint = (focal - _offset) / _scale;
    setState(() {
      _scale = next;
      _offset = _kept(focal - boardPoint * next);
    });
  }

  /// [offset] kept so that some of the board stays in view.
  Offset _kept(Offset offset) {
    final viewport = _viewport;
    if (viewport == null) {
      return offset;
    }
    const keep = 64.0;
    final width = widget.size.width * _scale;
    final height = widget.size.height * _scale;
    return Offset(
      offset.dx.clamp(keep - width, viewport.width - keep),
      offset.dy.clamp(keep - height, viewport.height - keep),
    );
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) {
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (event) {
      final scroll = event as PointerScrollEvent;
      final keys = HardwareKeyboard.instance;
      if (keys.isControlPressed || keys.isMetaPressed) {
        _zoom(
          _scale * math.exp(-scroll.scrollDelta.dy / 300),
          scroll.localPosition,
        );
        return;
      }
      final delta = keys.isShiftPressed && scroll.scrollDelta.dx == 0
          ? Offset(scroll.scrollDelta.dy, 0)
          : scroll.scrollDelta;
      setState(() => _offset = _kept(_offset - delta));
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final viewport = constraints.biggest;
      final first = _viewport == null;
      _viewport = viewport;
      if (first) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            fit(atLeast: BoardCanvas.readable);
          }
        });
      }
      return Listener(
        onPointerSignal: _onSignal,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (details) {
            _boardFocal = (details.localFocalPoint - _offset) / _scale;
            _startScale = _scale;
          },
          onScaleUpdate: (details) {
            final boardFocal = _boardFocal;
            if (boardFocal == null) {
              return;
            }
            final scale = (_startScale * details.scale).clamp(
              BoardCanvas.minScale,
              BoardCanvas.maxScale,
            );
            setState(() {
              _scale = scale;
              _offset = _kept(details.localFocalPoint - boardFocal * scale);
            });
          },
          onScaleEnd: (_) => _boardFocal = null,
          child: Stack(
            children: [
              Positioned(
                left: _offset.dx,
                top: _offset.dy,
                width: widget.size.width,
                height: widget.size.height,
                child: Transform.scale(
                  scale: _scale,
                  alignment: Alignment.topLeft,
                  child: widget.child,
                ),
              ),
              PositionedDirectional(
                start: 16,
                bottom: 16,
                child: IconButton.filledTonal(
                  tooltip: AppLocalizations.of(context).courseBoardFit,
                  icon: const Icon(LucideIcons.scan),
                  onPressed: fit,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
