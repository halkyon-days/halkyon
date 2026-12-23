/// What a web worker does for the page, as a task and its codec (Halkyon's
/// ADR 0046, D17). Pure Dart, so that every task's codec is tested on the
/// VM; `web_worker.dart` runs them.
library;

export 'src/worker/worker_task.dart';
