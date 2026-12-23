import 'dart:developer' as developer;

import 'package:halkyone_core/halkyone_core.dart' show Diagnostics;

/// Logs [error] as `dart:developer`'s `log` does, and prints it with
/// [stackTrace] too: a release build drops what `log` writes, so an error
/// the app catches and only tells the person of in a word ("couldn't be
/// deleted") would leave nothing to find its cause by. Printed, it shows
/// where the app runs from a terminal (`snap run halkyon` on Linux) and in
/// a browser's console (the developer's, 6 Dec 2026: every studyset's
/// progress stayed blank for hours and Delete now often failed, the
/// reasons nowhere), and kept in the app's [Diagnostics] for About's *Copy
/// diagnostics*.
void reportError(
  String message, {
  required Object error,
  StackTrace? stackTrace,
  String name = '',
}) {
  developer.log(message, name: name, error: error, stackTrace: stackTrace);
  // printed, and kept for About's Copy diagnostics (decided 7 Dec 2026)
  Diagnostics.app.report(
    message,
    source: name.isEmpty ? 'Halkyon' : name,
    error: error,
    stackTrace: stackTrace,
  );
}
