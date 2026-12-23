import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show accountKeyStorage, keyringStorage;

void main() {
  // macOS's data-protection keychain refuses an app signed without a team and
  // its keychain entitlement (-34018), as every build from source is: the
  // login keychain, as libsecret on Linux and the Credential Manager on
  // Windows (the developer's choice, 16 Dec 2026).
  test("the account's keys on macOS are in the login keychain", () {
    expect(
      accountKeyStorage.mOptions.toMap(),
      containsPair('usesDataProtectionKeychain', 'false'),
    );
  });

  test('other secrets on macOS are in the login keychain too', () {
    expect(
      keyringStorage.mOptions.toMap(),
      containsPair('usesDataProtectionKeychain', 'false'),
    );
  });

  test(
    "the account's keys on iOS open only while unlocked, on this device",
    () {
      expect(
        accountKeyStorage.iOptions.toMap(),
        containsPair('accessibility', 'unlocked_this_device'),
      );
    },
  );
}
