import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The system's keyring as the account's keys are kept in it. On iOS they
/// open only while the device is unlocked and stay on this device alone
/// (`unlocked_this_device`): the default (`unlocked`) lets them into
/// encrypted backups, restored on another device, and
/// `first_unlock_this_device` leaves them readable on a locked phone once it
/// was unlocked after starting, what forensic tools read from a stolen one
/// (the reading of the fixes); and never into iCloud Keychain (not
/// `synchronizable`). Nothing decrypts with them while the device is locked.
///
/// On macOS they are in the login keychain ([loginKeychain]), as on Linux in
/// libsecret's and on Windows in the Credential Manager.
const accountKeyStorage = FlutterSecureStorage(
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.unlocked_this_device,
  ),
  mOptions: loginKeychain,
);

/// The system's keyring as the apps keep their other secrets in it (a
/// Jellyfin token), on macOS in the login keychain ([loginKeychain]).
const keyringStorage = FlutterSecureStorage(mOptions: loginKeychain);

/// macOS's login keychain, not its data-protection keychain, which refuses
/// an app signed without a development team and its keychain entitlement
/// (-34018, "A required entitlement is not present"), as every build from
/// source is (the developer's choice, 16 Dec 2026). It is locked with the
/// login, not with the screen, and goes into Time Machine's backups,
/// encrypted with the login's password; an accessibility asked for is the
/// data-protection keychain's alone, so none is. macOS asks once whether a
/// build signed anew may read what an earlier one kept.
const loginKeychain = MacOsOptions(usesDataProtectionKeychain: false);
