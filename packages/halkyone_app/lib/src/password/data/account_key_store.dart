import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:halkyone_app/src/password/data/account_key_storage.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// The keyring as builds before kept the account's keys in it on Apple's
/// systems, with other accessibilities: the default (`unlocked`), then
/// `first_unlock_this_device`. There a read finds only the entries of its
/// own accessibility, so those are found through these, and deleted by
/// name ([SecureAccountKeyStore.forgetAllBut]).
const formerAccountKeyStorages = [
  FlutterSecureStorage(),
  FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  ),
];

/// Where the device keeps the account's private keys once unlocked (ADR
/// 0017): in the system's keyring, as sessions are, one person at a time
/// per instance, gone once they sign out or another person signs in. Tests
/// keep them in memory.
abstract interface class AccountKeyStore() {
  /// Keeps [keys] as [person]'s.
  Future<void> keep(String person, UnlockedAccountKeys keys);

  /// [person]'s keys; null where none are kept, or what is kept can't be
  /// read as keys.
  Future<UnlockedAccountKeys?> read(String person);

  /// Forgets every person's keys but [person]'s (everyone's with null).
  Future<void> forgetAllBut(String? person);
}

/// [AccountKeyStore] in the system's keyring (flutter_secure_storage:
/// Android's Keystore, iOS's and macOS's Keychain, Linux's Secret Service,
/// Windows' Credential Manager), each person's under [_prefix] and their
/// ID, the instance's own prefix (`InstanceStorage.keysOf`).
class SecureAccountKeyStore(
  final String _prefix, {
  final FlutterSecureStorage _storage = accountKeyStorage,

  /// The keyring as builds before kept keys in it; by default
  /// [formerAccountKeyStorages] on Apple's systems, none elsewhere, where a
  /// read finds every entry anyway.
  final List<FlutterSecureStorage>? formerly,
}) implements AccountKeyStore {
  List<FlutterSecureStorage> get _formerly =>
      formerly ??
      (Platform.isIOS || Platform.isMacOS ? formerAccountKeyStorages : []);

  String _keyOf(String person) => '$_prefix:$person';

  /// Deletes what the keyring held for [person] first: on Apple's systems
  /// the accessibility is part of every lookup, so an entry kept with
  /// another (by a build before) would stay unseen beside it and make the
  /// write fail as a duplicate; a delete finds it whatever its
  /// accessibility.
  @override
  Future<void> keep(String person, UnlockedAccountKeys keys) async {
    await _storage.delete(key: _keyOf(person));
    await _storage.write(
      key: _keyOf(person),
      value: jsonEncode(keys.toJson()),
    );
  }

  @override
  Future<UnlockedAccountKeys?> read(String person) async {
    final kept = await _storage.read(key: _keyOf(person));
    if (kept == null) {
      return null;
    }
    try {
      return UnlockedAccountKeys.fromJson(
        jsonDecode(kept) as Map<String, Object?>,
      );
    } on Object catch (error) {
      // Its type only: never what was kept.
      log('Unreadable account keys: ${error.runtimeType}', name: 'Keys');
      return null;
    }
  }

  /// Finds the entries kept with every accessibility a build ever used and
  /// deletes each by name, which finds it whatever its accessibility (the
  /// short reading's L5): read as kept now alone, those an earlier build
  /// kept stayed after signing out, a switch of person or removing the
  /// instance. An accessibility that can't be read now (an earlier one
  /// while the device is locked) holds back none of the others; one that
  /// fails as kept now fails it, for the caller to know.
  @override
  Future<void> forgetAllBut(String? person) async {
    final found = {...(await _storage.readAll()).keys};
    for (final storage in _formerly) {
      try {
        found.addAll((await storage.readAll()).keys);
      } on PlatformException catch (error) {
        log('Keys kept before unreadable now: ${error.code}', name: 'Keys');
      }
    }
    for (final key in found) {
      if (key.startsWith('$_prefix:') &&
          (person == null || key != _keyOf(person))) {
        await _storage.delete(key: key);
      }
    }
  }
}
