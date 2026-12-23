import 'package:material_ui/material_ui.dart';

/// Material 3's window size classes, by width in logical pixels: compact
/// below 600, medium to 840, expanded to 1200, large to 1600, extra large
/// beyond.
///
/// Layouts branch on two of the lines: from medium on, navigation is a rail
/// at the side instead of a bar at the bottom; from expanded on, the layout
/// is a desktop one (sheets open as dialogs, a screen may show two
/// columns). Expanded rather than medium for the latter because medium
/// windows are mostly tablets, used by touch, and expanded ones mostly
/// desktops.
enum WindowSize {
  compact,
  medium,
  expanded,
  large,
  extraLarge;

  /// The class of a window [width] wide.
  factory fromWidth(double width) => switch (width) {
    < 600 => compact,
    < 840 => medium,
    < 1200 => expanded,
    < 1600 => large,
    _ => extraLarge,
  };

  /// Whether navigation is a rail rather than a bottom bar.
  bool get isAtLeastMedium => index >= medium.index;

  /// Whether the layout is a desktop one.
  bool get isAtLeastExpanded => index >= expanded.index;
}

/// `context.windowSize`: the class of the window [BuildContext] is in.
extension WindowSizeOf on BuildContext {
  /// Rebuilds the caller when the window's width changes.
  WindowSize get windowSize =>
      WindowSize.fromWidth(MediaQuery.sizeOf(this).width);
}
