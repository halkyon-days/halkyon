import 'package:material_ui/material_ui.dart';

/// Who holds the navigation bar away below medium windows (the developer's
/// review, 7 Nov 2026): a phone's Plan over the hours' foot, its rows
/// dragged onto them, so it can't be a modal sheet, yet the bar floated
/// over its tasks. Held by anyone, the bar steps aside; released by all,
/// it comes back. `MyrmexShell` keeps it, and [NavigationBarHoldScope] hands
/// it down.
class NavigationBarHold() extends ChangeNotifier {
  final _holders = <Object>{};
  bool _disposed = false;

  /// Whether anyone holds the bar away.
  bool get held => _holders.isNotEmpty;

  /// [holder] holds the bar away, or no longer where [hold] is false.
  void set(Object holder, {required bool hold}) {
    if (_disposed) {
      return;
    }
    final changed = hold ? _holders.add(holder) : _holders.remove(holder);
    if (changed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Hands [notifier] down to the tabs.
class const NavigationBarHoldScope({
  required final NavigationBarHold notifier,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The hold above [context], if any; nothing rebuilds as it changes.
  static NavigationBarHold? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NavigationBarHoldScope>()?.notifier;

  @override
  bool updateShouldNotify(NavigationBarHoldScope oldWidget) =>
      notifier != oldWidget.notifier;
}
