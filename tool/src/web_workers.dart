// What tool/web_workers.dart compiles (ADR 0046, D17): each web worker's
// Dart build, dart2js's and dart2wasm's, started beside the page by
// halkyone_browser's dart_worker.js.

/// A worker: its [name], which its builds are named by and the page starts
/// it by (`WebWorkerScript`), and its [source], from the repository's root.
final class const WebWorker(final String name, final String source);

/// halkyone_app's crypto worker: the account's cryptography, in every web
/// app, with sodium.js beside it (tool/web_sodium.dart).
const cryptoWorker = WebWorker(
  'crypto_worker',
  'packages/halkyone_app/web/crypto_worker.dart',
);

/// Halkyon's worker: its archives, exports and Anki packages, the last
/// with sqlite3.wasm beside the page (tool/web_sqlite.dart).
const halkyonWorker = WebWorker(
  'halkyon_worker',
  'apps/halkyon/halkyone_halkyon_flutter/web_worker/halkyon_worker.dart',
);

/// The workers the web apps start, built into build/web_workers/.
const webWorkers = [cryptoWorker, halkyonWorker];

/// Those of [webWorkers] named by [names] (`--worker`, an app's release
/// building its own alone), every one where none is named; an
/// [ArgumentError] for a name none has.
List<WebWorker> webWorkersNamed(List<String> names) {
  if (names.isEmpty) {
    return webWorkers;
  }
  return [
    for (final name in names)
      webWorkers.firstWhere(
        (worker) => worker.name == name,
        orElse: () =>
            throw ArgumentError.value(name, 'worker', 'no such worker'),
      ),
  ];
}

/// halkyone_browser's test worker, built into its test/ with `--tests`.
const testWorker = WebWorker(
  'test_worker',
  'packages/halkyone_browser/test/support/test_worker.dart',
);

/// What `--tests` builds, and where: each into its package's test/ itself,
/// as the test runner serves a `.wasm` in a folder below it as plain text.
const testBuilds = [
  (worker: testWorker, folder: 'packages/halkyone_browser/test'),
  (worker: cryptoWorker, folder: 'packages/halkyone_app/test'),
  (worker: halkyonWorker, folder: 'apps/halkyon/halkyone_halkyon_flutter/test'),
];

/// Where tool/web_sodium.dart leaves sodium.js, which the crypto worker
/// loads: copied beside its builds.
const builtSodium = 'build/web_sodium/sodium.js';

/// What starts every worker, copied beside its builds.
const workerStart = 'packages/halkyone_browser/web/dart_worker.js';

/// `dart` arguments compiling [worker] with dart2js into [folder]. At -O2,
/// which keeps the type checks -O3 and -O4 drop: a worker handles what the
/// page sends it and the account's secrets.
List<String> jsCompile(WebWorker worker, String folder) => [
  'compile',
  'js',
  worker.source,
  '-o',
  '$folder/${worker.name}.dart.js',
  '-O2',
  '--no-source-maps',
];

/// `dart` arguments compiling [worker] with dart2wasm into [folder]: its
/// `.wasm` and the `.mjs` loading it.
List<String> wasmCompile(WebWorker worker, String folder) => [
  'compile',
  'wasm',
  worker.source,
  '-o',
  '$folder/${worker.name}.wasm',
  '--no-source-maps',
];

/// What a compiler leaves beside a worker's builds that is not to be
/// served: dart2js's list of the sources it read, by their paths on this
/// machine, and dart2wasm's feature test for a page's own start.
List<String> leftoversOf(WebWorker worker) => [
  '${worker.name}.dart.js.deps',
  '${worker.name}.support.js',
];

/// What [worker]'s builds are, as they are served.
List<String> buildsOf(WebWorker worker) => [
  '${worker.name}.dart.js',
  '${worker.name}.mjs',
  '${worker.name}.wasm',
];
