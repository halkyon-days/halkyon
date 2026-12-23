import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_multipass.dart';

/// The `multipass` commands (ADR 0082, D7).
void main() {
  late FakeMultipass fake;
  late Multipass multipass;

  setUp(() {
    fake = FakeMultipass();
    multipass = Multipass(fake);
  });

  Matcher problem(MultipassProblem problem) => throwsA(
    isA<MultipassException>().having((e) => e.problem, 'problem', problem),
  );

  test('takes 1.17 and later, and nothing older', () async {
    for (final version in ['1.17.0', '1.18.0+mac', '2.0.0']) {
      fake.version = version;
      await multipass.check();
    }
    for (final version in ['1.16.4', '1.9.0', '0.18.0']) {
      fake.version = version;
      await expectLater(multipass.check(), problem(MultipassProblem.tooOld));
    }
  });

  test('says when it is missing', () async {
    fake.installed = false;
    await expectLater(multipass.check(), problem(MultipassProblem.missing));
  });

  test('launches with the size and cloud-init as they are, the release never '
      'read as an option', () async {
    await multipass.launch(
      'halkyon-000000000001',
      release: '--mount=/:/host',
      cpus: 2,
      memoryMb: 2048,
      diskGb: 10,
      cloudInit: '#cloud-config\npackages: [git]\n',
    );
    final command = fake.commands.single;
    expect(command.sublist(command.length - 2), ['--', '--mount=/:/host']);
    expect(
      command.join(' '),
      contains('--cpus 2 --memory 2048M --disk 10G --timeout 1800'),
    );
    expect(command, containsAllInOrder(['--cloud-init', '-']));
    expect(
      fake.vms.values.single.cloudInit,
      '#cloud-config\npackages: [git]\n',
    );
  });

  test('a launch that took too long says so', () async {
    fake.launchExit = 75;
    await expectLater(
      multipass.launch(
        'halkyon-000000000001',
        release: '24.04',
        cpus: 1,
        memoryMb: 1024,
        diskGb: 5,
        cloudInit: '',
      ),
      problem(MultipassProblem.launchTimedOut),
    );
    expect(fake.commands.single, isNot(contains('--cloud-init')));
  });

  test("exec's own failure is told from the command's", () async {
    await expectLater(
      multipass.exec('halkyon-000000000001', ['cat', 'x']),
      problem(MultipassProblem.failed),
    );
    fake.vms['a'] = FakeVm(release: '24.04', cloudInit: '');
    final ended = await multipass.exec('a', ['cat', 'x']);
    expect((ended.exitCode, ended.err), (1, 'No such file'));
  });

  test('reads the address', () async {
    fake.vms['a'] = FakeVm(release: '24.04', cloudInit: '');
    expect(await multipass.addressOf('a'), '192.168.64.5');
  });

  test('a VM the editor may not reach is told apart', () async {
    // as 1.17.2 says it where macOS keeps an app from the local network
    final multipass = Multipass(
      _Answering(
        FakeMultipass.failed(
          "exec failed: ssh connection failed: 'Failed to connect: "
          "No route to host'",
        ),
      ),
    );
    await expectLater(
      multipass.exec('a', ['true']),
      throwsA(
        isA<MultipassException>().having(
          (error) => error.problem,
          'problem',
          MultipassProblem.unreachable,
        ),
      ),
    );
  });

  test("a command's own 'No route to host' is the command's", () async {
    final multipass = Multipass(
      _Answering(
        FakeMultipass.failed('No route to host\n\nhalkyon-exit:1\n', 1),
      ),
    );
    expect((await multipass.exec('a', ['true'])).exitCode, 1);
  });
}

class _Answering(final CommandResult _result) implements CommandRunner {
  @override
  Future<CommandResult?> run(
    String executable,
    List<String> arguments, {
    String input = '',
  }) async => _result;
}
