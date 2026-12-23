/// The page's and the worker's halves of a task run in a web worker
/// (Halkyon's ADR 0046, D17), in the browser alone: `WebWorkerScript` starts
/// a fresh worker for each task, `serveWorker` answers it there.
library;

export 'src/worker/web_worker.dart' show WebWorkerScript, serveWorker;
export 'src/worker/worker_task.dart';
