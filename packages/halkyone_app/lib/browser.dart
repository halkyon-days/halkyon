/// What a web app's start-up opens in the browser alone (Halkyon's ADR
/// 0046, D15, D16, D17); compiled for the web only.
library;

import 'package:halkyone_browser/web_worker.dart';

export 'src/files/browser_file_opener.dart';
export 'src/home/open_app_home_browser.dart' show openBrowserAppHome;

/// The crypto worker beside the page, with sodium.js (ADR 0046, D17): an
/// app's account cryptography is `TaskAccountCrypto(cryptoWorker)`.
const cryptoWorker = WebWorkerScript(name: 'crypto_worker', sodium: true);
