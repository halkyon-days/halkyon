import 'package:halkyone_ui/src/theme/brand.dart';
import 'package:material_ui/material_ui.dart';

/// The colour of the screen in view, for the frame around the tabs to take
/// (as Vaia does): from medium windows on, the navigation rail and the
/// margin around the content panel show it, maroon beside something a
/// person made cerise, cobalt elsewhere. A screen with a `TopGradient` claims
/// its colour while it is the one in view; cobalt until one does. On phones,
/// its background is the one the screens fade into above the navigation
/// bar (`FlushNavigationBar`).
class ScreenTint() extends ChangeNotifier {
  Color _color = Brand.primary;
  Color? _background;

  /// The colour claimed last.
  Color get color => _color;

  /// The background claimed last; none before a screen claims one.
  Color? get background => _background;

  /// Shows [color] and [background] from now on.
  void show(Color color, {required Color background}) {
    if (color != _color || background != _background) {
      _color = color;
      _background = background;
      notifyListeners();
    }
  }
}

/// Hands the [ScreenTint] of the frame around the tabs down to their screens.
class const ScreenTintScope({
  required super.notifier,
  required super.child,
  super.key,
}) extends InheritedNotifier<ScreenTint> {
  /// The tint above [context], without depending on its changes: for a screen
  /// that claims it; null outside the tabs.
  static ScreenTint? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ScreenTintScope>()?.notifier;
}

/// The colour of the screens below it: the colour a person gave something
/// (a collection, a list), or that of the nearest one above it, for every
/// screen of it, as Vaia carries a set's colour; cobalt without.
class const ScreenColor({
  /// The colour.
  required final Color color,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The colour above [context]; cobalt where none is.
  static Color of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScreenColor>()?.color ??
      Brand.primary;

  @override
  bool updateShouldNotify(ScreenColor oldWidget) => color != oldWidget.color;
}
