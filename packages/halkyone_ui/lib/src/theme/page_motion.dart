import 'package:material_ui/material_ui.dart';

/// How a page comes and goes beside the rail (`StackedPageTransitionsBuilder`),
/// shared with the frame around a screen over the tabs (`FramedScreen`), which
/// takes it over: there, the frame's tint stays where it is, fading in, and
/// only the screen's panel rises from below, a sheet laid on top (the
/// developer's, 19 Dec 2026). Not exported: halkyone_ui's own.
class PageMotionClaim() {
  /// Whether a frame below took the page's motion over, so the page itself
  /// stays put. Set as the frame is built, read as the page is painted.
  bool claimed = false;
}

/// Hands a page's motion down to a frame that takes it over.
class const PageMotion({
  /// How far the page has come, curved; 1 once there.
  required final Animation<double> come,
  required final PageMotionClaim claim,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The motion of the page around [context], for a frame to take over
  /// (setting [claim]); null outside a page that moves so.
  static PageMotion? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageMotion>();

  @override
  bool updateShouldNotify(PageMotion oldWidget) => come != oldWidget.come;
}

/// How a page rises: from a quarter of its height below, decelerating.
const pageRisesFrom = 0.25;

/// How quickly a page coming in shows: whole after a third of the way.
double pageOpacity(double come) => (come * 3).clamp(0, 1);

/// [parent] curved as pages move: decelerating as they come, and as they go.
Animation<double> pageCurve(Animation<double> parent) => CurvedAnimation(
  parent: parent,
  curve: Curves.easeOutCubic,
  reverseCurve: Curves.easeInCubic,
);

/// [parent] as it ends, for animations turned down: there at once, gone at
/// once.
class PageSnapped(@override final Animation<double> parent)
    extends Animation<double>
    with AnimationWithParentMixin<double> {
  @override
  double get value => switch (parent.status) {
    AnimationStatus.forward || AnimationStatus.completed => 1,
    AnimationStatus.reverse || AnimationStatus.dismissed => 0,
  };
}

/// Around the pages of the tabs' panel (`TintFrame` beside a rail), which
/// paints none of its own: each page is a card of its own there, so that
/// the frame's tint shows beside the one peeking out beneath another, as
/// Vaia's stack does.
class const PanePages({required super.child, super.key})
    extends InheritedWidget {
  /// Whether [context] is within the tabs' panel.
  static bool around(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PanePages>() != null;

  @override
  bool updateShouldNotify(PanePages oldWidget) => false;
}
