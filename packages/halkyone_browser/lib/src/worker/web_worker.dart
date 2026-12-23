import 'dart:async';
import 'dart:js_interop';

import 'package:halkyone_browser/src/worker/plain_js.dart';
import 'package:halkyone_browser/src/worker/worker_task.dart';
import 'package:web/web.dart' as web;

/// Whether this build is dart2wasm's: the page starts a worker's build of
/// the same compiler (ADR 0046, D17).
const _wasm = bool.fromEnvironment('dart.tool.dart2wasm');

/// A worker's Dart build beside the page (ADR 0046, D17), [name]`.dart.js`
/// from dart2js and [name]`.mjs` and [name]`.wasm` from dart2wasm, started
/// by `dart_worker.js` (halkyone_browser's `web/`), which loads sodium.js
/// first where [sodium] says so. A fresh worker for each [run], ended with
/// its answer, as `Isolate.run` is: what it held goes with it.
final class const WebWorkerScript({
  required final String name,
  final bool sodium = false,
  final String folder = '',
}) implements TaskRunner {
  /// Where the worker starts: `dart_worker.js` in [folder] (the page's own
  /// by default), naming the build to load.
  String get url => Uri(
    path: '${folder}dart_worker.js',
    queryParameters: {
      'main': name,
      'build': _wasm ? 'wasm' : 'js',
      if (sodium) 'sodium': '1',
    },
  ).toString();

  /// [task] run with [argument] in a fresh worker.
  @override
  Future<R> run<A, R>(WorkerTask<A, R> task, A argument) async {
    final message = plainToJS(taskMessage(task, argument));
    final worker = web.Worker(url.toJS);
    final answer = Completer<Map<String, Object?>>();
    void fail(String reason) {
      if (!answer.isCompleted) {
        answer.completeError(WorkerFailed(reason));
      }
    }

    worker
      ..onmessage = (web.MessageEvent event) {
        final data = plainFromJS(event.data);
        if (data is! Map<String, Object?>) {
          return fail('answered nothing');
        }
        if (data['ready'] == true) {
          // What a page sends may still be its own: copied, not moved.
          worker.postMessage(message);
        } else if (!answer.isCompleted) {
          answer.complete(data);
        }
      }.toJS
      ..onerror = (web.Event event) {
        // Kept from the page's console: the reason crosses as the failure.
        event.preventDefault();
        fail('crashed');
      }.toJS
      ..onmessageerror = (web.Event _) {
        fail('sent what could not be read');
      }.toJS;
    try {
      final R result = resultOf(task, await answer.future);
      return result;
    } finally {
      worker.terminate();
    }
  }
}

/// The worker's side (ADR 0046, D17): says it is ready, runs the one task
/// the page then sends with the [handlers], answers, and ends.
void serveWorker(List<WorkerHandler> handlers) {
  final scope = globalContext as web.DedicatedWorkerGlobalScope;
  scope
    ..onmessage = (web.MessageEvent event) {
      unawaited(_answer(scope, handlers, plainFromJS(event.data)));
    }.toJS
    ..postMessage(plainToJS({'ready': true}));
}

Future<void> _answer(
  web.DedicatedWorkerGlobalScope scope,
  List<WorkerHandler> handlers,
  Object? message,
) async {
  final answer = await answerMessage(
    handlers,
    message,
    warn: (warning) => web.console.warn(warning.toJS),
  );
  final transfer = <JSArrayBuffer>[].toJS;
  // The worker ends with its answer: its buffers moved, not copied.
  scope
    ..postMessage(plainToJS(answer, transfer: transfer), transfer)
    ..close();
}
