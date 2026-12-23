import 'package:material_ui/material_ui.dart';

/// Work under way, as Proton Mail shows it (the developer's, 27 Nov 2026):
/// a hairline 2 dp high, as wide as given, along which a stretch of the
/// primary colour slides from the start to the end every [period], fading
/// out at both its ends. Stands where a divider would, so nothing moves
/// as it comes and goes.
class const LoadingDash({super.key}) extends StatefulWidget {
  /// How long the stretch takes across.
  static const period = Duration(milliseconds: 1500);

  /// Where [state]'s stretch is, for tests: 0 its end at the start of the
  /// line, 1 its start at the end.
  @visibleForTesting
  static double stretchOf(State<LoadingDash> state) =>
      (state as _LoadingDashState)._controller.value;

  @override
  State<LoadingDash> createState() => _LoadingDashState();
}

class _LoadingDashState()
    extends State<LoadingDash>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: LoadingDash.period,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 2,
      width: double.infinity,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _Dash(at: _controller.value, color: color),
          ),
        ),
      ),
    );
  }
}

/// The stretch, 40 % of the line, its leading edge moving from the line's
/// start to past its end as [at] goes from 0 to 1.
class const _Dash({required final double at, required final Color color})
    extends CustomPainter {
  static const _share = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final length = size.width * _share;
    final left = -length + (size.width + length) * at;
    final rect = Rect.fromLTWH(left, 0, length, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color,
            color.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Dash oldDelegate) =>
      at != oldDelegate.at || color != oldDelegate.color;
}
