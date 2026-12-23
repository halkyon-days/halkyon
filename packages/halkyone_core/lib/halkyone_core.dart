/// Low-level primitives shared across Halkyon apps.
///
/// This package is pure Dart and has no Flutter dependency. It provides:
/// - A re-export of `package:clock`'s `Clock` for testable time access.
/// - A thin `generateUuid` wrapper for v4 UUID generation.
/// - A `Logger` interface and basic `ConsoleLogger` implementation.
/// - The optional `HalkyonException` marker interface.
/// - `SerialQueue` and `CoalescingRunner`, which run work one at a time.
/// - BIP-39's English word list (`bip39English`), which a recovery phrase's
///   words and an account's matching code are of.
library;

// Re-export the clock package directly. Halkyon apps depend on `Clock` for
// testable time access; re-exporting here means they get it via halkyone_core
// without needing a separate `clock` dependency.
export 'package:clock/clock.dart' show Clock, clock;

export 'src/async/coalescing_runner.dart';
export 'src/async/delayed_deletions.dart';
export 'src/async/serial_queue.dart';
export 'src/async/sync_requests.dart';
export 'src/bip39_english.dart';
export 'src/diagnostics/diagnostics.dart';
export 'src/documents/document_shelf.dart';
export 'src/exceptions.dart';
export 'src/logger.dart';
export 'src/uuid.dart';
