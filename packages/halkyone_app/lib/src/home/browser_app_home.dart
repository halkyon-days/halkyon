import 'package:halkyone_app/src/auth/data/account_wait_store.dart';
import 'package:halkyone_app/src/home/app_home.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/keeping/browser_sign_in_keeping.dart';
import 'package:halkyone_app/src/password/data/account_key_store.dart';
import 'package:halkyone_app/src/sync/storage_keeping.dart';
import 'package:halkyone_browser/halkyone_browser.dart';
import 'package:halkyone_content/halkyone_content.dart' show PersonPlaces;
import 'package:halkyone_core/halkyone_core.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// [AppHome] in a browser (Halkyon's ADR 0046, D10, D11, D14, D15): on
/// [shelf], the app's IndexedDB database, the device's own documents at its
/// top; [builtIn]'s people on `people/` (each person's place a shelf of
/// it, D11) and what *Keep me signed in* keeps on `keeping/`. A web app has
/// [builtIn] alone, the instance whose subdomain serves it (D10); with
/// [otherInstances], as the reading companion keeps any the person chooses
/// (Halkyon's ADR 0047, D12), every other has the same under
/// `instances/<name>/`, named as a device names its folder
/// ([Instance.placeName]), its people's databases under that prefix.
class BrowserAppHome(
  @override final DocumentShelf shelf, {
  required final Instance builtIn,

  /// Whether instances other than [builtIn] are kept; refused otherwise.
  final bool otherInstances = false,

  /// Deletes the other people's databases as a person's place opens.
  required final BrowserDatabases databases,

  /// Seals what *Keep me signed in* keeps: the browser's own key.
  required final TextSealer sealer,

  /// Whether the browser keeps it all (D5), which Settings › Sync says.
  required final StorageKeeping storage,
}) implements AppHome {
  final _homes = <String, BrowserInstanceHome>{};

  /// The home of [instance]: [builtIn]'s, or another's where
  /// [otherInstances] are kept; any other is refused (D10).
  @override
  BrowserInstanceHome of(Instance instance) {
    final (place, prefix) = _placeOf(instance);
    return _homes[prefix] ??= BrowserInstanceHome(
      people: place.shelf('people'),
      places: BrowserPersonPlaces(place, databases, prefix: prefix),
      keeping: BrowserSignInKeeping(place.shelf('keeping'), sealer),
    );
  }

  /// Whether the browser had an account before: someone kept on [builtIn].
  Future<bool> usedBefore() async => (await shelf.shelves()).contains('people');

  /// Deletes what the browser holds of the account on [instance]: its
  /// people, their databases, and what *Keep me signed in* keeps. A
  /// database still open (in another tab) keeps its person, so a later
  /// [forget] still finds it, and the error is thrown once the rest went,
  /// the keeping among it. The session stays valid on the instance
  /// until it expires.
  Future<void> forget(Instance instance) async {
    final (place, prefix) = _placeOf(instance);
    _homes.remove(prefix);
    try {
      await BrowserPersonPlaces(place, databases, prefix: prefix).wipeAll();
    } finally {
      // Nobody stays signed in, even while a database waits to go.
      await place.deleteShelf('keeping');
    }
    if (instance == builtIn) {
      await shelf.deleteShelf('people');
    } else {
      await shelf.shelf('instances').deleteShelf(instance.placeName);
    }
  }

  /// Whether [a] and [b] are kept in one place: as on a device
  /// (`InstanceStorage.sharesWith`), addresses whose names are the same,
  /// never [builtIn].
  bool sharesWith(Instance a, Instance b) =>
      a != b && a != builtIn && b != builtIn && a.placeName == b.placeName;

  /// The shelf [instance]'s people and keeping are on, and its databases'
  /// prefix.
  (DocumentShelf, String) _placeOf(Instance instance) {
    if (instance == builtIn) {
      return (shelf, '');
    }
    if (!otherInstances) {
      throw ArgumentError.value(
        instance.name,
        'instance',
        'Not the instance that serves the app',
      );
    }
    final name = instance.placeName;
    return (shelf.shelf('instances').shelf(name), 'instances/$name/');
  }
}

/// [InstanceHome] in a browser: the session, the keys and the wait as
/// [keeping] holds them.
class BrowserInstanceHome({
  @override required final DocumentShelf people,
  @override required final PersonPlaces places,
  @override required final BrowserSignInKeeping keeping,
}) implements InstanceHome {
  @override
  ClientAuthSuccessStorage get session => keeping.session;

  @override
  AccountKeyStore get accountKeys => keeping.accountKeys;

  @override
  AccountWaitStore get waits => keeping.waits;
}
