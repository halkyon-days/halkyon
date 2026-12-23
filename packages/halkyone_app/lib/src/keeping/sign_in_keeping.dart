/// Whether the device keeps a person signed in once the app is closed
/// (Halkyon's ADR 0046, D12, D14, D15): a device always does, in its
/// keyring; the browser only while the person chose *Keep me signed in*
/// for this session, offered on the web alone.
abstract interface class SignInKeeping() {
  /// Whether the person chooses: the browser's sign-in screens show the
  /// box and Settings the switch.
  bool get offered;

  /// Whether the session is kept beyond this page.
  Future<bool> kept();

  /// Keeps the session beyond this page, or no longer: what was kept is
  /// deleted, and the key it was sealed with forgotten.
  Future<void> keep({required bool kept});

  /// The box of the sign-in under way, applied once it sets a session or a
  /// wait; null takes it back, as a sheet closed without signing in does.
  void choose({required bool? kept});
}

/// [SignInKeeping] on a device: its keyring keeps everyone signed in, and
/// there is nothing to choose.
final class const DeviceSignInKeeping() implements SignInKeeping {
  @override
  bool get offered => false;

  @override
  Future<bool> kept() async => true;

  @override
  Future<void> keep({required bool kept}) async {
    if (!kept) {
      throw UnsupportedError("A device's keyring keeps the session");
    }
  }

  @override
  void choose({required bool? kept}) {}
}
