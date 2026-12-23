import 'dart:convert';

import 'package:halkyone_vscode/halkyone_vscode.dart';

/// A VM of [FakeMultipass]'s.
class FakeVm({required final String release, required final String cloudInit}) {
  String state = 'Running';

  /// Whether it was asked to stop in a while.
  bool stopsLater = false;

  /// What the extension marked it finished with.
  String? mark;
  final keys = <String>[];

  /// What its scenarios left in it.
  bool used = false;

  /// Its snapshots' names.
  final snapshots = <String>{};
}

/// A `multipass` without VMs, which keeps what one would. [script] answers
/// the scenarios' scripts.
class FakeMultipass() implements CommandRunner {
  final vms = <String, FakeVm>{};

  /// Every command's arguments, but what only asks.
  final commands = <List<String>>[];
  String version = '1.17.2';
  bool installed = true;

  /// How cloud-init ends in a new VM.
  int cloudInitExit = 0;

  /// How `launch` ends; not with 0, the VM is there, unfinished.
  int launchExit = 0;

  /// How `snapshot` ends.
  int snapshotExit = 0;

  /// Scripts run: which VM, the seed and the script.
  final scripts = <({String vm, String seed, String text})>[];
  CommandResult Function(String text) script = (_) => ok();

  static CommandResult ok([String out = '']) =>
      (exitCode: 0, out: out, err: '');
  static CommandResult failed(String err, [int exitCode = 2]) =>
      (exitCode: exitCode, out: '', err: err);

  /// The first words of [commands].
  List<String> get did => [
    for (final command in commands)
      if (command.first == 'launch')
        'launch ${command[command.indexOf('--name') + 1]}'
      else
        '${command.first} ${command.last}',
  ];

  @override
  Future<CommandResult?> run(
    String executable,
    List<String> arguments, {
    String input = '',
  }) async {
    await Future<void>.value();
    if (!installed) {
      return null;
    }
    switch (arguments) {
      case ['version', ...]:
        return ok(jsonEncode({'multipass': version, 'multipassd': version}));
      case ['list', '--snapshots', ...]:
        return ok(
          jsonEncode({
            'errors': <String>[],
            'info': {
              for (final MapEntry(key: name, value: vm) in vms.entries)
                if (vm.snapshots.isNotEmpty)
                  name: {
                    for (final snapshot in vm.snapshots)
                      snapshot: {'comment': '', 'parent': ''},
                  },
            },
          }),
        );
      case ['list', ...]:
        return ok(
          jsonEncode({
            'list': [
              for (final MapEntry(key: name, value: vm) in vms.entries)
                {
                  'name': name,
                  // as 1.17.2 says it
                  'state': vm.stopsLater ? 'Delayed Shutdown' : vm.state,
                  'ipv4': <String>[],
                },
            ],
          }),
        );
      case ['info', ..., final name]:
        return vms.containsKey(name)
            ? ok(
                jsonEncode({
                  'errors': <String>[],
                  'info': {
                    name: {
                      'ipv4': ['192.168.64.5'],
                    },
                  },
                }),
              )
            : failed('instance "$name" does not exist');
      case ['launch', ...]:
        commands.add(arguments);
        final name = arguments[arguments.indexOf('--name') + 1];
        if (vms.containsKey(name)) {
          return failed('instance "$name" already exists');
        }
        vms[name] = FakeVm(release: arguments.last, cloudInit: input);
        return launchExit == 0 ? ok() : failed('timed out', launchExit);
      case ['snapshot', '--name', final snapshot, final name]:
        commands.add(arguments);
        if (vms[name]!.state != 'Stopped') {
          return failed('Multipass can only take snapshots of stopped VMs');
        }
        if (snapshotExit != 0) {
          return failed('no space', snapshotExit);
        }
        vms[name]!.snapshots.add(snapshot);
        return ok();
      case ['restore', '--destructive', final of]:
        commands.add(arguments);
        final [name, snapshot] = of.split('.');
        if (vms[name]!.state != 'Stopped' ||
            !vms[name]!.snapshots.contains(snapshot)) {
          return failed('cannot restore $of');
        }
        vms[name]!
          ..used = false
          ..keys.clear();
        return ok();
      case ['stop', '--cancel', final name]:
        commands.add(arguments);
        vms[name]!.stopsLater = false;
        return ok();
      case ['stop', '--time', _, final name]:
        commands.add(arguments);
        vms[name]!.stopsLater = true;
        return ok();
      case [
        'exec',
        _,
        final name,
        '--',
        'bash',
        '-c',
        _,
        'halkyon',
        ...final command,
      ]:
        final vm = vms[name];
        if (vm?.state != 'Running') {
          // as 1.17.2 ends, as a command may too
          return failed('instance "$name" is not running');
        }
        final ended = _exec(name, vm!, command, input);
        return (
          exitCode: ended.exitCode,
          out: ended.out,
          err: '${ended.err}\nhalkyon-exit:${ended.exitCode}\n',
        );
      case [final verb, ..., final name]:
        commands.add(arguments);
        final vm = vms[name];
        if (vm == null) {
          return failed('instance "$name" does not exist');
        }
        switch (verb) {
          case 'start':
            vm.state = 'Running';
          case 'stop':
            vm
              ..state = 'Stopped'
              ..stopsLater = false;
          case 'delete':
            vms.remove(name);
        }
        return ok();
    }
    throw UnsupportedError('$arguments');
  }

  CommandResult _exec(
    String name,
    FakeVm vm,
    List<String> command,
    String input,
  ) {
    switch (command) {
      case ['cloud-init', ...]:
        return (exitCode: cloudInitExit, out: 'status', err: '');
      case ['sudo', 'tail', ...]:
        return ok('E: Unable to locate package gti\n');
      case ['cat', _]:
        return switch (vm.mark) {
          final mark? => ok(mark),
          null => failed('No such file', 1),
        };
      case ['env', final seed, ...]:
        scripts.add((vm: name, seed: seed, text: input));
        vm.used = true;
        return script(input);
      case ['bash', '-c', final text] when text.contains('authorized_keys'):
        if (!vm.keys.contains(input)) {
          vm.keys.add(input);
        }
        return ok();
      case ['bash', '-c', final text] when text.contains('ssh_host'):
        return ok('ssh-ed25519 HOSTKEY root@vm\necdsa-sha2 OTHER root@vm\n');
      case ['bash', '-c', final text] when text.contains('sudo tee'):
        vm.mark = input;
        return ok();
    }
    throw UnsupportedError('$command');
  }
}

/// A [DeviceStore] in memory.
class MemoryStore() implements DeviceStore {
  final kept = <String, String>{};

  @override
  Future<String?> read(String key) async => kept[key];

  @override
  Future<void> write(String key, String value) async => kept[key] = value;
}

/// A `~/.ssh` in memory, whose `ssh-keygen` is [keygen].
class FakeSshFolder() implements SshFolder {
  final files = <String, String>{};

  late final CommandRunner keygen = _Keygen(this);

  @override
  String absolute(String path) => '/home/ada/.ssh/$path';

  @override
  Future<String?> read(String path) async => files[path];

  @override
  Future<void> write(String path, String text) async => files[path] = text;

  @override
  Future<void> delete(String path) async => files.remove(path);
}

class _Keygen(final FakeSshFolder _folder) implements CommandRunner {
  var _made = 0;

  @override
  Future<CommandResult?> run(
    String executable,
    List<String> arguments, {
    String input = '',
  }) async {
    final path = arguments.last.substring('/home/ada/.ssh/'.length);
    if (executable != 'ssh-keygen' || _folder.files.containsKey(path)) {
      throw UnsupportedError('$executable would ask: $arguments');
    }
    _folder.files[path] = 'private';
    _folder.files['$path.pub'] = 'ssh-ed25519 KEY${++_made} halkyon\n';
    return FakeMultipass.ok();
  }
}
