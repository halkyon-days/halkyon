import 'package:material_ui/material_ui.dart';

/// Where content will stand once it has loaded: a block in the theme's
/// muted colour, [width] by [height] (as wide as it may be where null),
/// with corners of [radius]. Inside a [Shimmer], a light band sweeps
/// across it.
class const SkeletonBox({
  final double? width,
  final double? height,
  final double radius = 6,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width ?? double.infinity,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

/// A light band sweeping across the [SkeletonBox]es in [child] every
/// 1.4 seconds, while a list loads (decided 2026-11-01, as Vaia shows its
/// library loading, over a spinner); still where the system asks for no
/// animations.
class const Shimmer({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState()
    extends State<Shimmer>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    final scheme = Theme.of(context).colorScheme;
    final base = scheme.surfaceContainerHighest;
    final light = Color.lerp(base, scheme.surface, 0.6)!;
    return AnimatedBuilder(
      animation: _sweep,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        // Painted over the boxes alone, where they are.
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          colors: [base, light, base],
          stops: const [0.35, 0.5, 0.65],
          transform: _Slide(_sweep.value),
        ).createShader(bounds),
        child: child,
      ),
    );
  }
}

/// Moves a gradient from one side of its bounds, at 0, past the other,
/// at 1.
final class const _Slide(final double value) extends GradientTransform {
  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final sign = textDirection == TextDirection.rtl ? -1 : 1;
    return Matrix4.translationValues(
      sign * (value * 2 - 1) * bounds.width,
      0,
      0,
    );
  }
}
