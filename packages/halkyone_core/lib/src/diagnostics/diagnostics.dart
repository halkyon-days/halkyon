import 'dart:collection';

/// One thing that went wrong: when, where it came from, what the app said of
/// it, the error and the first lines of its stack trace.
final class const DiagnosticEntry({
  required final DateTime at,
  required final String message,
  final String? source,
  final String? error,
  final String? stackTrace,
});

/// What went wrong lately in the app, kept on the device alone, for the
/// person to copy and send when asked (About's *Copy diagnostics*; decided
/// 7 Dec 2026: an app's errors had shown only to one starting it from a
/// terminal, a release build dropping what `dart:developer`'s `log` says).
/// The latest [capacity], the oldest going first; in memory, gone with the
/// app. Nothing leaves the device unless the person copies it.
final class Diagnostics({
  /// How many entries are kept.
  final int capacity = 300,
  final DateTime Function()? now,
}) {
  /// The app's own, which everything that reports writes to.
  static final app = Diagnostics();

  /// How many lines of a stack trace are kept: where it went wrong, not the
  /// whole way there.
  static const stackLines = 12;

  late final DateTime Function() _now = now ?? DateTime.now;
  final _entries = Queue<DiagnosticEntry>();

  /// The entries kept, the oldest first.
  List<DiagnosticEntry> get entries => List.unmodifiable(_entries);

  /// Keeps [message], from [source], with [error] and [stackTrace].
  void add(
    String message, {
    String? source,
    Object? error,
    StackTrace? stackTrace,
  }) {
    _entries.addLast(
      DiagnosticEntry(
        at: _now().toUtc(),
        message: message,
        source: source,
        error: error?.toString(),
        stackTrace: stackTrace == null ? null : _first(stackTrace),
      ),
    );
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
  }

  /// Keeps [message] as [add] does, and prints it with its [error] and
  /// [stackTrace]: what a release build's output keeps, shown where the app
  /// runs from a terminal and in a browser's console.
  void report(
    String message, {
    String? source,
    Object? error,
    StackTrace? stackTrace,
  }) {
    add(message, source: source, error: error, stackTrace: stackTrace);
    // ignore: avoid_print, the point: what a release build keeps
    print(
      '${source == null ? '' : '[$source] '}$message'
      '${error == null ? '' : ': $error'}'
      '${stackTrace == null ? '' : '\n$stackTrace'}',
    );
  }

  static String _first(StackTrace stackTrace) =>
      '$stackTrace'.trimRight().split('\n').take(stackLines).join('\n');

  /// Everything kept, as text to copy: [about], what the app says of itself
  /// (its name, version and platform), then each entry, the oldest first.
  String text({required String about}) {
    final out = StringBuffer('$about\n\n');
    if (_entries.isEmpty) {
      out.writeln('Nothing went wrong lately.');
    }
    var first = true;
    for (final e in _entries) {
      if (!first) {
        out.writeln();
      }
      first = false;
      out
        ..write(e.at.toIso8601String())
        ..write(e.source == null ? ' ' : ' [${e.source}] ')
        ..write(e.message)
        ..writeln(e.error == null ? '' : ': ${e.error}');
      if (e.stackTrace case final trace?) {
        out.writeln(trace);
      }
    }
    return '$out';
  }
}
