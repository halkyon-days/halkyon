/// Why a handle can't be someone's (ADR 0020, D5), as the instance says
/// while it is typed (D30).
enum HandleProblem() {
  /// None a handle can be: its letters, its length.
  invalid,

  /// Kept back, as a word of the instance's own.
  reserved,

  /// Someone has it.
  taken,

  /// Too many handles were tried within an hour.
  tooManyChecks,
}

/// The handle [typed] names: without the spaces around it, nor an `@`
/// before it.
String handleOf(String typed) {
  final handle = typed.trim();
  return handle.startsWith('@') ? handle.substring(1) : handle;
}
