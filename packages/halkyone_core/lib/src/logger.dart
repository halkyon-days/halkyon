/// Severity levels for log messages.
enum LogLevel() {
  debug,
  info,
  warning,
  error,
}

/// A minimal logging interface.
///
/// Implementations are injected via the app's `Dependencies` composition root
/// rather than imported globally, so tests can swap in fakes.
abstract interface class Logger() {
  void log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  });
}

/// A logger that writes to stdout. Suitable for development and tests.
///
/// Production apps should use a logger that forwards to Sentry or similar,
/// configured at the composition root.
class const ConsoleLogger() implements Logger {
  @override
  void log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final prefix = switch (level) {
      LogLevel.debug => '[DEBUG]',
      LogLevel.info => '[INFO]',
      LogLevel.warning => '[WARN]',
      LogLevel.error => '[ERROR]',
    };
    // Writing to stdout is this logger's whole purpose.
    // ignore: avoid_print
    print('$prefix $message');
    if (error != null) {
      // As above: stdout is where this logger writes.
      // ignore: avoid_print
      print('  error: $error');
    }
    if (stackTrace != null) {
      // As above: stdout is where this logger writes.
      // ignore: avoid_print
      print('  stack: $stackTrace');
    }
  }
}
