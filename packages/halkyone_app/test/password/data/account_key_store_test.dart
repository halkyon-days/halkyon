import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

/// A keyring noting what it is asked, in order.
final class _Recording() extends Fake implements FlutterSecureStorage {
  final calls = <String>[];

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => calls.add('delete $key');

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => calls.add('write $key');
}

/// One accessibility's view of an Apple device's keychain ([entries]: each
/// key's accessibility and value): a read finds only the entries of its
/// own accessibility, a delete an entry of any; [locked] where it can't be
/// read now.
final class _AppleKeychain(
  final Map<String, (String, String)> entries,
  final String accessibility, {
  final bool locked = false,
}) extends Fake implements FlutterSecureStorage {
  @override
  Future<Map<String, String>> readAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (locked) {
      throw PlatformException(code: 'Unexpected security result code');
    }
    return {
      for (final MapEntry(:key, value: (kind, value)) in entries.entries)
        if (kind == accessibility) key: value,
    };
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => entries.remove(key);
}

void main() {
  // macOS keeps them in the login keychain, which takes no accessibility
  // (the developer's choice, 16 Dec 2026; account_key_storage_test.dart).
  test("the account's keys open only while an iPhone or iPad is unlocked, "
      'and stay on it: never in a backup restored elsewhere, nor in iCloud '
      'Keychain (the reading of the fixes)', () {
    final options = accountKeyStorage.iOptions;
    expect(options.accessibility, KeychainAccessibility.unlocked_this_device);
    expect(options.synchronizable, isFalse);
  });

  test('keeping keys deletes what the keyring held for that person first: '
      'an entry kept with another accessibility is never left, nor makes '
      'the write fail', () async {
    final keyring = _Recording();
    final store = SecureAccountKeyStore('learn', storage: keyring);

    await store.keep(
      'anna',
      UnlockedAccountKeys(
        encryptionPublicKey: Uint8List(32),
        encryptionSecretKey: Uint8List(32),
        signingPublicKey: Uint8List(32),
        signingSecretKey: Uint8List(64),
      ),
    );

    expect(keyring.calls, ['delete learn:anna', 'write learn:anna']);
  });

  group('forgetting the keys of everyone but one (the short reading, L5)', () {
    Map<String, (String, String)> keychain() => {
      // Kept by builds before, with the accessibilities they kept them with.
      'learn:anna': ('first_unlock_this_device', 'a'),
      'learn:ben': ('unlocked', 'b'),
      'learn:carl': ('unlocked_this_device', 'c'),
      'learn:dana': ('unlocked_this_device', 'd'),
      'todo:emil': ('first_unlock_this_device', 'e'),
    };

    test('deletes those kept with another accessibility too, by name, and '
        "nothing of another instance's", () async {
      final entries = keychain();
      final store = SecureAccountKeyStore(
        'learn',
        storage: _AppleKeychain(entries, 'unlocked_this_device'),
        formerly: [
          _AppleKeychain(entries, 'first_unlock_this_device'),
          _AppleKeychain(entries, 'unlocked'),
        ],
      );

      await store.forgetAllBut('carl');

      expect(entries.keys, unorderedEquals(['learn:carl', 'todo:emil']));
    });

    test('an accessibility that cannot be read now holds back nothing '
        'else', () async {
      final entries = keychain();
      final store = SecureAccountKeyStore(
        'learn',
        storage: _AppleKeychain(entries, 'unlocked_this_device'),
        formerly: [
          _AppleKeychain(entries, 'first_unlock_this_device', locked: true),
          _AppleKeychain(entries, 'unlocked'),
        ],
      );

      await store.forgetAllBut(null);

      expect(
        entries.keys,
        unorderedEquals(['learn:anna', 'todo:emil']),
      );
    });
  });
}
