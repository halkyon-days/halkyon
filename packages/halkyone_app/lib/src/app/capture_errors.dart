import 'package:flutter/foundation.dart';
import 'package:halkyone_core/halkyone_core.dart' show Diagnostics;

/// Keeps every error nothing else caught in [diagnostics] (the app's own
/// without), for About's *Copy diagnostics* (decided 7 Dec 2026): what the
/// framework reports (a layout gone wrong, say) and what no one awaited.
/// Each still goes on where it went before: printed, or wherever another
/// handler sends it. Called once, as the app starts.
void captureErrors([Diagnostics? diagnostics]) {
  final kept = diagnostics ?? Diagnostics.app;
  final flutterBefore = FlutterError.onError;
  FlutterError.onError = (details) {
    kept.add(
      details.context?.toDescription() ?? 'An error the framework caught',
      source: 'Flutter',
      error: details.exception,
      stackTrace: details.stack,
    );
    flutterBefore?.call(details);
  };
  final platformBefore = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    kept.add(
      'An error nothing caught',
      source: 'Dart',
      error: error,
      stackTrace: stackTrace,
    );
    return platformBefore?.call(error, stackTrace) ?? false;
  };
}
