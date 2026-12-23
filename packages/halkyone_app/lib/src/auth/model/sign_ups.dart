/// Who may make an account on an instance, as its operator says (Halkyon
/// Halkyon's ADR 0021, D19).
enum SignUps() {
  /// Anyone.
  open,

  /// Anyone, each new account waiting for the operator's approval.
  approval,

  /// Nobody: only the accounts there are sign in.
  closed,
}
