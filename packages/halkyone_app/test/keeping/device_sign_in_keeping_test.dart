import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

/// A device's keyring keeps everyone signed in (Halkyon's ADR 0046, D12):
/// there is nothing to choose.
void main() {
  test('is not offered, and always kept', () async {
    const keeping = DeviceSignInKeeping();

    expect(keeping.offered, isFalse);
    expect(await keeping.kept(), isTrue);
    await keeping.keep(kept: true);
    expect(
      () => keeping.keep(kept: false),
      throwsUnsupportedError,
      reason: 'the keyring keeps the session',
    );
  });
}
