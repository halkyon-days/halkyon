/// Refused: this device holds none of the account's keys (signed in without
/// them), so it opens none of the person's data and writes none (ADR 0030,
/// D15; as Halkyon's ADR 0019 has it).
final class KeysMissing() implements Exception {
  @override
  String toString() => "KeysMissing: the account's keys aren't on this device";
}
