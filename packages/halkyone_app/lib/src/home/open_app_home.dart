// The home of the platform the app runs on (Halkyon's ADR 0046, D15): a
// device's folders and keyring, or the browser's IndexedDB and OPFS.
export 'open_app_home_device.dart'
    if (dart.library.js_interop) 'open_app_home_browser.dart';
