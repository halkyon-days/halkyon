import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_multipass.dart';

/// Letting the editor into the VMs over SSH (ADR 0082, D7).
void main() {
  late FakeSshFolder folder;
  late SshAccess ssh;

  setUp(() {
    folder = FakeSshFolder();
    ssh = SshAccess(folder, folder.keygen);
  });

  test("one line goes atop the learner's configuration, once, the rest as "
      'it was', () async {
    const own = 'Host work\n  HostName work.example\n';
    folder.files['config'] = own;
    expect(await ssh.included(), isFalse);
    await ssh.include();
    await ssh.include();
    expect(await ssh.included(), isTrue);
    final config = folder.files['config']!;
    expect(config, endsWith('\n$own'));
    expect('Include'.allMatches(config), hasLength(1));
  });

  test("within a host's lines it would hold for that host alone, so it "
      "doesn't count", () async {
    folder.files['config'] = 'Host work\n  ${SshAccess.includeLine}\n';
    expect(await ssh.included(), isFalse);
  });

  test('without a configuration, one is made', () async {
    await ssh.include();
    expect(folder.files['config'], contains(SshAccess.includeLine));
  });

  test('the key is made once, and anew where half of it is gone', () async {
    expect(await ssh.publicKey(), 'ssh-ed25519 KEY1 halkyon');
    expect(await ssh.publicKey(), 'ssh-ed25519 KEY1 halkyon');
    folder.files.remove('halkyon/id_ed25519');
    expect(await ssh.publicKey(), 'ssh-ed25519 KEY2 halkyon');
  });

  test("a VM is known by its own host keys, and no other machine's are "
      'accepted', () async {
    await ssh.allow(
      'halkyon-000000000001',
      address: '192.168.64.5',
      hostKeys: 'ssh-ed25519 AAAA root@vm\necdsa-sha2 BBBB\n',
    );
    expect(
      folder.files['halkyon/halkyon-000000000001.known_hosts'],
      'halkyon-000000000001 ssh-ed25519 AAAA\n'
      'halkyon-000000000001 ecdsa-sha2 BBBB\n',
    );
    final host = folder.files['halkyon/halkyon-000000000001.conf'];
    expect(host, startsWith('Host halkyon-000000000001\n'));
    expect(host, contains('StrictHostKeyChecking yes'));
  });

  test('what is no address, or no key, never reaches the '
      'configuration', () async {
    for (final (address, keys) in [
      ('1.2.3.4\n  ProxyCommand evil', 'ssh-ed25519 AAAA'),
      ('192.168.64.5', ''),
    ]) {
      await expectLater(
        ssh.allow('vm', address: address, hostKeys: keys),
        throwsA(isA<MultipassException>()),
      );
    }
    expect(folder.files, isEmpty);
  });
}
