import 'package:halkyone_interop/src/events.dart';

/// Publishes [HalkyonEvent]s to other Halkyon apps installed alongside this one.
///
/// The actual transport (platform channels, intents, App Group containers,
/// etc.) is implementation-specific and lives in the app's composition root,
/// not in this package.
abstract interface class EventPublisher() {
  /// Publish an event. Implementations should be non-blocking and best-effort:
  /// failing to deliver to peer apps must not fail the originating action.
  Future<void> publish(HalkyonEvent event);
}

/// A no-op [EventPublisher] for apps running in isolation.
///
/// When a Halkyon app starts and detects no peer apps to broadcast to (or
/// when the user has disabled cross-app communication), inject this. All
/// `publish` calls are silently dropped.
class const DormantPublisher() implements EventPublisher {
  @override
  Future<void> publish(HalkyonEvent event) async {
    // Intentionally empty. Events are dropped when there are no peers.
  }
}
