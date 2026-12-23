import 'dart:async';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

/// What went wrong lately, kept on the device for the person to copy and
/// send (decided 7 Dec 2026: an app's errors had shown only to one starting
/// it from a terminal): the latest few hundred, oldest gone first.
void main() {
  late Diagnostics diagnostics;
  final at = DateTime.utc(2026, 12, 7, 18, 30, 5);

  setUp(() => diagnostics = Diagnostics(capacity: 3, now: () => at));

  test('keeps each as it comes, with where it came from, its error and its '
      'stack trace', () {
    diagnostics.add(
      'Working out the progress failed',
      source: 'Progress',
      error: StateError('no topic'),
      stackTrace: StackTrace.fromString('#0 main (file.dart:1)'),
    );
    final entry = diagnostics.entries.single;
    expect(entry.at, at);
    expect(entry.source, 'Progress');
    expect(entry.message, 'Working out the progress failed');
    expect(entry.error, 'Bad state: no topic');
    expect(entry.stackTrace, '#0 main (file.dart:1)');
  });

  test('keeps the latest alone once full', () {
    for (var i = 0; i < 5; i++) {
      diagnostics.add('error $i');
    }
    expect(
      [for (final e in diagnostics.entries) e.message],
      ['error 2', 'error 3', 'error 4'],
    );
  });

  test('as text: what the app says of itself first, then each entry, the '
      'oldest first; none said so', () {
    expect(
      diagnostics.text(about: 'Halkyon 0.40.0, Linux'),
      'Halkyon 0.40.0, Linux\n\nNothing went wrong lately.\n',
    );
    diagnostics
      ..add('Settling a space failed', source: 'Sharing', error: 'refused')
      ..add('Plain');
    expect(
      diagnostics.text(about: 'Halkyon 0.40.0, Linux'),
      'Halkyon 0.40.0, Linux\n'
      '\n'
      '2026-12-07T18:30:05.000Z [Sharing] Settling a space failed: refused\n'
      '\n'
      '2026-12-07T18:30:05.000Z Plain\n',
    );
  });

  test('a stack trace is kept to its first lines', () {
    diagnostics.add(
      'Deep',
      stackTrace: StackTrace.fromString(
        [for (var i = 0; i < 100; i++) '#$i frame'].join('\n'),
      ),
    );
    expect(
      diagnostics.entries.single.stackTrace!.split('\n'),
      hasLength(Diagnostics.stackLines),
    );
  });

  test('one for the app, the same wherever it is asked for', () {
    expect(identical(Diagnostics.app, Diagnostics.app), isTrue);
  });

  test('reported, it is kept and printed too: what a terminal shows of a '
      'release build', () {
    final printed = <String>[];
    runZoned(
      () => diagnostics.report(
        'Settling a space failed',
        source: 'Sharing',
        error: 'refused',
        stackTrace: StackTrace.fromString('#0 f (a.dart:1)'),
      ),
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => printed.add(line),
      ),
    );
    expect(diagnostics.entries.single.message, 'Settling a space failed');
    expect(printed, [
      '[Sharing] Settling a space failed: refused\n#0 f (a.dart:1)',
    ]);
  });
}
