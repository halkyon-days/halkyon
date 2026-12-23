import 'package:material_ui/material_ui.dart';

/// Halkyon's brand colours, taken from the kingfisher of its icon, the same
/// in every Halkyon app.
abstract final class Brand() {
  /// Cobalt blue: the primary colour, recurring across the icon's gradients.
  static const Color primary = Color(0xFF273EB2);

  /// Deep copper orange: the accent, a warm contrast to the cobalt. Set as
  /// the colour scheme's tertiary, so it stays this exact orange instead of
  /// one derived from the cobalt.
  static const Color accent = Color(0xFFC44800);
}
