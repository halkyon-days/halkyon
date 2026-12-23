import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Copies an authenticator's key, for a device without a camera whose
/// authenticator app doesn't open `otpauth:` (decided 3 Nov 2026, amending
/// ADR 0017's "nothing secret is copied" for the key alone): the copy is
/// marked sensitive where the system knows the mark, and emptied again
/// [PlatformSecretClipboard.keptFor] later if it still holds it.
abstract interface class SecretClipboard() {
  /// Puts [text] on the clipboard, for a while.
  Future<void> copy(String text);
}

/// [SecretClipboard] through the system: on Android through each app's
/// `SensitiveClipboard.kt` (`one.halky/clipboard`), which marks the copy
/// with `ClipDescription.EXTRA_IS_SENSITIVE`, so Gboard and the system show
/// no preview and keep it out of their histories; elsewhere through
/// Flutter's clipboard, which has no such mark (Windows' and KDE's histories
/// may keep it, hence the short while). Emptied after [keptFor] if the
/// clipboard still holds [copy]'s text; Android lets an app read the
/// clipboard only while in front, so one sent away keeps the copy until
/// replaced.
class const PlatformSecretClipboard({
  final bool? marksSensitive,
  final Duration keptFor = const Duration(seconds: 60),
}) implements SecretClipboard {
  /// The channel each app's Android activity answers.
  static const channel = MethodChannel('one.halky/clipboard');

  bool get _marks =>
      marksSensitive ?? defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> copy(String text) async {
    if (!_marks || !await _ask('copySensitive', text)) {
      await Clipboard.setData(ClipboardData(text: text));
    }
    Timer(keptFor, () => unawaited(_emptyIfHolding(text)));
  }

  Future<void> _emptyIfHolding(String text) async {
    if (_marks && await _ask('clearIf', text)) {
      return;
    }
    final now = await Clipboard.getData(Clipboard.kTextPlain);
    if (now?.text == text) {
      await Clipboard.setData(const ClipboardData(text: ''));
    }
  }

  /// Whether the activity answered [method].
  Future<bool> _ask(String method, String text) async {
    try {
      await channel.invokeMethod<void>(method, text);
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
