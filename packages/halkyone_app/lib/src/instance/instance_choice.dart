import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_store.dart';

/// The instances this device keeps an account on, and the one the app uses
/// (as Moshidon does): each account stays signed in, with its own folder
/// and session, one in use at a time. Switching back is
/// instant; signing out ends only the one in use, and removing one from the device forgets what it held of it.
class InstanceChoice(
  final InstanceStore _store, {

  /// The instance the build names: the one installs used before there was
  /// a choice, offered first to new ones.
  required final Instance builtIn,

  /// Deletes what the device holds of the account on an instance: its
  /// people's folder and its session.
  required final Future<void> Function(Instance instance) forget,

  /// Whether [builtIn] is used even over plain HTTP to another machine: in
  /// development builds, whose instance is the developer's own server (an
  /// Android emulator reaches it as 10.0.2.2), never in releases.
  final bool allowsInsecureBuiltIn = kDebugMode,

  /// Whether the device keeps two instances in one place
  /// (`InstanceStorage.sharesWith`): such addresses are one account here.
  /// Required, so no app forgets it and removes a folder another instance
  /// uses (the short reading).
  required final bool Function(Instance a, Instance b) sharesStorage,

  /// Whether the person may use other instances here: everywhere but a web
  /// app, which uses the one serving it alone ([InstanceChoice.only]).
  final bool switchable = true,
}) extends ChangeNotifier {
  /// A web app's choice (Halkyon's ADR 0046, D10): [instance], the one
  /// whose subdomain serves it, in use from the start, and no other.
  factory only(Instance instance) => InstanceChoice(
    _NoStore(),
    builtIn: instance,
    forget: (_) async {},
    sharesStorage: (a, b) => a == b,
    switchable: false,
  ).._only(instance);

  Instance? _current;
  var _known = const <Instance>[];

  void _only(Instance instance) {
    _current = instance;
    _known = [instance];
  }

  /// The instance in use; null until one is chosen.
  Instance? get current => _current;

  /// Those the device keeps an account on, in the order they were added.
  List<Instance> get known => _known;

  /// Reads what was chosen. An install from before there was a choice
  /// ([usedBefore]: it has an account already) goes on with [builtIn]
  /// without asking.
  Future<void> load({required bool usedBefore}) async {
    switch (await _store.read()) {
      case (:final current, :final known):
        _current = current;
        _known = known;
      case null when usedBefore:
        await use(builtIn);
        return;
      case null:
        break;
    }
    notifyListeners();
  }

  /// Whether the app may open [instance]: reached securely
  /// ([Instance.isSecure]), or in a development build the build's own.
  /// One kept from before that isn't (an instance added over plain HTTP
  /// when the app still took it) stays in the list, never opened, until
  /// the person leaves it ([leave]).
  bool allows(Instance instance) =>
      instance.isSecure || (allowsInsecureBuiltIn && instance == builtIn);

  /// Leaves [instance], one the app no longer allows, for the first one it
  /// allows (the build's own when there is no other), and if [forget]
  /// forgets the account on it as [remove] does.
  Future<void> leave(Instance instance, {required bool forget}) async {
    final next =
        _known.where((each) => each != instance && allows(each)).firstOrNull ??
        builtIn;
    await use(next);
    if (forget) {
      await remove(instance);
    }
  }

  /// Uses [instance], keeping its account on the device from now on. An
  /// address the device keeps in the place of one it knows ([sharesStorage]:
  /// `https://` for `http://` on one host) takes that one's place in the
  /// list, as both are the one account here (the reading of the fixes).
  Future<void> use(Instance instance) async {
    _current = instance;
    if (!_known.contains(instance)) {
      final twin = _known.indexWhere((each) => sharesStorage(each, instance));
      _known = [
        for (final (index, each) in _known.indexed)
          if (index == twin) instance else each,
        if (twin < 0) instance,
      ];
    }
    await _write(instance);
    notifyListeners();
  }

  /// Forgets the account on [instance], one not in use: what the device
  /// holds of it goes, unless another address it knows is kept in the same
  /// place ([sharesStorage]), whose account that is too. What it synced
  /// stays on the instance.
  Future<void> remove(Instance instance) async {
    final current = _current;
    if (instance == current || current == null) {
      return;
    }
    if (!_known.any((each) => sharesStorage(each, instance))) {
      await forget(instance);
    }
    _known = [
      for (final each in _known)
        if (each != instance) each,
    ];
    await _write(current);
    notifyListeners();
  }

  Future<void> _write(Instance current) =>
      _store.write((current: current, known: _known));
}

/// Where [InstanceChoice.only] keeps nothing: its one instance is the page's.
final class _NoStore() implements InstanceStore {
  @override
  Future<InstanceList?> read() async => null;

  @override
  Future<void> write(InstanceList instances) async {}
}
