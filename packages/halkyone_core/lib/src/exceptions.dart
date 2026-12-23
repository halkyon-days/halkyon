/// Marker interface for exceptions originating in Halkyon code.
///
/// Implementing this is optional. It exists so callers can distinguish
/// "this came from Halkyon" from "this came from a library we use" using
/// `on HalkyonException catch (e)` if they want that granularity.
///
/// Most Halkyon exceptions should also extend a more specific type
/// (e.g., `AuthException`, `SyncException`) defined in the relevant feature.
abstract class HalkyonException() implements Exception {
  String get message;
}
