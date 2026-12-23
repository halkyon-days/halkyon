import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// Where the device keeps the shared spaces someone else owns, which only
/// the instance can say (the sync engine knows a member's writing, not who
/// owns a space).
abstract interface class SpaceOwnerStore() {
  /// The spaces kept; none when nothing is or it can't be read.
  Future<Set<String>> read();

  /// Keeps [spaces].
  Future<void> write(Set<String> spaces);
}

/// [SpaceOwnerStore] as a JSON document on the person's shelf
/// (`space_owners.json`); one that can't be read counts as none kept.
class DocumentSpaceOwnerStore(final StoredDocument _document)
    implements SpaceOwnerStore {
  @override
  Future<Set<String>> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return const {};
      }
      return {
        for (final id in jsonDecode(text) as List)
          if (id case final String space) space,
      };
    } on Object catch (error) {
      log("The spaces' owners are unreadable", name: 'Sharing', error: error);
      return const {};
    }
  }

  @override
  Future<void> write(Set<String> spaces) =>
      _document.write(jsonEncode(spaces.toList()..sort()));
}

/// The shared spaces the person is a member of and someone else owns, on this
/// device (the developer's, 16 Nov 2026): an app lists their items apart
/// (Halkyon's Library under Saved sets). Read as the person's data opens, and
/// kept anew whenever the instance lists the person's spaces, so the tabs stay
/// put without it.
class SpaceOwners(final SpaceOwnerStore _store) {
  var _othersOwn = const <String>{};

  /// Reads the spaces kept, before the app's lists show.
  Future<void> open() async => _othersOwn = await _store.read();

  /// The spaces someone else owns, as last known.
  Set<String> get othersOwn => _othersOwn;

  /// Keeps who owns [spaces], as the instance listed them; whether that
  /// changed anything.
  Future<bool> keep(List<SpaceInfo> spaces) async {
    final othersOwn = {
      for (final space in spaces)
        if (space.role != SpaceRole.owner) space.id,
    };
    if (othersOwn.length == _othersOwn.length &&
        othersOwn.containsAll(_othersOwn)) {
      return false;
    }
    _othersOwn = othersOwn;
    await _store.write(othersOwn);
    return true;
  }
}
