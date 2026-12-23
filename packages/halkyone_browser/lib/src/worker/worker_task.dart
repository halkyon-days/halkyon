import 'dart:async';
import 'dart:typed_data';

/// Something a web worker does for the page (Halkyon's ADR 0046, D17): its
/// [name], and how its argument and its result cross between the two as
/// plain values ([checkPlain]). The page sends the argument and reads the
/// result; the worker the other way round, running what a `WorkerHandler`
/// gives for the task. Pure Dart, so that each task's codec is tested on
/// the VM.
///
/// An error the task means the page to see crosses as a code: [codeOf]
/// names the code of an error thrown in the worker (null for one it doesn't
/// know, which crosses as a plain [WorkerFailed]), [errorOf] makes the page
/// side's error of a code again.
final class const WorkerTask<A, R>({
  required final String name,
  required final Object? Function(A argument) encodeArgument,
  required final A Function(Object? plain) decodeArgument,
  required final Object? Function(R result) encodeResult,
  required final R Function(Object? plain) decodeResult,
  final String? Function(Object error) codeOf = noErrorCode,
  final Exception Function(String code) errorOf = unknownErrorCode,
});

/// A task's [WorkerTask.codeOf] for one whose errors the page sees alike.
String? noErrorCode(Object error) => null;

/// A task's [WorkerTask.errorOf] for one that names no codes.
Exception unknownErrorCode(String code) => WorkerFailed('error $code');

/// A worker that failed: didn't start, crashed, or threw an error its task
/// names no code for. [reason] says which, never what the worker held.
final class const WorkerFailed(final String reason) implements Exception {
  @override
  String toString() => 'WorkerFailed($reason)';
}

/// [value], refused unless it is a plain value: null, a bool, an int, a
/// double, a String, a [Uint8List], or a List or a Map with String keys of
/// plain values. What crosses to and from a worker is that alone, so that
/// the same codec runs under dart2js and dart2wasm and on the VM. An int
/// crosses as a JavaScript number: within 2⁵³, and an integral double comes
/// back as an int, so a codec reads a double as a `num`.
Object? checkPlain(Object? value) {
  switch (value) {
    case null || bool() || num() || String() || Uint8List():
      return value;
    case final List<Object?> list:
      list.forEach(checkPlain);
      return value;
    case final Map<Object?, Object?> map:
      for (final MapEntry(:key, value: entry) in map.entries) {
        if (key is! String) {
          throw ArgumentError.value(key, 'key', 'not a String');
        }
        checkPlain(entry);
      }
      return value;
    default:
      throw ArgumentError.value(
        value.runtimeType,
        'value',
        'not a plain value',
      );
  }
}

/// What runs tasks apart from the caller: a fresh web worker each
/// (`WebWorkerScript`), or here, through the same codecs ([TasksHere]).
abstract interface class TaskRunner() {
  /// [task] run with [argument]: its result, or the error its code names,
  /// or a [WorkerFailed].
  Future<R> run<A, R>(WorkerTask<A, R> task, A argument);
}

/// What a worker runs for one task ([handle]).
final class WorkerHandler._(
  final String name,
  final Future<Map<String, Object?>> Function(
    Object? argument,
    void Function(String warning) warn,
  )
  _answer,
);

/// [run] as what the worker does for [task]: its result encoded, or its
/// error as the code [WorkerTask.codeOf] names, or a plain failure, warned
/// of by the error's type alone (its message might name what it held).
WorkerHandler handle<A, R>(
  WorkerTask<A, R> task,
  FutureOr<R> Function(A argument) run,
) => WorkerHandler._(task.name, (argument, warn) async {
  try {
    final result = await run(task.decodeArgument(argument));
    return {'result': task.encodeResult(result)};
  } on Object catch (error) {
    if (task.codeOf(error) case final code?) {
      return {'error': code};
    }
    warn('${task.name} failed: ${error.runtimeType}');
    return {'failed': 'threw'};
  }
});

/// The message the page sends a worker for [task] with [argument].
Map<String, Object?> taskMessage<A, R>(WorkerTask<A, R> task, A argument) => {
  'task': task.name,
  'argument': checkPlain(task.encodeArgument(argument)),
};

/// The worker's answer to [message] with [handlers]: `result`, `error` (a
/// code) or `failed` (a reason).
Future<Map<String, Object?>> answerMessage(
  List<WorkerHandler> handlers,
  Object? message, {
  required void Function(String warning) warn,
}) async {
  if (message case {'task': final String name, 'argument': final argument}) {
    for (final handler in handlers) {
      if (handler.name == name) {
        return checkPlain(await handler._answer(argument, warn))!
            as Map<String, Object?>;
      }
    }
  }
  return {'failed': 'unknown task'};
}

/// What [answer] gives the page for [task]: its result, or the error its
/// code names (thrown), or a [WorkerFailed].
R resultOf<A, R>(WorkerTask<A, R> task, Map<String, Object?> answer) {
  if (answer.containsKey('result')) {
    return task.decodeResult(answer['result']);
  }
  if (answer['error'] case final String code) {
    throw task.errorOf(code);
  }
  throw WorkerFailed('${answer['failed'] ?? 'answered nothing'}');
}

/// Tasks run here, without a worker, through the same codecs and the same
/// answers as in one, each value copied as it crosses: for tests on the VM
/// of what a worker would do.
final class TasksHere(final List<WorkerHandler> _handlers)
    implements TaskRunner {
  @override
  Future<R> run<A, R>(WorkerTask<A, R> task, A argument) async {
    final answer = await answerMessage(
      _handlers,
      _copied(taskMessage(task, argument)),
      warn: (_) {},
    );
    final R result = resultOf(task, _copied(answer)! as Map<String, Object?>);
    return result;
  }
}

/// [value], a plain value, copied as structured cloning copies it.
Object? _copied(Object? value) => switch (value) {
  final Uint8List bytes => Uint8List.fromList(bytes),
  final List<Object?> list => [for (final item in list) _copied(item)],
  final Map<Object?, Object?> map => <String, Object?>{
    for (final MapEntry(:key, value: entry) in map.entries)
      key! as String: _copied(entry),
  },
  _ => value,
};
