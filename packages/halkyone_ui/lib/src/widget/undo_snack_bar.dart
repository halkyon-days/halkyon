import 'dart:async';

import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Says what just happened ([message]) and offers to undo it for three
/// seconds; [onUndo] runs when the person takes that offer. A new message
/// replaces the one showing. [onKept] runs once it has gone without Undo
/// (timed out, or replaced by another), for what waits until it can no
/// longer be undone, such as deleting for good.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
  VoidCallback? onKept,
}) => showUndoSnackBarOn(
  ScaffoldMessenger.of(context),
  message: message,
  onUndo: onUndo,
  onKept: onKept,
);

/// [showUndoSnackBar] on [messenger], taken before a write began: the
/// widget asking may be gone once it ends, as a row done leaves its list at
/// once (Myrmex's Undo went missing so on devices, found 17 Nov 2026).
/// Nothing where [messenger] is gone too.
void showUndoSnackBarOn(
  ScaffoldMessengerState messenger, {
  required String message,
  required VoidCallback onUndo,
  VoidCallback? onKept,
}) {
  if (!messenger.mounted) {
    return;
  }
  final l10n = HalkyonUiLocalizations.of(messenger.context);
  messenger.hideCurrentSnackBar();
  final shown = messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      // Long enough to read, notice the mistake and reach Undo (the
      // developer's, 16 Nov 2026: three seconds were too few), the same
      // for every Undo.
      duration: const Duration(seconds: 6),
      // A snack bar with an action stays until dismissed unless told
      // otherwise; this one goes, like any other.
      persist: false,
      action: SnackBarAction(label: l10n.undo, onPressed: onUndo),
    ),
  );
  if (onKept != null) {
    unawaited(
      shown.closed.then((reason) {
        if (reason != SnackBarClosedReason.action) {
          onKept();
        }
      }),
    );
  }
}
