import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show Diagnostics;

/// Every error nothing else caught is kept for About's *Copy diagnostics*
/// too (decided 7 Dec 2026), and still goes where it went before.
void main() {
  test("a framework's error and an uncaught one are kept, each handed on "
      'as before', () {
    final flutterBefore = FlutterError.onError;
    final platformBefore = PlatformDispatcher.instance.onError;
    final handedOn = <Object>[];
    FlutterError.onError = (details) => handedOn.add(details.exception);
    PlatformDispatcher.instance.onError = (error, _) {
      handedOn.add(error);
      return true;
    };
    addTearDown(() {
      FlutterError.onError = flutterBefore;
      PlatformDispatcher.instance.onError = platformBefore;
    });
    final diagnostics = Diagnostics();

    captureErrors(diagnostics);
    FlutterError.onError!(
      FlutterErrorDetails(
        exception: StateError('layout'),
        library: 'rendering library',
      ),
    );
    final handled = PlatformDispatcher.instance.onError!(
      StateError('unawaited'),
      StackTrace.fromString('#0 f (a.dart:1)'),
    );

    expect(handled, isTrue, reason: 'as the one before said');
    expect(handedOn, hasLength(2));
    expect(
      [for (final e in diagnostics.entries) e.error],
      [
        'Bad state: layout',
        'Bad state: unawaited',
      ],
    );
    expect(diagnostics.entries.first.source, 'Flutter');
    expect(diagnostics.entries.last.stackTrace, '#0 f (a.dart:1)');
  });
}
