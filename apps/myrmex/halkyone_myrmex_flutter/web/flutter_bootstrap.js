// The page's start (Halkyon's ADR 0046, D21): Flutter's own, but letting
// Firefox run the WebAssembly build too, which Flutter's loader gives
// Chromium alone. Each browser still runs it only where it has WasmGC, the
// JavaScript build elsewhere; Safari stays on JavaScript until tried there.
// No service worker: Flutter's is deprecated, and the instance serves each
// release's files itself.
{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    wasmAllowList: {blink: true, gecko: true},
  },
});
