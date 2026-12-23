import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_colors.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Halkyon's theme for [brightness]: halkyone_ui's `appTheme`, every
/// Halkyon app's, with Learn's own colours ([HalkyonColors]) beside its
/// extras.
ThemeData halkyonTheme(Brightness brightness) => appTheme(
  brightness,
  extensions: [
    switch (brightness) {
      Brightness.light => HalkyonColors.light,
      Brightness.dark => HalkyonColors.dark,
    },
  ],
);
