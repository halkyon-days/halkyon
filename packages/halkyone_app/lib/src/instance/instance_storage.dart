import 'dart:io';

import 'package:halkyone_app/src/auth/data/account_wait_store.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/password/data/account_key_storage.dart';
import 'package:halkyone_app/src/password/data/account_key_store.dart';
import 'package:path/path.dart' as p;
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// Where the device keeps what it holds of the account on each instance, in
/// the app's support folder [_support]. The instance the build names keeps
/// it where installs did before there was a choice: `people/`, and the
/// session under Serverpod's own key. Every other has a folder of its own,
/// `instances/<name>/`, and a key of its own.
class InstanceStorage(
  final String _support, {

  /// The instance the build names.
  required final Instance builtIn,
}) {
  /// Whether the device had an account before there was a choice: one on
  /// [builtIn].
  bool usedBefore() => _peopleOfBuiltIn.existsSync();

  /// The folder of the people of [instance] (see `PersonFolders`).
  Directory peopleOf(Instance instance) => instance == builtIn
      ? _peopleOfBuiltIn
      : Directory(p.join(_folderOf(instance).path, 'people'));

  /// The key [instance]'s session is kept under; null for Serverpod's own.
  String? sessionKeyOf(Instance instance) => instance == builtIn
      ? null
      : 'serverpod_auth_success_key@${instance.placeName}';

  /// The prefix [instance]'s account keys are kept under in the keyring
  /// (`SecureAccountKeyStore`, ADR 0017).
  String keysOf(Instance instance) => instance == builtIn
      ? 'halkyon_account_keys'
      : 'halkyon_account_keys@${instance.placeName}';

  /// The key an account's wait for [instance]'s operator is kept under in
  /// the keyring (`SecureAccountWaitStore`, Halkyon's ADR 0021, D31).
  String waitOf(Instance instance) => instance == builtIn
      ? 'halkyon_account_wait'
      : 'halkyon_account_wait@${instance.placeName}';

  /// Deletes what the device holds of the account on [instance]: its
  /// people's folder, its session, its account's keys and its wait. The
  /// session itself stays valid on the instance until it expires, as does
  /// the wait's pass, for 30 days. What the build's own instance held on
  /// halkyond (`core/` beside `people/`) stays, for the person to remove by
  /// hand (Halkyon's ADR 0084, D10).
  Future<void> forget(Instance instance) async {
    final folder = instance == builtIn ? _peopleOfBuiltIn : _folderOf(instance);
    try {
      await folder.delete(recursive: true);
    } on PathNotFoundException {
      // Nothing was kept.
    }
    await SecureClientAuthSuccessStorage(
      secureStorage: keyringStorage,
      authSuccessStorageKey: sessionKeyOf(instance),
    ).set(null);
    await SecureAccountKeyStore(keysOf(instance)).forgetAllBut(null);
    await SecureAccountWaitStore(waitOf(instance)).keep(null);
  }

  /// Whether the device keeps [a] and [b], two instances, in one place:
  /// their addresses differ only in what their places' names leave out,
  /// the scheme above all (`http://` and `https://` on one host; the
  /// reading of the fixes). The names stay as installs made them, so such
  /// addresses are one account on the device (`InstanceChoice`): choosing
  /// one puts it in the other's place, and removing one forgets nothing the
  /// other uses. The build's own instance keeps its place apart.
  bool sharesWith(Instance a, Instance b) =>
      a != b && a != builtIn && b != builtIn && a.placeName == b.placeName;

  Directory get _peopleOfBuiltIn => Directory(p.join(_support, 'people'));

  Directory _folderOf(Instance instance) =>
      Directory(p.join(_support, 'instances', instance.placeName));
}
