/// Refused: this device holds none of the account's keys (signed in without
/// them), so it opens none of the person's data and writes none (ADR 0038,
/// D7; as Taygete's ADR 0030, D15, and Halkyon's ADR 0019 have it).
final class KeysMissing() implements Exception {
  @override
  String toString() => "KeysMissing: the account's keys aren't on this device";
}
