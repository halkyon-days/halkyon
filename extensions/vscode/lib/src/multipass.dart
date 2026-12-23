import 'dart:convert';

/// How a command ended: its exit code and what it wrote.
typedef CommandResult = ({int exitCode, String out, String err});

/// Runs a program of this machine.
abstract interface class CommandRunner() {
  /// Runs [executable] with [arguments], each handed over as it is, never
  /// through a shell, and [input] on its standard input. Null where there is
  /// no such program.
  Future<CommandResult?> run(
    String executable,
    List<String> arguments, {
    String input = '',
  });
}

/// Where a VM stands.
enum VmState() {
  running,

  /// Stopped, or on its way to or from running.
  stopped,

  /// Deleted, to be recovered still, so that its name is taken.
  deleted,
}

/// Why Multipass didn't do what was asked.
enum MultipassProblem() {
  /// It isn't installed, or not where it is looked for.
  missing,

  /// It is older than [Multipass.oldest].
  tooOld,

  /// Launching took longer than [Multipass.launchLimit].
  launchTimedOut,

  /// The VM runs, but the editor gets no connection to it: macOS asks before
  /// an app may reach the local network, the VMs' included.
  unreachable,

  /// Anything else, which its message says.
  failed,
}

/// Multipass refusing or failing; [detail] is what it wrote.
class const MultipassException(
  final MultipassProblem problem, [
  final String detail = '',
]) implements Exception {
  @override
  String toString() => 'MultipassException(${problem.name}): $detail';
}

/// The `multipass` commands the extension uses (ADR 0082, D7).
class Multipass(
  final CommandRunner _runner, {

  /// Where it may be, the first there is taken: a name on the `PATH`, or a
  /// path.
  final List<String> Function() _places = _onPath,
}) {
  static List<String> _onPath() => const ['multipass'];

  /// The oldest the extension is tried with.
  static const oldest = (1, 17);

  /// How long a VM may take to launch, its tools installed.
  static const launchLimit = Duration(minutes: 30);

  /// Runs its arguments and says how they ended. The exit code of `exec`
  /// alone doesn't tell the command's from a failure of Multipass's own,
  /// which is 2 for a VM that isn't there (tried with 1.17.2).
  static const _tellingExit =
      r'"$@"; code=$?; printf "\nhalkyon-exit:%s\n" "$code" >&2; exit "$code"';
  static final _toldExit = RegExp(r'\nhalkyon-exit:(\d+)\s*$');

  /// The exit code of `launch` giving up waiting.
  static const _launchTimedOut = 75;

  /// Throws unless Multipass is there and new enough.
  Future<void> check() async {
    final result = await _run(['version', '--format', 'json']);
    final version = switch (_json(result.out)) {
      {'multipass': final String version} => version,
      _ => '',
    };
    final numbers = RegExp(r'^(\d+)\.(\d+)').firstMatch(version);
    if (numbers == null) {
      throw MultipassException(MultipassProblem.failed, result.out);
    }
    final major = int.parse(numbers[1]!);
    final minor = int.parse(numbers[2]!);
    if (major < oldest.$1 || (major == oldest.$1 && minor < oldest.$2)) {
      throw MultipassException(MultipassProblem.tooOld, version);
    }
  }

  /// Every VM there is, by name.
  Future<Map<String, VmState>> list() async {
    final result = await _run(['list', '--format', 'json']);
    if (_json(result.out) case {'list': final List<Object?> vms}) {
      return {
        for (final vm in vms)
          if (vm case {'name': final String name, 'state': final String state})
            name: switch (state) {
              // runs on until then, and may be kept running
              'Running' || 'Delayed Shutdown' => VmState.running,
              'Deleted' => VmState.deleted,
              _ => VmState.stopped,
            },
      };
    }
    throw MultipassException(MultipassProblem.failed, result.out);
  }

  /// Launches [name], which takes minutes.
  Future<void> launch(
    String name, {
    required String release,
    required int cpus,
    required int memoryMb,
    required int diskGb,
    required String cloudInit,
  }) async {
    await _run([
      'launch',
      '--name',
      name,
      '--cpus',
      '$cpus',
      '--memory',
      '${memoryMb}M',
      '--disk',
      '${diskGb}G',
      '--timeout',
      '${launchLimit.inSeconds}',
      if (cloudInit.trim().isNotEmpty) ...['--cloud-init', '-'],
      // content others wrote: never read as an option
      '--',
      release,
    ], input: cloudInit.trim().isEmpty ? '' : cloudInit);
  }

  /// Starts [name].
  Future<void> start(String name) => _run(['start', name]);

  /// Stops [name], [after] a while if asked to.
  Future<void> stop(String name, {Duration? after}) => _run([
    'stop',
    if (after != null) ...['--time', '${after.inMinutes}'],
    name,
  ]);

  /// Takes back a stop of [name] still to come.
  Future<void> keepRunning(String name) => _run(['stop', '--cancel', name]);

  /// Keeps [name], which is stopped, as it is now under [snapshot].
  Future<void> snapshot(String name, String snapshot) =>
      _run(['snapshot', '--name', snapshot, name]);

  /// Whether [name] was kept under [snapshot].
  Future<bool> hasSnapshot(String name, String snapshot) async {
    final result = await _run(['list', '--snapshots', '--format', 'json']);
    return switch (_json(result.out)) {
      {'info': final Map<String, Object?> info} => switch (info[name]) {
        final Map<String, Object?> snapshots => snapshots.containsKey(snapshot),
        _ => false,
      },
      _ => false,
    };
  }

  /// Takes [name], which is stopped, back to [snapshot]; what happened in it
  /// since is gone.
  Future<void> restore(String name, String snapshot) =>
      _run(['restore', '--destructive', '$name.$snapshot']);

  /// Deletes [name] for good.
  Future<void> delete(String name) => _run(['delete', '--purge', name]);

  /// The IPv4 address [name] is reached at; null while it has none.
  Future<String?> addressOf(String name) async {
    final result = await _run(['info', '--format', 'json', name]);
    return switch (_json(result.out)) {
      {'info': final Map<String, Object?> info} => switch (info[name]) {
        {'ipv4': [final String address, ...]} => address,
        _ => null,
      },
      _ => null,
    };
  }

  /// Runs [command] in [name], nothing of this machine's folders mapped into
  /// it, with [input]; how it ended. Throws where Multipass itself failed.
  Future<CommandResult> exec(
    String name,
    List<String> command, {
    String input = '',
  }) async {
    final result = await _started([
      'exec',
      '--no-map-working-directory',
      name,
      '--',
      'bash',
      '-c',
      _tellingExit,
      'halkyon',
      ...command,
    ], input: input);
    final told = _toldExit.firstMatch(result.err);
    if (told == null) {
      final said = _said(result);
      throw MultipassException(
        said.contains('No route to host')
            ? MultipassProblem.unreachable
            : MultipassProblem.failed,
        said,
      );
    }
    return (
      exitCode: int.parse(told[1]!),
      out: result.out,
      err: result.err.substring(0, told.start),
    );
  }

  Future<CommandResult> _run(
    List<String> arguments, {
    String input = '',
  }) async {
    final result = await _started(arguments, input: input);
    if (result.exitCode != 0) {
      throw MultipassException(
        arguments.first == 'launch' && result.exitCode == _launchTimedOut
            ? MultipassProblem.launchTimedOut
            : MultipassProblem.failed,
        _said(result),
      );
    }
    return result;
  }

  Future<CommandResult> _started(
    List<String> arguments, {
    required String input,
  }) async {
    for (final place in _places()) {
      final result = await _runner.run(place, arguments, input: input);
      if (result != null) {
        return result;
      }
    }
    throw const MultipassException(MultipassProblem.missing);
  }

  static String _said(CommandResult result) =>
      (result.err.trim().isEmpty ? result.out : result.err).trim();

  static Object? _json(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
