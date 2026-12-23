import 'dart:convert';
import 'dart:developer';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/password/data/account_key_storage.dart';

/// Where the device keeps the wait of an account on one instance (Halkyon
/// Halkyon's ADR 0021, D31), across the app's starts. Tests keep it in memory.
abstract interface class AccountWaitStore() {
  /// The wait kept; null where none is, or what is kept can't be read as
  /// one.
  Future<AccountWait?> read();

  /// Keeps [wait] in place of the one kept; null forgets it.
  Future<void> keep(AccountWait? wait);
}

/// [AccountWaitStore] in the system's keyring, as the account's keys are
/// (`accountKeyStorage`): the pass asks for the account's state and
/// deletes a new one, so it stays on this device alone. Under [_key], the
/// instance's own (`InstanceStorage.waitOf`).
class SecureAccountWaitStore(
  final String _key, {
  final FlutterSecureStorage _storage = accountKeyStorage,
}) implements AccountWaitStore {
  @override
  Future<AccountWait?> read() async {
    final kept = await _storage.read(key: _key);
    if (kept == null) {
      return null;
    }
    try {
      return AccountWait.fromJson(jsonDecode(kept));
    } on Object catch (error) {
      // Its type only: its message may hold the pass.
      log('Unreadable wait: ${error.runtimeType}', name: 'Auth');
      return null;
    }
  }

  @override
  Future<void> keep(AccountWait? wait) async {
    if (wait == null) {
      await _storage.delete(key: _key);
      return;
    }
    await _storage.write(key: _key, value: jsonEncode(wait.toJson()));
  }
}
