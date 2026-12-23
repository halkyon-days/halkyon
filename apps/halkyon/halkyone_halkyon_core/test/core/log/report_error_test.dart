import 'dart:async';

import 'package:halkyone_core/halkyone_core.dart' show Diagnostics;
import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:test/test.dart';

/// An error the app catches is printed too, with where it came from: a
/// release build drops what `dart:developer`'s `log` writes.
void main() {
  test('prints the error, its name and its stack trace', () {
    final printed = <String>[];
    final trace = StackTrace.fromString('#0 main (file.dart:1)');
    runZoned(
      () => reportError(
        'Working out the progress failed',
        name: 'Progress',
        error: StateError('no topic'),
        stackTrace: trace,
      ),
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => printed.add(line),
      ),
    );
    expect(
      printed.single,
      '[Progress] Working out the progress failed: Bad state: no topic\n'
      '#0 main (file.dart:1)',
    );
    expect(
      Diagnostics.app.entries.last.message,
      'Working out the progress failed',
      reason: "kept for About's Copy diagnostics",
    );
  });
}
