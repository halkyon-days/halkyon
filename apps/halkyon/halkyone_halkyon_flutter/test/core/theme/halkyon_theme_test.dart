import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_colors.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG's contrast ratio of two colours, from 1 (none) to 21.
double _contrast(Color a, Color b) {
  final (lighter, darker) = (
    max(a.computeLuminance(), b.computeLuminance()),
    min(a.computeLuminance(), b.computeLuminance()),
  );
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    test("$brightness: halkyone_ui's theme, with Learn's rating and starred "
        'colours beside its status colours', () {
      final theme = halkyonTheme(brightness);

      expect(theme.colorScheme, appTheme(brightness).colorScheme);
      expect(theme.extras, isA<ThemeExtras>());
      expect(
        theme.halkyonColors,
        brightness == Brightness.light
            ? HalkyonColors.light
            : HalkyonColors.dark,
      );
    });

    test("$brightness: a favourite's heart stands out from the cards, as a "
        'graphic must (3 to 1)', () {
      final theme = halkyonTheme(brightness);

      for (final surface in [
        theme.colorScheme.surface,
        theme.colorScheme.surfaceContainerLow,
      ]) {
        expect(
          _contrast(theme.halkyonColors.favourite, surface),
          greaterThanOrEqualTo(3),
        );
      }
    });
  }
}
