import 'package:halkyone_ui/src/layout/window_size.dart';
import 'package:halkyone_ui/src/theme/app_fonts.dart';
import 'package:halkyone_ui/src/theme/app_primary.dart';
import 'package:halkyone_ui/src/theme/brand.dart';
import 'package:halkyone_ui/src/theme/stacked_pages.dart';
import 'package:halkyone_ui/src/theme/theme_extras.dart';
import 'package:material_ui/material_ui.dart';

/// A Halkyon app's theme for [brightness]: Material 3 with a hand-authored
/// colour scheme around the app's own colour ([primary], cobalt unless
/// named; ADR 0045, D18) and copper, errors a true red (D19), Halkyon's font
/// ([appFontFamily]), [ThemeExtras], the [primary] itself and the app's own
/// [extensions] beside them, the current style of progress indicators,
/// Material 3 Expressive's shorter navigation bar, snack bars floating
/// above it ([FittedSnackBars]), and in dark mode filled and floating
/// buttons in the app's deep shade itself ([filledIconButtonStyle] for
/// filled icon buttons).
ThemeData appTheme(
  Brightness brightness, {
  AppPrimary primary = AppPrimary.cobalt,
  Iterable<ThemeExtension<dynamic>> extensions = const [],
}) {
  final theme = _baseTheme(brightness, primary, extensions);
  return theme.copyWith(navigationBarTheme: _flexibleNavigationBar(theme));
}

/// Material 3 Expressive's flexible navigation bar, which Flutter's Material
/// library doesn't have yet (checked with v1.6.0): 64 dp high instead of 80,
/// the label of the tab in view in the secondary colour (the tokens of
/// Compose's `ShortNavigationBar`). Its pill stays Flutter's, 64 dp wide
/// rather than the 56 dp the tokens give, as Flutter fixes it.
NavigationBarThemeData _flexibleNavigationBar(ThemeData theme) {
  final scheme = theme.colorScheme;
  final label = theme.textTheme.labelMedium;
  return NavigationBarThemeData(
    height: 64,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => label?.copyWith(
        color: states.contains(WidgetState.disabled)
            ? scheme.onSurfaceVariant.withValues(alpha: 0.38)
            : states.contains(WidgetState.selected)
            ? scheme.secondary
            : scheme.onSurfaceVariant,
      ),
    ),
  );
}

ThemeData _baseTheme(
  Brightness brightness,
  AppPrimary primary,
  Iterable<ThemeExtension<dynamic>> extensions,
) => ThemeData(
  useMaterial3: true,
  fontFamily: appFontFamily,
  fontFamilyFallback: appFontFallback,
  colorScheme: switch (brightness) {
    Brightness.light => _lightScheme(primary),
    Brightness.dark => _darkScheme(primary),
  },
  // Rounded ends, a gap in the track and a stop indicator, instead of the
  // older style. `false` is the only way to opt in so far; the flag is
  // deprecated because it will become the default.
  // ignore: deprecated_member_use
  progressIndicatorTheme: const ProgressIndicatorThemeData(year2023: false),
  // App bars stay flat when content scrolls under them: the tint and shadow
  // Material 3 adds flicker as an overscroll crosses the edge again and
  // again (Flutter issue 124296), and the app reads flat throughout.
  appBarTheme: const AppBarThemeData(
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
  ),
  // Beside the rail or the sidebar, pages rise from below as Vaia's; phones
  // keep their platform's (the developer's, 18 Dec 2026).
  pageTransitionsTheme: PageTransitionsTheme(
    builders: {
      for (final platform in TargetPlatform.values)
        platform: const StackedPageTransitionsBuilder(),
    },
  ),
  // Floating, as Material 3 places snack bars: above the navigation bar
  // rather than across the window's foot beneath it, in Material 3's
  // inverse colours and corners (4 dp); 16 in from the sides and 8 above
  // the bar. Flutter's default is the fixed snack bar of Material 2.
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    insetPadding: EdgeInsets.fromLTRB(16, 8, 16, 8),
  ),
  // In dark mode the primary colour is the app's colour lightened, readable
  // as text and thin marks on the dark surfaces (links, tabs, switches); a
  // filled button or a floating one in it glared, bright beside everything
  // else. They are its deep shade itself, white on it (the developer's
  // review, 9 Nov 2026), as in light mode; disabled, Material's own.
  filledButtonTheme: switch (brightness) {
    Brightness.light => null,
    Brightness.dark => FilledButtonThemeData(style: _deepFill(primary)),
  },
  floatingActionButtonTheme: switch (brightness) {
    Brightness.light => null,
    Brightness.dark => FloatingActionButtonThemeData(
      backgroundColor: primary.deep,
      foregroundColor: _white,
    ),
  },
  extensions: [
    switch (brightness) {
      Brightness.light => ThemeExtras.light,
      Brightness.dark => ThemeExtras.dark,
    },
    primary,
    ...extensions,
  ],
);

// The colour schemes are written by hand rather than derived from the cobalt
// seed, so that the whole interface, surfaces and neutrals included, reads as
// one family with the picker palette (PaletteColor) instead of Material's
// grey with vivid chips on top. The chromatic roles: primary the app's own
// colour (AppPrimary: cobalt, Myrmex's strawberry), secondary slate blue (a
// livelier blue for the rarely used role), tertiary copper (the warm
// accent), error a true red (ADR 0045, D19: cerise, the error until then,
// lay a few degrees from strawberry; Material's red in light mode, and in
// dark mode a saturated one rather than Material's pale salmon, as Proton's
// dark themes keep theirs, which stays apart from strawberry's light
// shade). The neutrals carry a cool, cobalt-tinted undertone in every app:
// near-white blues in light mode, a deep navy-slate in dark mode. `fromSeed`
// still fills the roles the interface rarely shows (shadow, scrim, the fixed
// colours).

const _white = Color(0xFFFFFFFF);

/// The app's deep shade itself, white on it, but where disabled: Material's
/// own there.
ButtonStyle _deepFill(AppPrimary primary) => ButtonStyle(
  backgroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.disabled) ? null : primary.deep,
  ),
  foregroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.disabled) ? null : _white,
  ),
);

/// A filled icon button's style (`IconButton.filled(style: …)`), as
/// [appTheme] gives filled buttons: in dark mode the app's deep shade
/// itself, white on it; none in light mode, where the primary colour is
/// that shade already. Filled icon buttons take no theme of their own: the
/// icon buttons' theme is every icon button's, the plain ones' too.
ButtonStyle? filledIconButtonStyle(BuildContext context) =>
    switch (Theme.of(context).brightness) {
      Brightness.light => null,
      Brightness.dark => _deepFill(AppPrimary.of(context)),
    };

ColorScheme _lightScheme(AppPrimary primary) =>
    ColorScheme.fromSeed(
      seedColor: primary.deep,
      tertiary: Brand.accent,
    ).copyWith(
      primary: primary.deep,
      onPrimary: _white,
      primaryContainer: primary.container,
      onPrimaryContainer: primary.onContainer,
      secondary: const Color(0xFF415DF0),
      onSecondary: _white,
      secondaryContainer: const Color(0xFFE1E5FB),
      onSecondaryContainer: const Color(0xFF101A66),
      tertiary: Brand.accent,
      onTertiary: _white,
      tertiaryContainer: const Color(0xFFFFDCC9),
      onTertiaryContainer: const Color(0xFF481500),
      error: const Color(0xFFB3261E),
      onError: _white,
      errorContainer: const Color(0xFFF9DEDC),
      onErrorContainer: const Color(0xFF410E0B),
      surface: const Color(0xFFF7F9FF),
      onSurface: const Color(0xFF191B24),
      onSurfaceVariant: const Color(0xFF474B5C),
      surfaceDim: const Color(0xFFD6DDF0),
      surfaceBright: const Color(0xFFF8FAFF),
      surfaceContainerLowest: _white,
      surfaceContainerLow: const Color(0xFFEDF1FC),
      surfaceContainer: const Color(0xFFE3E9F8),
      surfaceContainerHigh: const Color(0xFFD8E0F3),
      surfaceContainerHighest: const Color(0xFFCDD7EF),
      outline: const Color(0xFF757A8C),
      outlineVariant: const Color(0xFFC4CADB),
      inverseSurface: const Color(0xFF2D2F3B),
      onInverseSurface: const Color(0xFFEEF1FB),
      inversePrimary: primary.light,
      surfaceTint: primary.deep,
    );

ColorScheme _darkScheme(AppPrimary primary) =>
    ColorScheme.fromSeed(
      seedColor: primary.deep,
      brightness: Brightness.dark,
      tertiary: Brand.accent,
    ).copyWith(
      primary: primary.light,
      onPrimary: primary.onLight,
      primaryContainer: primary.darkContainer,
      onPrimaryContainer: primary.onDarkContainer,
      secondary: const Color(0xFFB7C0F7),
      onSecondary: const Color(0xFF14225E),
      secondaryContainer: const Color(0xFF2E3C9E),
      onSecondaryContainer: const Color(0xFFE3E7FD),
      tertiary: const Color(0xFFFFB694),
      onTertiary: const Color(0xFF5A1E00),
      tertiaryContainer: const Color(0xFF9A3600),
      onTertiaryContainer: const Color(0xFFFFDCC9),
      error: const Color(0xFFFF6B5E),
      onError: const Color(0xFF3B0905),
      errorContainer: const Color(0xFF5C1712),
      onErrorContainer: const Color(0xFFFFDAD5),
      surface: const Color(0xFF131520),
      onSurface: const Color(0xFFE5E7F2),
      onSurfaceVariant: const Color(0xFFC0C4D6),
      surfaceDim: const Color(0xFF131520),
      surfaceBright: const Color(0xFF363948),
      surfaceContainerLowest: const Color(0xFF0D0F18),
      surfaceContainerLow: const Color(0xFF191C2A),
      surfaceContainer: const Color(0xFF1D2130),
      surfaceContainerHigh: const Color(0xFF272B3C),
      surfaceContainerHighest: const Color(0xFF323648),
      outline: const Color(0xFF8A8FA3),
      outlineVariant: const Color(0xFF434862),
      inverseSurface: const Color(0xFFE5E7F2),
      onInverseSurface: const Color(0xFF1D2130),
      inversePrimary: primary.deep,
      surfaceTint: primary.light,
    );

/// Snack bars no wider than [maxWidth] from medium windows on, centred,
/// rather than across the whole window; below, the theme's margins keep
/// them in from the window's sides. Around the app's navigator
/// (`MaterialApp.builder`), since the theme can't know the window.
class const FittedSnackBars({required final Widget child, super.key})
    extends StatelessWidget {
  /// How wide a snack bar is at most, from medium windows on.
  static const maxWidth = 560.0;

  /// The same widgets above [child] in every window, only the theme in
  /// them changing: a widget added or left out above it as the window
  /// crosses a size would build the app's navigator, and every screen in
  /// it, anew.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: context.windowSize.isAtLeastMedium
          ? theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(width: maxWidth),
            )
          : theme,
      child: child,
    );
  }
}
