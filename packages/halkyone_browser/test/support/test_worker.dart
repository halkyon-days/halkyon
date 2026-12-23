// The worker halkyone_browser's tests start (ADR 0046, D17):
// `tool/web_workers.dart --tests` compiles it into test/ (see the README).
import 'package:halkyone_browser/web_worker.dart';

import 'test_tasks.dart';

void main() {
  serveWorker(testHandlers);
}
