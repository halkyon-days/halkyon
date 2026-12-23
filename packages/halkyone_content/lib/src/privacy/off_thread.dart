/// Work run off the isolate that asks for it, where there is another: on
/// the VM, an isolate of its own; in a browser, in place.
library;

export 'off_thread_here.dart' if (dart.library.io) 'off_thread_isolate.dart';
