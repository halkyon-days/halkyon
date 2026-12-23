/// Why a release, or its build, stopped.
library;

/// Why a release stopped, as the tool says it.
final class const ReleaseFailure(final String message) implements Exception {
  @override
  String toString() => message;
}
