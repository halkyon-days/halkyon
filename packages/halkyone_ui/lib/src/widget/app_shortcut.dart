import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_ui/src/widget/tab_visibility.dart';
import 'package:material_ui/material_ui.dart';

/// A screen's keyboard shortcut, [activator] calling [onPressed] (the
/// developer's, 27 Nov 2026: Ctrl+K opens a list's search, Ctrl+J the
/// assistant). Heard whatever has the focus, as a menu's shortcut is,
/// rather than only within [child]'s focus, but only while [child]'s screen
/// is the one in view: its route on top of every navigator it lies in and
/// its tab showing ([TabVisibility]); and never while a field is written
/// in, whose keys are its own. None while [onPressed] is null.
class const AppShortcut({
  required final ShortcutActivator activator,
  required final VoidCallback? onPressed,
  required final Widget child,

  /// Whether it acts while a field is written in too, as one opening and
  /// closing what holds that field does.
  final bool whileWriting = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<AppShortcut> createState() => _AppShortcutState();
}

class _AppShortcutState() extends State<AppShortcut> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    final onPressed = widget.onPressed;
    if (onPressed == null ||
        !mounted ||
        event is! KeyDownEvent ||
        !widget.activator.accepts(event, HardwareKeyboard.instance) ||
        !TabVisibility.of(context) ||
        !isInView(context) ||
        (isWriting() && !widget.whileWriting)) {
      return false;
    }
    onPressed();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Whether [context]'s route is on top of its navigator, and the route
/// holding that navigator on top of its own, up to the app's: nothing
/// pushed over it, no dialog or sheet.
bool isInView(BuildContext context) {
  var route = ModalRoute.of(context);
  while (route != null) {
    if (!route.isCurrent) {
      return false;
    }
    final navigator = route.navigator;
    if (navigator == null || !navigator.mounted) {
      return true;
    }
    final outer = ModalRoute.of(navigator.context);
    if (identical(outer, route)) {
      return true;
    }
    route = outer;
  }
  return true;
}

/// Whether a text field has the focus, whose keys are its own.
bool isWriting() {
  final focused = FocusManager.instance.primaryFocus?.context;
  return focused != null &&
      (focused.widget is EditableText ||
          focused.findAncestorWidgetOfExactType<EditableText>() != null);
}

/// [key] with the platform's primary modifier: Cmd on Apple's systems,
/// Ctrl elsewhere, as Ctrl+K reads Cmd+K on a Mac.
SingleActivator primaryShortcut(LogicalKeyboardKey key) =>
    switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => SingleActivator(
        key,
        meta: true,
      ),
      _ => SingleActivator(key, control: true),
    };
