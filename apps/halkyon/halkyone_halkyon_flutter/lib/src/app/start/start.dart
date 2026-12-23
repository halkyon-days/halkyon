/// How the app starts: on a device, or in a browser (Halkyon's ADR 0046,
/// D16), each giving `startHalkyon`.
library;

export 'device_start.dart' if (dart.library.js_interop) 'browser_start.dart';
