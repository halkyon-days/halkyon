import 'package:flutter/services.dart';
import 'package:halkyone_ui/src/layout/window_size.dart';
import 'package:halkyone_ui/src/theme/brand.dart';
import 'package:halkyone_ui/src/widget/screen_tint.dart';
import 'package:halkyone_ui/src/widget/tab_visibility.dart';
import 'package:material_ui/material_ui.dart';

/// A colour washing down from the top of a screen into its [background]:
/// cobalt on the tabs' screens and settings, the colour a person gave
/// something on its screen and every screen of it ([ScreenColor]), as Vaia
/// does. While the screen is the one in view (its tab showing, its
/// route on top), it gives the frame around it its colour too
/// ([ScreenTint]): the navigation rail takes it.
///
/// The wash starts in dark mode as a deep shade of [color] (42 % of it over
/// black, as Vaia's: cerise a maroon, cobalt a navy), in light mode as a
/// pastel tint (35 % of it over the background); less where the theme's
/// text on it would fall below WCAG AA (4.5:1), so the app bar reads on
/// every palette colour. It fades out over [extent] below the status bar
/// and stays put while the screen's content scrolls. Inside the frame's
/// panel, where the frame already carries the colour, it is half as
/// strong.
///
/// The screen's Scaffold and AppBar are transparent on top of it, the app
/// bar with [overlayStyle], since a transparent bar can't tell the status
/// bar's icons which tone they sit on. Content laid out below the app bar
/// (the Scaffold's default) never scrolls under its title.
class const TopGradient({
  /// The colour washed in; the [ScreenColor] above without.
  final Color? color,

  /// What the wash fades into: the screen's background.
  required final Color background,

  /// The screen, transparent where the wash should show.
  required final Widget child,

  /// How far below the status bar the wash reaches: far on Home, about as
  /// far as the header elsewhere.
  final double extent = 160,
  super.key,
}) extends StatefulWidget {
  /// The share of [color] over black at the top in dark mode.
  static const darkShade = 0.42;

  /// The share of [color] at the top in light mode.
  static const lightMix = 0.35;

  /// The contrast text keeps on a tone (WCAG AA).
  static const minContrast = 4.5;

  /// How far down the frame fades into the background, as a share of its
  /// height.
  static const frameFade = 0.6;

  /// How much of its strength the wash keeps inside the frame's panel.
  static const panelShare = 0.5;

  @override
  State<TopGradient> createState() => _TopGradientState();

  /// The tone at the very top for [color] over [background] in [scheme]: as
  /// much of [color] as the scheme's brightness allows ([share] of it), less
  /// until [text] (the scheme's `onSurface` without) keeps [minContrast] on
  /// it.
  static Color topTone(
    ColorScheme scheme,
    Color color,
    Color background, {
    Color? text,
    double share = 1,
  }) {
    final on = text ?? scheme.onSurface;
    final dark = scheme.brightness == Brightness.dark;
    // In dark mode a shade of the colour, faded into the background by
    // [share]; in light mode a tint of it over the background.
    final full = dark
        ? Color.lerp(const Color(0xFF000000), color, darkShade)!
        : Color.lerp(background, color, lightMix)!;
    for (var step = 0; step <= 20; step++) {
      final tone = Color.lerp(background, full, share * (1 - step / 20))!;
      if (contrast(tone, on) >= minContrast) {
        return tone;
      }
    }
    return background;
  }

  /// The frame around a panel from medium windows on (the navigation rail,
  /// the margin around the panel): [color] from the top, as strong as the
  /// rail's labels (`onSurfaceVariant`) allow, faded into the background
  /// [frameFade] of the way down.
  static LinearGradient frame(ColorScheme scheme, Color color) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0, frameFade],
        colors: [
          topTone(scheme, color, scheme.surface, text: scheme.onSurfaceVariant),
          scheme.surface,
        ],
      );

  /// The contrast ratio of [a] and [b], as WCAG defines it: 1 to 21.
  static double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final (lighter, darker) = la > lb ? (la, lb) : (lb, la);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// The status bar's style above the wash: light icons on the dark
  /// theme's deep tone, dark ones on the light theme's tint. Only the
  /// status bar's fields, as an app bar's own style has; the navigation
  /// bar stays as it is.
  static SystemUiOverlayStyle overlayStyle(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      // iOS names the bar's background instead of its icons.
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemStatusBarContrastEnforced: false,
    );
  }
}

class _TopGradientState() extends State<TopGradient> {
  /// Whether the screen is the one in view: its tab showing, its route on
  /// top.
  var _inView = false;

  /// The colour washed in: the widget's, else the screen's.
  var _color = Brand.primary;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _inView =
        TabVisibility.of(context) &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    _color = widget.color ?? ScreenColor.of(context);
    _claim();
  }

  @override
  void didUpdateWidget(TopGradient oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color ||
        oldWidget.background != widget.background) {
      _color = widget.color ?? ScreenColor.of(context);
      _claim();
    }
  }

  /// Gives the frame this screen's colour and background while it is in
  /// view, after the frame being built, as the frame is built above it.
  void _claim() {
    final tint = ScreenTintScope.maybeOf(context);
    if (tint == null || !_inView) {
      return;
    }
    final color = _color;
    final background = widget.background;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _inView) {
        tint.show(color, background: background);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // In the frame's panel, the frame carries the colour already.
    final inPanel =
        ScreenTintScope.maybeOf(context) != null &&
        context.windowSize.isAtLeastMedium;
    final top = TopGradient.topTone(
      scheme,
      _color,
      widget.background,
      share: inPanel ? TopGradient.panelShare : 1,
    );
    return ColoredBox(
      color: widget.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: MediaQuery.paddingOf(context).top + widget.extent,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [top, widget.background],
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}
