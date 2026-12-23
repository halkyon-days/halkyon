// Starts a Dart worker's build in this classic worker (Halkyon's ADR 0046,
// D17), as `WebWorkerScript` names it: `main`, the build's name beside this
// file; `build`, `wasm` for dart2wasm's (`<main>.mjs` and `<main>.wasm`),
// else dart2js's (`<main>.dart.js`); `sodium`, sodium.js loaded first, which
// sets the global the sodium package waits on. Nothing is fetched and run
// as text. A build that fails to load says so, as the worker's own answer.
'use strict';

const options = new URL(self.location.href).searchParams;
const main = options.get('main') ?? '';

function failed() {
  self.postMessage({ failed: 'did not start' });
  self.close();
}

if (!/^[a-z][a-z0-9_]*$/.test(main)) {
  failed();
} else {
  try {
    if (options.get('sodium') === '1') importScripts('sodium.js');
    if (options.get('build') === 'wasm') {
      import(`./${main}.mjs`)
        .then(async (app) => {
          const compiled = await app.compileStreaming(fetch(`${main}.wasm`));
          const instance = await compiled.instantiate({});
          instance.invokeMain();
        })
        .catch(failed);
    } else {
      importScripts(`${main}.dart.js`);
    }
  } catch (_) {
    failed();
  }
}
