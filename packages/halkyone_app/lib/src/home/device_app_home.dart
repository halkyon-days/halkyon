import 'dart:io';

import 'package:halkyone_app/src/auth/data/account_wait_store.dart';
import 'package:halkyone_app/src/home/app_home.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_storage.dart';
import 'package:halkyone_app/src/keeping/sign_in_keeping.dart';
import 'package:halkyone_app/src/password/data/account_key_storage.dart';
import 'package:halkyone_app/src/password/data/account_key_store.dart';
import 'package:halkyone_app/src/person/person_folders.dart';
import 'package:halkyone_core/file_documents.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// [AppHome] on a device (Halkyon's ADR 0046, D15): the app's support
/// folder [_support] and the system's keyring, each instance where
/// [storage] keeps it.
class DeviceAppHome(
  final String _support, {

  /// Where each instance's account is kept, which the instances' choice
  /// forgets.
  required final InstanceStorage storage,
}) implements AppHome {
  @override
  late final DocumentShelf shelf = FileDocumentShelf(Directory(_support));

  @override
  DeviceInstanceHome of(Instance instance) =>
      DeviceInstanceHome(storage, instance);
}

/// [InstanceHome] on a device: the people's folders of [_instance] and its
/// entries in the keyring, named as [_storage] names them.
class DeviceInstanceHome(
  final InstanceStorage _storage,
  final Instance _instance,
) implements InstanceHome {
  Directory get _people => _storage.peopleOf(_instance);

  @override
  late final ClientAuthSuccessStorage session = SecureClientAuthSuccessStorage(
    // in macOS's login keychain, as the account's keys (the developer's
    // choice, 16 Dec 2026)
    secureStorage: keyringStorage,
    authSuccessStorageKey: _storage.sessionKeyOf(_instance),
  );

  @override
  late final AccountKeyStore accountKeys = SecureAccountKeyStore(
    _storage.keysOf(_instance),
  );

  @override
  late final AccountWaitStore waits = SecureAccountWaitStore(
    _storage.waitOf(_instance),
  );

  @override
  late final DocumentShelf people = FileDocumentShelf(_people);

  /// Each person's folder, as the folders themselves, for an app that
  /// keeps files of its own in them and stays off the web (D1).
  @override
  late final PersonFolders places = PersonFolders(_people);

  @override
  SignInKeeping get keeping => const DeviceSignInKeeping();
}
