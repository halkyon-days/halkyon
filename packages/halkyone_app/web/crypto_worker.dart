// The crypto worker (Halkyon's ADR 0046, D17): the account's cryptography
// in the browser, each step of `account_steps.dart` in a fresh worker,
// started by halkyone_browser's dart_worker.js after sodium.js.
// `tool/web_workers.dart` compiles it for every web app.
import 'package:halkyone_app/src/password/data/account_handlers.dart';
import 'package:halkyone_browser/web_worker.dart';

void main() {
  serveWorker(accountHandlers);
}
