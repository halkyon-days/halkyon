import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// A wave over the navigation bar: which destination it spreads from, and
/// which tap sent it (`serial` counts them, so a tap on the same destination
/// as the last sends another).
typedef NavigationWave = ({int index, int serial});

/// The navigation bar at the window's foot, flush with its edges, as
/// Material 3 Expressive keeps it (decided 7 Nov 2026 by the developer, in
/// place of a bar floating above the foot): [bar] across the whole width,
/// on the theme's own colour and in its height (64 dp, `appTheme`), running
/// on beneath the system's bar as Material's does, its top corners rounded
/// by [cornerRadius], the screen showing through them. Right above it, a
/// fade [fadeHeight] high into [background], the screen's own, so that what
/// scrolls on beneath the bar fades out rather than being cut off; taps
/// pass through it to the screen.
///
/// A [wave] in [accent], the colour of the screen in view, spreads over
/// the bar from the destination tapped and fades, over [waveDuration],
/// behind the destinations (decided by the developer 8 Nov 2026, after
/// trying the variants on a phone).
class const FlushNavigationBar({
  /// The bar: a [NavigationBar] without a background or elevation of its
  /// own, which this paints beneath the wave.
  required final Widget bar,

  /// The background of the screen in view, which the fade ends in.
  required final Color background,

  /// The colour of the screen in view, the wave's.
  required final Color accent,

  /// How many destinations the bar has, for where the wave starts.
  required final int destinationCount,

  /// The latest wave; none while null.
  final NavigationWave? wave,

  /// What stands above the bar while it matters (Taygete's recording under
  /// way), on [background], below the fade; none while null.
  final Widget? status,

  /// Whether this paints the fade; where not, the screen in view paints it
  /// itself beneath its floating button (`FrameFade`), and its room stays.
  final bool fades = true,
  super.key,
}) extends StatelessWidget {
  /// How high the fade above the bar is.
  static const fadeHeight = 32.0;

  /// How long a wave takes.
  static const waveDuration = Duration(milliseconds: 1200);

  /// How round the bar's top corners are.
  static const cornerRadius = 20.0;

  /// The bar's own colour beneath the wave: Material 3's, as the bar would
  /// paint itself, whatever the screen's colour.
  static Color surfaceOf(BuildContext context) =>
      NavigationBarTheme.of(context).backgroundColor ??
      Theme.of(context).colorScheme.surfaceContainer;

  /// The fade above the bar, for tests to find, wherever it is painted.
  static const fadeKey = Key('flush-navigation-bar-fade');

  /// The fade, [fadeHeight] high, from see-through into [background]; taps
  /// pass through it.
  static Widget fadeInto(Color background) => IgnorePointer(
    child: DecoratedBox(
      key: fadeKey,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // From the background itself, see-through: transparent black
          // would grey the fade on its way.
          colors: [background.withValues(alpha: 0), background],
        ),
      ),
      child: const SizedBox(height: fadeHeight),
    ),
  );

  /// The bar's clip, which rounds its corners, for tests to find.
  static const barKey = Key('flush-navigation-bar');

  /// The wave while it runs, for tests to find.
  static const waveKey = Key('flush-navigation-bar-wave');

  /// How much of the window's foot the content of [context] leaves room
  /// for at its end: the system's own bar (a phone's gesture bar or
  /// buttons), and the navigation bar with its fade above it where the
  /// frame's bar is (a Scaffold extending its body beneath its bar says so
  /// in its body's bottom padding).
  static double coverOf(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fades) fadeInto(background) else const SizedBox(height: fadeHeight),
        if (status != null)
          ColoredBox(
            color: background,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: status,
            ),
          ),
        ClipRRect(
          key: barKey,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(cornerRadius),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(color: surfaceOf(context)),
              ),
              Positioned.fill(
                child: _WaveLayer(
                  wave: wave,
                  color: accent,
                  count: destinationCount,
                ),
              ),
              bar,
            ],
          ),
        ),
      ],
    );
  }
}

/// The wave while it runs, painted over the bar's colour and beneath its
/// destinations; nothing between waves.
class const _WaveLayer({
  required final NavigationWave? wave,
  required final Color color,
  required final int count,
}) extends StatefulWidget {
  @override
  State<_WaveLayer> createState() => _WaveLayerState();
}

class _WaveLayerState()
    extends State<_WaveLayer>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: FlushNavigationBar.waveDuration,
  )..addStatusListener((_) => setState(() {}));

  @override
  void didUpdateWidget(_WaveLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wave != null && widget.wave != oldWidget.wave) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wave = widget.wave;
    if (wave == null || !_controller.isAnimating) {
      return const SizedBox.shrink();
    }
    final padding = MediaQuery.paddingOf(context);
    return IgnorePointer(
      child: CustomPaint(
        key: FlushNavigationBar.waveKey,
        painter: _WavePainter(
          progress: _controller,
          color: widget.color,
          dark: Theme.of(context).brightness == Brightness.dark,
          index: wave.index,
          count: widget.count,
          // The bar's own height, above the system's bar.
          barHeight: NavigationBarTheme.of(context).height ?? 80,
          left: padding.left,
          right: padding.right,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// A radial glow from the centre of destination [index] of [count]: [color]
/// solid to 35 % of its radius, gone at 70 %, growing to cover the bar
/// (easing out, `cubic(.2, .7, .2, 1)`) while it fades, from half its
/// strength in dark mode and a third in light.
class _WavePainter({
  /// How far the wave has come, 0 to 1.
  required final Animation<double> progress,
  required final Color color,
  required final bool dark,
  required final int index,
  required final int count,
  required final double barHeight,
  required final double left,
  required final double right,
}) extends CustomPainter {
  this : super(repaint: progress);

  /// How the wave grows.
  static const growth = Cubic(0.2, 0.7, 0.2, 1);

  /// How much of the radius is solid, and where it is gone.
  static const solid = 0.35;
  static const gone = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final width = size.width - left - right;
    final centre = Offset(
      left + width * (index + 0.5) / math.max(count, 1),
      math.min(barHeight, size.height) / 2,
    );
    // Far enough that its edge, at [gone], passes the bar's far corner.
    final far = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((corner) => (corner - centre).distance).reduce(math.max);
    final radius = growth.transform(t) * far / gone;
    if (radius <= 0) {
      return;
    }
    final (start, middle) = dark ? (0.5, 0.32) : (0.35, 0.22);
    final opacity = t < 0.45
        ? lerpDouble(start, middle, t / 0.45)!
        : lerpDouble(middle, 0, (t - 0.45) / 0.55)!;
    final shown = color.withValues(alpha: opacity);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [shown, shown, color.withValues(alpha: 0)],
        stops: const [0, solid, gone],
      ).createShader(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dark != dark ||
      oldDelegate.index != index ||
      oldDelegate.count != count ||
      oldDelegate.barHeight != barHeight ||
      oldDelegate.left != left ||
      oldDelegate.right != right;
}
