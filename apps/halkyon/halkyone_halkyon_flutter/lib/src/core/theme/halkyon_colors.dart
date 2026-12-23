import 'package:material_ui/material_ui.dart';

/// Halkyon's own colours beside halkyone_ui's `ThemeExtras`: the four
/// FSRS ratings, which colour the study screen's rating buttons, and a
/// favourite's heart.
final class const HalkyonColors({
  /// "Again": the card was forgotten.
  required final Color fsrsAgain,

  /// "Hard".
  required final Color fsrsHard,

  /// "Good".
  required final Color fsrsGood,

  /// "Easy".
  required final Color fsrsEasy,

  /// A favourite studyset's heart (the developer's, 16 Nov 2026: a heart
  /// in place of a star, pink-red, kept apart from the errors' true red).
  required final Color favourite,
}) extends ThemeExtension<HalkyonColors> {
  /// On light surfaces.
  static const light = HalkyonColors(
    fsrsAgain: Color(0xFFEC3E7C),
    fsrsHard: Color(0xFFF78400),
    fsrsGood: Color(0xFF3CBB3A),
    fsrsEasy: Color(0xFF179FD9),
    // Dark enough to stand out from light surfaces as a graphic must
    // (WCAG: 3 to 1).
    favourite: Color(0xFFD81B60),
  );

  /// On dark surfaces. The rating colours stay: they fill large buttons,
  /// where they read well in both modes.
  static const dark = HalkyonColors(
    fsrsAgain: Color(0xFFEC3E7C),
    fsrsHard: Color(0xFFF78400),
    fsrsGood: Color(0xFF3CBB3A),
    fsrsEasy: Color(0xFF179FD9),
    favourite: Color(0xFFF48FB1),
  );

  @override
  HalkyonColors copyWith({
    Color? fsrsAgain,
    Color? fsrsHard,
    Color? fsrsGood,
    Color? fsrsEasy,
    Color? favourite,
  }) => HalkyonColors(
    fsrsAgain: fsrsAgain ?? this.fsrsAgain,
    fsrsHard: fsrsHard ?? this.fsrsHard,
    fsrsGood: fsrsGood ?? this.fsrsGood,
    fsrsEasy: fsrsEasy ?? this.fsrsEasy,
    favourite: favourite ?? this.favourite,
  );

  @override
  HalkyonColors lerp(HalkyonColors? other, double t) {
    if (other == null) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return HalkyonColors(
      fsrsAgain: mix(fsrsAgain, other.fsrsAgain),
      fsrsHard: mix(fsrsHard, other.fsrsHard),
      fsrsGood: mix(fsrsGood, other.fsrsGood),
      fsrsEasy: mix(fsrsEasy, other.fsrsEasy),
      favourite: mix(favourite, other.favourite),
    );
  }
}

/// `Theme.of(context).halkyonColors`.
extension HalkyonColorsOf on ThemeData {
  /// This theme's [HalkyonColors]; every theme from `halkyonTheme` has them.
  HalkyonColors get halkyonColors => extension<HalkyonColors>()!;
}
