import 'dart:async';

/// [work], here: a page's Dart has no isolate beside it.
Future<T> offThread<T>(FutureOr<T> Function() work) async => await work();
