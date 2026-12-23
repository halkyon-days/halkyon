import 'dart:async';
import 'dart:isolate';

/// [work] on an isolate of its own, which takes a copy of what it uses.
Future<T> offThread<T>(FutureOr<T> Function() work) => Isolate.run(work);
