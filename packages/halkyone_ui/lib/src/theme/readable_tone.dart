import 'package:halkyone_ui/src/theme/palette_color.dart';
import 'package:halkyone_ui/src/widget/top_gradient.dart';
import 'package:material_ui/material_ui.dart';

/// [color] as text and icons on every one of [on] in a theme of
/// [brightness], at [minContrast] at least (WCAG AA for text): a palette
/// colour starts from its own text tone (its outline in light mode, its
/// fill in dark, as Todo's dates take it), any other colour from itself,
/// then darkens towards black in light mode, lightens towards white in
/// dark, only as far as it must.
Color readableTone(
  Color color, {
  required Brightness brightness,
  required List<Color> on,
  double minContrast = TopGradient.minContrast,
}) {
  final dark = brightness == Brightness.dark;
  final palette = PaletteColor.values
      .where((palette) => palette.background == color)
      .firstOrNull;
  final start = switch (palette) {
    final palette? => dark ? palette.background : palette.outline,
    null => color,
  };
  final end = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
  for (var step = 0; step <= 40; step++) {
    final tone = Color.lerp(start, end, step / 40)!;
    if (on.every(
      (surface) => TopGradient.contrast(tone, surface) >= minContrast,
    )) {
      return tone;
    }
  }
  return end;
}
