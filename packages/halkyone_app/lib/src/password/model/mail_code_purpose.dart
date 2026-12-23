/// What a code by mail is for (ADR 0017): asked for with it, and taken by
/// the instance for that alone; its mail says what it would do.
enum MailCodePurpose() {
  /// Proving the address of a new account, or of a password set up while
  /// signed in.
  signUp,

  /// Signing in, with the password, to an account whose setup never
  /// finished.
  finishSetup,

  /// Asking for the reset of a lost authenticator.
  authenticatorReset,

  /// Asking for, or carrying out, the reset of the whole account.
  accountReset,

  /// Deleting an account whose setup never finished.
  deletion,

  /// Proving, signed in, the account's own address to give it its first
  /// password: a session alone sets none.
  firstPassword,
}
