import 'dart:typed_data';

import 'package:halkyone_browser/worker_task.dart';

/// The test worker's tasks (`test_worker.dart`), shared with the tests;
/// each as its name says.

/// Sends back what it is sent.
const echo = WorkerTask<Object?, Object?>(
  name: 'echo',
  encodeArgument: _same,
  decodeArgument: _same,
  encodeResult: _same,
  decodeResult: _same,
);

/// Bytes as long as it is sent, each its index's low byte, as a view on part of a
/// larger buffer.
const viewOfBytes = WorkerTask<int, Uint8List>(
  name: 'viewOfBytes',
  encodeArgument: _same,
  decodeArgument: _asInt,
  encodeResult: _same,
  decodeResult: _asBytes,
);

/// Throws a [Refused] with the reason it is sent, which crosses as its code.
const refuses = WorkerTask<String, void>(
  name: 'refuses',
  encodeArgument: _same,
  decodeArgument: _asString,
  encodeResult: _nothing,
  decodeResult: _nothing,
  codeOf: _codeOf,
  errorOf: Refused.new,
);

/// Throws an error no code names.
const crashes = WorkerTask<String, void>(
  name: 'crashes',
  encodeArgument: _same,
  decodeArgument: _asString,
  encodeResult: _nothing,
  decodeResult: _nothing,
  codeOf: _codeOf,
  errorOf: Refused.new,
);

/// What `refuses` throws.
final class const Refused(final String reason) implements Exception;

Object? _same(Object? value) => value;
int _asInt(Object? value) => value! as int;
String _asString(Object? value) => value! as String;
Uint8List _asBytes(Object? value) => value! as Uint8List;
void _nothing(Object? _) {}
String? _codeOf(Object error) => error is Refused ? error.reason : null;

/// What the test worker does for each task.
final testHandlers = <WorkerHandler>[
  handle(echo, (value) => value),
  handle(viewOfBytes, (length) {
    final buffer = Uint8List(length + 16);
    for (var i = 0; i < length; i++) {
      buffer[8 + i] = i;
    }
    return Uint8List.sublistView(buffer, 8, 8 + length);
  }),
  handle(refuses, (reason) => throw Refused(reason)),
  handle(crashes, (reason) => throw StateError(reason)),
];
