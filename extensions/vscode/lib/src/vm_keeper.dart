import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/src/multipass.dart';
import 'package:halkyone_vscode/src/ssh_access.dart';

/// Where the extension keeps small things on this device.
abstract interface class DeviceStore() {
  /// What is kept under [key]; null for nothing.
  Future<String?> read(String key);

  /// Keeps [value] under [key].
  Future<void> write(String key, String value);
}

/// What practising in an environment takes on this device.
sealed class const VmPlan() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Its VM is there; at most it is started.
final class const VmThere() extends VmPlan;

/// It is launched, minutes and a download: to be agreed to first.
final class const VmLaunch({
  /// Whether one is there already that its author's changes made stale, or
  /// that was never finished: it is deleted first.
  required final bool replaces,

  /// The VMs deleted to make room.
  final List<KeptVm> deletes = const [],
}) extends VmPlan {
  @override
  List<Object?> get props => [replaces, deletes];
}

/// How far [VmKeeper.prepare] is.
enum VmStage() {
  deleting,
  launching,
  installing,

  /// Back to how it was launched, for an environment whose scenarios each get
  /// a fresh VM.
  restoring,
  starting,
}

/// An environment whose tools couldn't be installed; [log] is the end of
/// what cloud-init wrote.
class const SetUpFailed(final String log) implements Exception {
  @override
  String toString() => 'SetUpFailed: $log';
}

/// A VM of the extension's on this device. Its [lastPractised] is null where
/// this editor never practised in it.
final class const KeptVm({
  required final String name,
  required final VmState state,

  /// Its environment's title when it was last practised in.
  final String? title,
  final DateTime? lastPractised,
}) with Equatable {
  @override
  List<Object?> get props => [name, state, title, lastPractised];
}

/// A VM per environment (ADR 0082, D7), launched the first time it is
/// practised in, at most `atMost` kept and one running at a time. Only VMs
/// it named are ever touched. An environment's cloud-init goes to Multipass
/// as its author wrote it; that a VM is finished is marked inside it, so that
/// another editor on this device takes it as it is.
class VmKeeper(
  final Multipass _multipass,
  final DeviceStore _store, {

  /// What lets the editor's remote window in.
  required final SshAccess _ssh,
  required final int Function() _atMost,
}) {
  /// The VM of the environment [id]: the end of the id, which is random
  /// where its start is the time it was made.
  static String nameOf(String id) {
    final letters = id.toLowerCase().replaceAll(RegExp('[^0-9a-f]'), '');
    if (letters.length < _idLetters) {
      throw ArgumentError.value(id, 'id', 'no UUID');
    }
    return '$_prefix${letters.substring(letters.length - _idLetters)}';
  }

  static const _prefix = 'halkyon-';
  static const _idLetters = 12;
  static final _ours = RegExp('^$_prefix[0-9a-f]{$_idLetters}\$');
  static const _practisedKey = 'practised';
  static const _fresh = 'fresh';
  static const _mark = '/var/lib/halkyon/environment';

  /// The extension's VMs on this device, the one practised in last first.
  Future<List<KeptVm>> vms() async {
    final practised = await _practised();
    return [
      for (final MapEntry(key: name, value: state)
          in (await _multipass.list()).entries)
        if (_ours.hasMatch(name))
          KeptVm(
            name: name,
            state: state,
            title: practised[name]?.title,
            lastPractised: practised[name]?.at,
          ),
    ]..sort(
      (a, b) => (b.lastPractised ?? _never).compareTo(
        a.lastPractised ?? _never,
      ),
    );
  }

  /// What practising in [environment] takes. A VM this editor didn't finish
  /// is started to be asked, which changes nothing in it.
  Future<VmPlan> plan(LinkEnvironment environment) async {
    final name = nameOf(environment.id);
    final all = await vms();
    final there = all.where((vm) => vm.name == name).firstOrNull;
    if (there != null && await _finished(there, environment)) {
      return const VmThere();
    }
    final others = [
      for (final vm in all)
        if (vm.name != name) vm,
    ];
    final room = _atMost() - 1;
    return VmLaunch(
      replaces: there != null,
      deletes: others.skip(room < 0 ? 0 : room).toList(),
    );
  }

  /// Makes [environment]'s VM ready and the only one running, doing [plan],
  /// which the learner agreed to; its name. Where every scenario gets a fresh
  /// VM, one starting ([forScenario]) has it taken back to how it was
  /// launched; a scenario going on finds it as it was left.
  Future<String> prepare(
    LinkEnvironment environment,
    VmPlan plan, {
    bool forScenario = false,
    void Function(VmStage stage)? onStage,
  }) async {
    final name = nameOf(environment.id);
    if (plan case VmLaunch(:final replaces, :final deletes)) {
      final gone = [if (replaces) name, for (final vm in deletes) vm.name];
      if (gone.isNotEmpty) {
        onStage?.call(VmStage.deleting);
        for (final vm in gone) {
          await delete(vm);
        }
      }
    }
    for (final vm in await vms()) {
      if (vm.state == VmState.running && vm.name != name) {
        await _multipass.stop(vm.name);
      }
    }
    if (plan is VmLaunch) {
      onStage?.call(VmStage.launching);
      await _launch(name, environment, onStage);
      if (environment.freshVm) {
        // only a stopped VM can be kept
        await _multipass.stop(name);
        await _multipass.snapshot(name, _fresh);
        onStage?.call(VmStage.starting);
        await _multipass.start(name);
      }
    } else if (environment.freshVm && forScenario) {
      onStage?.call(VmStage.restoring);
      if ((await _multipass.list())[name] == VmState.running) {
        await _multipass.stop(name);
      }
      await _multipass.restore(name, _fresh);
      onStage?.call(VmStage.starting);
      await _multipass.start(name);
    } else {
      onStage?.call(VmStage.starting);
      if ((await _multipass.list())[name] == VmState.running) {
        await _multipass.keepRunning(name);
      }
      await _multipass.start(name);
    }
    await _letIn(name);
    await practised(environment);
    return name;
  }

  /// Notes that [environment] is practised in now.
  Future<void> practised(LinkEnvironment environment) async => await _keep({
    ...await _practised(),
    nameOf(environment.id): (
      at: clock.now().toUtc(),
      fingerprint: fingerprintOf(environment),
      title: environment.title,
    ),
  });

  /// Stops [name], if it runs.
  Future<void> stop(String name) async {
    _check(name);
    if ((await _multipass.list())[name] == VmState.running) {
      await _multipass.stop(name);
    }
  }

  /// Deletes [name] for good.
  Future<void> delete(String name) async {
    _check(name);
    await _multipass.delete(name);
    await _ssh.forget(name);
    await _keep({...await _practised()}..remove(name));
  }

  /// Stops [name] in a while, unless it is prepared again before: a window
  /// closed may only be loading again.
  Future<void> stopLater(String name) async {
    _check(name);
    await _multipass.stop(name, after: const Duration(minutes: 10));
  }

  /// The VMs of environments that are gone, [there] being the ids of every
  /// one there is.
  Future<List<KeptVm>> leftOver(Iterable<String> there) async {
    final names = {for (final id in there) nameOf(id)};
    return [
      for (final vm in await vms())
        if (!names.contains(vm.name)) vm,
    ];
  }

  Future<void> _launch(
    String name,
    LinkEnvironment environment,
    void Function(VmStage stage)? onStage,
  ) async {
    await _multipass.launch(
      name,
      release: environment.release,
      cpus: environment.cpus,
      memoryMb: environment.memoryMb,
      diskGb: environment.diskGb,
      cloudInit: environment.cloudInit,
    );
    onStage?.call(VmStage.installing);
    // 2 is done too, with something it got over
    final installed = await _multipass.exec(name, const [
      'cloud-init',
      'status',
      '--wait',
    ]);
    if (installed.exitCode != 0 && installed.exitCode != 2) {
      final log = await _multipass.exec(name, const [
        'sudo',
        'tail',
        '-n',
        '40',
        '/var/log/cloud-init-output.log',
      ]);
      throw SetUpFailed(log.out.trim());
    }
    await _done(
      name,
      'sudo mkdir -p ${_folderOf(_mark)} && sudo tee $_mark >/dev/null',
      input: fingerprintOf(environment),
    );
  }

  /// Lets the editor's remote window sign in, once.
  Future<void> _letIn(String name) async {
    await _done(
      name,
      'umask 077; mkdir -p ~/.ssh && touch ~/.ssh/authorized_keys && '
      r'key=$(cat) && { grep -qxF -- "$key" ~/.ssh/authorized_keys || '
      r'printf "\n%s\n" "$key" >> ~/.ssh/authorized_keys; }',
      input: await _ssh.publicKey(),
    );
    // its address may change each time it starts
    final address = await _multipass.addressOf(name);
    final keys = await _multipass.exec(name, const [
      'bash',
      '-c',
      'cat /etc/ssh/ssh_host_*_key.pub',
    ]);
    if (address == null) {
      throw MultipassException(MultipassProblem.failed, '$name: no address');
    }
    await _ssh.allow(name, address: address, hostKeys: keys.out);
  }

  Future<void> _done(
    String name,
    String script, {
    required String input,
  }) async {
    final result = await _multipass.exec(name, [
      'bash',
      '-c',
      script,
    ], input: input);
    if (result.exitCode != 0) {
      throw MultipassException(MultipassProblem.failed, result.err.trim());
    }
  }

  Future<bool> _finished(KeptVm vm, LinkEnvironment environment) async {
    if (vm.state == VmState.deleted) {
      return false;
    }
    if (environment.freshVm && !await _multipass.hasSnapshot(vm.name, _fresh)) {
      return false;
    }
    final fingerprint = fingerprintOf(environment);
    final known = (await _practised())[vm.name];
    if (known != null) {
      return known.fingerprint == fingerprint;
    }
    if (vm.state != VmState.running) {
      await _multipass.start(vm.name);
    }
    final mark = await _multipass.exec(vm.name, const ['cat', _mark]);
    return mark.exitCode == 0 && mark.out.trim() == fingerprint;
  }

  Future<Map<String, _Practised>> _practised() async {
    final text = await _store.read(_practisedKey);
    if (text == null) {
      return const {};
    }
    final Object? kept;
    try {
      kept = jsonDecode(text);
    } on FormatException {
      return const {};
    }
    return {
      if (kept is Map<String, Object?>)
        for (final MapEntry(key: name, :value) in kept.entries)
          if (value case {
            'at': final int at,
            'fingerprint': final String fingerprint,
            'title': final String title,
          })
            name: (
              at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
              fingerprint: fingerprint,
              title: title,
            ),
    };
  }

  Future<void> _keep(Map<String, _Practised> practised) => _store.write(
    _practisedKey,
    jsonEncode({
      for (final MapEntry(key: name, :value) in practised.entries)
        name: {
          'at': value.at.millisecondsSinceEpoch,
          'fingerprint': value.fingerprint,
          'title': value.title,
        },
    }),
  );

  static void _check(String name) {
    if (!_ours.hasMatch(name)) {
      throw ArgumentError.value(name, 'name', "no VM of Halkyon's");
    }
  }

  static String _folderOf(String path) =>
      path.substring(0, path.lastIndexOf('/'));

  static final _never = DateTime.utc(0);
}

typedef _Practised = ({DateTime at, String fingerprint, String title});

/// What [environment]'s VM is made of; its title changes nothing in it, nor
/// whether its scenarios get it fresh, which its snapshot tells.
String fingerprintOf(LinkEnvironment environment) => sha256
    .convert(
      utf8.encode(
        jsonEncode([
          environment.release,
          environment.cpus,
          environment.memoryMb,
          environment.diskGb,
          environment.cloudInit,
        ]),
      ),
    )
    .toString();
