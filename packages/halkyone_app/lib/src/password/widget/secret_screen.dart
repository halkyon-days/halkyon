import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the window's content out of screenshots, screen recordings and
/// the system's view of recent apps while something secret shows (the
/// recovery phrase, recovery codes, an authenticator's key), held as each
/// shows and released as it goes.
abstract interface class ScreenGuard() {
  /// One more secret shows.
  Future<void> hold();

  /// One secret less shows.
  Future<void> release();
}

/// [ScreenGuard] through the app's window, which each app's runner keeps
/// out while any is held, counting them, as several may show at once:
/// Android's `FLAG_SECURE` (`ScreenGuard.kt` in its `MainActivity`), macOS's
/// `sharingType = .none` (`MainFlutterWindow.swift`) and Windows'
/// `WDA_EXCLUDEFROMCAPTURE` (`flutter_window.cpp`; from Windows 10 2004 on).
/// Nothing to ask elsewhere: iOS has no such flag (its app switcher's
/// picture is covered by [SecretScreen] instead), and Linux's desktops
/// none either.
class const PlatformScreenGuard({final bool? asks}) implements ScreenGuard {
  /// The channel each app's window answers.
  static const channel = MethodChannel('one.halky/screen_guard');

  /// Whether the app's window on [platform] answers [channel].
  static bool asksOn(TargetPlatform platform) => switch (platform) {
    TargetPlatform.android ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => true,
    TargetPlatform.iOS ||
    TargetPlatform.linux ||
    TargetPlatform.fuchsia => false,
  };

  bool get _asks => asks ?? asksOn(defaultTargetPlatform);

  @override
  Future<void> hold() => _ask('hold');

  @override
  Future<void> release() => _ask('release');

  Future<void> _ask(String method) async {
    if (!_asks) {
      return;
    }
    try {
      await channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // An app without the channel: nothing kept out.
    } on PlatformException {
      // A window that won't take the flag: nothing kept out.
    }
  }
}

/// [child], something secret, kept out of screenshots and recent apps while
/// it shows ([guard]); and where [coversWhenAway] (iOS, whose app switcher
/// shows a picture of the app taken as it leaves), covered while the app
/// isn't in front.
class const SecretScreen({
  required final Widget child,
  final ScreenGuard guard = const PlatformScreenGuard(),

  /// Whether it covers [child] while the app isn't in front; by default on
  /// iOS alone. Not on desktops, where a window loses focus whenever the
  /// person turns to another (to type a code into a password manager), nor
  /// on Android, whose flag keeps it out already.
  final bool? coversWhenAway,
  super.key,
}) extends StatefulWidget {
  /// The cover, found by tests.
  static const coverKey = Key('secret-screen-cover');

  @override
  State<SecretScreen> createState() => _SecretScreenState();
}

class _SecretScreenState() extends State<SecretScreen> {
  late final AppLifecycleListener _lifecycle;
  var _away = false;

  @override
  void initState() {
    super.initState();
    widget.guard.hold();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        final away = state != AppLifecycleState.resumed;
        if (away != _away && mounted) {
          setState(() => _away = away);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.guard.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    // Always the stack, the cover in it only while away: [child] keeps its
    // place in the tree, so a field in it keeps its focus and what the
    // keyboard was composing as the app goes and comes back (the short
    // reading's L4); laid out as without it.
    fit: StackFit.passthrough,
    children: [
      widget.child,
      if (_away && (widget.coversWhenAway ?? (!kIsWeb && Platform.isIOS)))
        Positioned.fill(
          key: SecretScreen.coverKey,
          child: ColoredBox(color: Theme.of(context).colorScheme.surface),
        ),
    ],
  );
}
