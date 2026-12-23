import 'dart:math';

import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Confetti falling once over what is below it, for a path just finished:
/// pieces in the palette's brightest colours drift down from the top edge,
/// turning, and fade out before they leave. It plays once and ends, so the
/// screen settles; with animations switched off on the device, it shows
/// nothing. Drawn by hand: no package for one burst.
class const ConfettiBurst({super.key}) extends StatefulWidget {
  /// How long the burst lasts.
  static const duration = Duration(milliseconds: 1900);

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState()
    extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  static const _pieces = 60;
  static const _colors = [
    PaletteColor.carrot,
    PaletteColor.strawberry,
    PaletteColor.slateblue,
    PaletteColor.fern,
    PaletteColor.pacific,
    PaletteColor.pink,
    PaletteColor.olive,
    PaletteColor.purple,
  ];

  late final _controller = AnimationController(
    vsync: this,
    duration: ConfettiBurst.duration,
  );
  late final List<_Piece> _confetti;

  @override
  void initState() {
    super.initState();
    final random = Random();
    _confetti = [
      for (var i = 0; i < _pieces; i++)
        _Piece.random(random, _colors[i % _colors.length].background),
    ];
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => _controller.isCompleted
            ? const SizedBox.expand()
            : CustomPaint(
                size: Size.infinite,
                painter: _ConfettiPainter(_confetti, _controller.value),
              ),
      ),
    );
  }
}

/// A piece of confetti, in shares of the area it falls over, so it fits
/// any size.
class const _Piece({
  /// Where it starts, across: 0 at the start, 1 at the end.
  required final double start,

  /// How far it drifts across while falling.
  required final double drift,

  /// How far it falls, down: more than 1, so it leaves the area.
  required final double fall,

  /// The share of the burst before it starts falling.
  required final double delay,

  /// Its length in logical pixels; it is 0.6 of that wide.
  required final double size,

  /// How many turns it makes while falling, the sign the direction.
  required final double turns,

  required final Color color,
}) {
  factory random(Random random, Color color) => _Piece(
    start: random.nextDouble(),
    drift: (random.nextDouble() - 0.5) * 0.4,
    fall: 0.9 + random.nextDouble() * 0.4,
    delay: random.nextDouble() * 0.25,
    size: 6 + random.nextDouble() * 6,
    turns: (random.nextDouble() - 0.5) * 6,
    color: color,
  );
}

class const _ConfettiPainter(
  final List<_Piece> _confetti,

  /// How far the burst has come, from 0 to 1.
  final double _progress,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final piece in _confetti) {
      // Each piece's own progress, from when it starts.
      final t = ((_progress - piece.delay) / (1 - piece.delay)).clamp(0.0, 1.0);
      if (t == 0) {
        continue;
      }
      // Fading out over its last quarter, rather than vanishing.
      final opacity = t < 0.75 ? 1.0 : (1 - t) / 0.25;
      paint.color = piece.color.withValues(alpha: opacity);
      canvas
        ..save()
        ..translate(
          (piece.start + piece.drift * t) * size.width,
          (t * piece.fall - 0.05) * size.height,
        )
        ..rotate(piece.turns * t * 2 * pi)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: piece.size * 0.6,
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate._progress != _progress;
}
