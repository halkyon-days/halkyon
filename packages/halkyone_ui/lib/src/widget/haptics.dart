import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The lightest haptic the platform has (a clock tick on Android), where
/// the device has a motor and the system's touch feedback is on: what the
/// buttons people press most give (the developer's list, 27 Nov 2026), as
/// the navigation frame does for a tab.
void tick() => unawaited(HapticFeedback.selectionClick());

/// [onPressed] ticking first; null, a disabled button, where it is null.
VoidCallback? ticked(VoidCallback? onPressed) => onPressed == null
    ? null
    : () {
        tick();
        onPressed();
      };

/// Ticks whenever a screen of its navigator is left: by the app bar's back
/// button, Android's back gesture, iOS's swipe from the edge or anything
/// else popping it, one hook for every way back (the developer's, 27 Nov
/// 2026). Dialogs, sheets and menus closing stay silent; a sheet's close
/// button ticks itself. One per navigator, as an observer serves one.
class BackHaptics() extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && route is! PopupRoute) {
      tick();
    }
  }
}
