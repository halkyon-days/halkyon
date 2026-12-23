import 'package:halkyone_vscode/src/multipass.dart';

/// The files of the learner's `~/.ssh` (ADR 0082, D7); paths are within it,
/// with `/`.
abstract interface class SshFolder() {
  /// The text of [path]; null where there is none.
  Future<String?> read(String path);

  /// Writes [path], readable by the learner alone if it is new, its folders
  /// made.
  Future<void> write(String path, String text);

  /// Deletes [path], if it is there.
  Future<void> delete(String path);

  /// Where [path] is on this machine.
  String absolute(String path);
}

/// What lets the editor's remote window into the VMs: a key of its own for
/// this device and a host for each VM, all in `~/.ssh/halkyon`, which one
/// line of the learner's own configuration includes ([include], after they
/// agreed). A VM's host keys come from the VM itself, so the editor asks
/// nothing and accepts no other machine in its place.
class SshAccess(final SshFolder _folder, final CommandRunner _runner) {
  /// The line in `~/.ssh/config`; OpenSSH reads it within `~/.ssh`.
  static const includeLine = 'Include halkyon/*.conf';

  static const _config = 'config';
  static const _key = 'halkyon/id_ed25519';

  /// Whether the learner's configuration includes the VMs' hosts, before any
  /// `Host` of theirs, within which it would hold for that one alone.
  Future<bool> included() async {
    for (final line in (await _folder.read(_config) ?? '').split('\n')) {
      final words = line.trim();
      if (words == includeLine) {
        return true;
      }
      if (RegExp(r'^(host|match)\b', caseSensitive: false).hasMatch(words)) {
        return false;
      }
    }
    return false;
  }

  /// Adds [includeLine] at the top, leaving the rest as it is.
  Future<void> include() async {
    if (await included()) {
      return;
    }
    final text = await _folder.read(_config) ?? '';
    await _folder.write(
      _config,
      '# Halkyon: the virtual machines you practise in\n'
      '$includeLine\n${text.isEmpty ? '' : '\n$text'}',
    );
  }

  /// The public key, the pair made the first time.
  Future<String> publicKey() async {
    final kept = await _folder.read('$_key.pub');
    if (kept != null && await _folder.read(_key) != null) {
      return kept.trim();
    }
    // makes the folder, and leaves ssh-keygen nothing to ask about
    await _folder.write(_key, '');
    await _folder.delete(_key);
    final made = await _runner.run('ssh-keygen', [
      '-q',
      '-t',
      'ed25519',
      '-N',
      '',
      '-C',
      'halkyon',
      '-f',
      _folder.absolute(_key),
    ]);
    final key = await _folder.read('$_key.pub');
    if (made == null || made.exitCode != 0 || key == null) {
      throw SshKeyFailed(made?.err.trim() ?? '');
    }
    return key.trim();
  }

  /// Makes [vm] a host, at [address], with its [hostKeys], a line each as in
  /// `/etc/ssh/ssh_host_*_key.pub`.
  Future<void> allow(
    String vm, {
    required String address,
    required String hostKeys,
  }) async {
    final keys = [
      for (final line in hostKeys.split('\n'))
        if (line.trim().split(RegExp(r'\s+')) case [
          final type,
          final key,
          ...,
        ])
          '$vm $type $key',
    ];
    if (keys.isEmpty || !RegExp(r'^[0-9a-fA-F.:]+$').hasMatch(address)) {
      throw MultipassException(MultipassProblem.failed, '$address $hostKeys');
    }
    await _folder.write('halkyon/$vm.known_hosts', '${keys.join('\n')}\n');
    await _folder.write('halkyon/$vm.conf', '''
Host $vm
  HostName $address
  User ubuntu
  IdentityFile ~/.ssh/$_key
  IdentitiesOnly yes
  HostKeyAlias $vm
  UserKnownHostsFile ~/.ssh/halkyon/$vm.known_hosts
  StrictHostKeyChecking yes
''');
  }

  /// Forgets [vm].
  Future<void> forget(String vm) async {
    await _folder.delete('halkyon/$vm.conf');
    await _folder.delete('halkyon/$vm.known_hosts');
  }
}

/// `ssh-keygen` failing, or not being there.
class const SshKeyFailed(final String detail) implements Exception {
  @override
  String toString() => 'SshKeyFailed: $detail';
}
