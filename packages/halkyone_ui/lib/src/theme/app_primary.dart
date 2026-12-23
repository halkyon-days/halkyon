import 'package:halkyone_ui/src/theme/brand.dart';
import 'package:material_ui/material_ui.dart';

/// An app's own colour, its theme's primary role (Halkyon Days' ADR 0045,
/// D18): its buttons, links, switches, the add and voice buttons. Halkyon,
/// Taygete and Enhydra are cobalt ([cobalt]), Myrmex strawberry
/// ([strawberry]). The rest of the scheme, its neutrals, slate blue and
/// copper, is every app's.
final class const AppPrimary({
  /// The deep shade, white on it: light mode's primary colour, and in both
  /// modes the fill of filled and floating buttons.
  required final Color deep,

  /// Light mode's container, a pale tint (the chosen tab's pill, chips).
  required final Color container,

  /// What is on [container].
  required final Color onContainer,

  /// Dark mode's primary colour: a light shade, readable as text and thin
  /// marks on the dark surfaces, where the deep one glares as a fill only.
  required final Color light,

  /// What is on [light].
  required final Color onLight,

  /// Dark mode's container.
  required final Color darkContainer,

  /// What is on [darkContainer].
  required final Color onDarkContainer,
}) extends ThemeExtension<AppPrimary> {
  /// Halkyon's cobalt, every app's until ADR 0045 gave Myrmex its own.
  static const cobalt = AppPrimary(
    deep: Brand.primary,
    container: Color(0xFFDFE2F9),
    onContainer: Color(0xFF0A175C),
    light: Color(0xFFAEB9FF),
    onLight: Color(0xFF0A1668),
    darkContainer: Color(0xFF1E2E8C),
    onDarkContainer: Color(0xFFDFE2F9),
  );

  /// Myrmex's strawberry (D18, the developer's choice of 13 Nov 2026):
  /// deeper than the palette's (#EC3E7C, too light for white on it or for
  /// text on white), as cobalt's deep shade is.
  static const strawberry = AppPrimary(
    deep: Color(0xFFC21E5C),
    container: Color(0xFFFFD9E3),
    onContainer: Color(0xFF3F0018),
    light: Color(0xFFFFB1C9),
    onLight: Color(0xFF5E1133),
    darkContainer: Color(0xFF5C1130),
    onDarkContainer: Color(0xFFFFD9E3),
  );

  /// The app's colour in [context]'s theme; cobalt in a theme not made by
  /// `appTheme`.
  static AppPrimary of(BuildContext context) =>
      Theme.of(context).extension<AppPrimary>() ?? cobalt;

  @override
  AppPrimary copyWith({
    Color? deep,
    Color? container,
    Color? onContainer,
    Color? light,
    Color? onLight,
    Color? darkContainer,
    Color? onDarkContainer,
  }) => AppPrimary(
    deep: deep ?? this.deep,
    container: container ?? this.container,
    onContainer: onContainer ?? this.onContainer,
    light: light ?? this.light,
    onLight: onLight ?? this.onLight,
    darkContainer: darkContainer ?? this.darkContainer,
    onDarkContainer: onDarkContainer ?? this.onDarkContainer,
  );

  @override
  AppPrimary lerp(AppPrimary? other, double t) {
    if (other == null) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPrimary(
      deep: mix(deep, other.deep),
      container: mix(container, other.container),
      onContainer: mix(onContainer, other.onContainer),
      light: mix(light, other.light),
      onLight: mix(onLight, other.onLight),
      darkContainer: mix(darkContainer, other.darkContainer),
      onDarkContainer: mix(onDarkContainer, other.onDarkContainer),
    );
  }
}
